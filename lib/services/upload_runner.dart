import 'dart:io';

import 'package:file_picker/file_picker.dart';

import '../data/credentials.dart';
import '../data/nodes.dart';
import 'app_state.dart';
import 'net.dart';
import 'upload_notification.dart';

/// 选择文件（可多选）
Future<List<PickedFile>> pickFiles() async {
  final res = await FilePicker.pickFiles(type: FileType.any);
  final out = <PickedFile>[];
  for (final f in res) {
    // 关键修复（大文件选不中）：Android 上 800MiB+ 的文件，系统文件选择器
    // 往往返回 content:// URI 而非普通文件路径，此时 f.path == null。
    // 旧代码 `if (path == null) continue` 直接丢弃，表现为「点选择文件没反应」。
    // 现在改用 file_picker 提供的流式读取接口，并现场查询真实大小。
    final path = f.path;
    int size;
    try {
      size = await f.length() ?? 0;
    } catch (_) {
      size = 0;
    }
    if (size <= 0 && path != null) {
      try {
        size = await File(path).length();
      } catch (_) {}
    }

    if (path != null) {
      // 有真实路径：用 openRead 流式读取（每次调用返回新流，可重传）。
      out.add(PickedFile(path, f.name, size));
    } else {
      // 无路径（content:// URI）：用 file_picker 的字节流，惰性读取、内存恒定。
      out.add(PickedFile('', f.name, size, () => f.readAsByteStream()));
    }
  }
  return out;
}

/// 执行上传：遍历节点尝试，支持暂停/取消，结果写回 AppState。
///
/// [lockedNode] 不为空时表示用户在下拉框里手动指定了节点：此时只用这一个
/// 节点上传，失败也不换线，确保「选了 A 就传 A」，与界面显示一致。
Future<void> runUpload({
  required AppState state,
  required List<PickedFile> files,
  required List<Node> nodeOrder,
  Node? lockedNode,
}) async {
  final control = state.control!;
  final notification = UploadNotification.instance;
  final okUrls = <String>[];
  final failNames = <String>[];
  final failReasons = <String>[];
  String? usedNode;
  int success = 0;
  // 锁定节点（用户手动指定）时**只用这一个节点**，成功失败都显示它，
  // 不偷偷换到别的线路——这是用户明确要求的「选了 A 就传 A」。
  // 失败时把原因说清楚，由用户决定要不要改用自动优选。
  final attemptNodes = lockedNode != null ? <Node>[lockedNode] : nodeOrder;

  // 上传期间显示常驻前台服务通知：让系统把 App 视为「正在使用」，
  // 切后台时不会被回收，避免上传中断。任何路径结束都会移除（见 finally）。
  await notification.start(
      fileName: files.isNotEmpty ? files.first.name : '文件');

  try {
    for (int i = 0; i < files.length; i++) {
      if (control.cancelled) return;
      final f = files[i];
      final label =
          files.length > 1 ? '[${i + 1}/${files.length}] ${f.name}' : f.name;
      state.progress(stageName: label, percent: 0);
      await notification.update(fileName: f.name, percent: 0);

      bool uploaded = false;
      for (int ni = 0; ni < attemptNodes.length; ni++) {
        if (control.cancelled) return;
        final node = attemptNodes[ni];
        final hasBackup =
            attemptNodes.length > 1 && ni < attemptNodes.length - 1;
        // 切换节点时把进度归零（新节点从头传），同时把节点名显示在 stage。
        state.progress(stageName: '$label · ${node.name}', percent: 0);
        final r = await upload(
          node: node,
          filePath: f.path,
          fileName: f.name,
          fileSize: f.size,
          control: control,
          openStream: f.openStream,
          progress: (pct) {
            if (!control.cancelled) {
              state.progress(percent: pct);
              notification.update(fileName: f.name, percent: pct, stage: node.name);
            }
          },
          // 数据发完了但还在等服务端：明确提示，避免用户以为 100% 就是成功。
          onDataSent: () {
            if (!control.cancelled) {
              state.progress(
                  stageName: '$label · ${node.name} · 等待服务器返回直链…',
                  percent: 99);
              notification.update(
                  fileName: f.name, percent: 99, stage: '等待服务器返回直链…');
            }
          },
        );
        if (control.cancelled) return;
        if (r.url != null) {
          // 只有真正拿到直链，进度才置 100%。
          state.progress(stageName: '$label · ${node.name}', percent: 100);
          await notification.update(
              fileName: f.name, percent: 100, stage: '上传完成');
          okUrls.add(r.url!);
          usedNode = node.name;
          uploaded = true;
          break;
        }
        final reason = r.error ?? '失败';
        failReasons.add('${node.name}: $reason');
        // 失败要换线时，明确告诉用户「这个节点失败了、正在换」，
        // 而不是让进度从 100% 悄悄归零、莫名其妙重传。
        if (hasBackup) {
          final tip = '$label · ${node.name} 失败（$reason），换用备用节点…';
          state.progress(stageName: tip, percent: 0);
          await notification.update(fileName: f.name, percent: 0, stage: tip);
        }
      }
      if (uploaded) success++;
      else failNames.add(f.name);    }

    if (control.cancelled) return;
    state.finish(
      ok: success,
      count: files.length,
      okUrls: okUrls,
      failNames: failNames,
      failReasons: failReasons,
      usedNode: usedNode,
    );
  } finally {
    // 无论成功、失败还是取消，都要移除常驻通知。
    await notification.stop();
  }
}

/// 按用户筛选构造节点顺序（界面视图）。
///
/// 全部节点都显示：不可达节点不隐藏，仅由 [sortedNodes] 沉到最下面并标注。
List<Node> buildNodeOrder(AppState state) {
  // 需注册节点（keyId != null）只有在用户配置了对应凭证后才纳入，
  // 避免未填 key 的节点测速时无法通过、反而制造一堆「不可达」。
  Iterable<Node> nodes = publicNodes.where(
      (n) => n.keyId == null || credential(n.keyId!).isNotEmpty);
  if (state.nodeFilter == 'cn') {
    final cn = nodes.where((n) => n.region == 'cn').toList();
    if (cn.isNotEmpty) nodes = cn;
  }
  // 全部节点都显示：不再把「不可达」节点从界面隐藏。
  // sortedNodes 已把不可达沉到最下面，下拉项里再标注「不可达」，
  // 用户既能看到完整的 100+ 节点列表，也能一眼分辨哪些能用。
  return sortedNodes(nodes.toList());
}
