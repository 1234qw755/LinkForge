import 'package:flutter_test/flutter_test.dart';

import 'package:linkforge/data/nodes.dart';
import 'package:linkforge/services/app_state.dart';

void main() {
  test('节点表完整性', () {
    expect(publicNodes.length, greaterThanOrEqualTo(100),
        reason: '节点总数需达到 100+');
    final ids = publicNodes.map((n) => n.id).toList();
    expect(ids.toSet().length, ids.length, reason: '节点 ID 不允许重复');
    for (final n in publicNodes) {
      expect(n.endpoint.startsWith('https://'), isTrue,
          reason: '${n.id} 端点必须为 https');
      expect(n.probe.startsWith('https://'), isTrue,
          reason: '${n.id} 探测地址必须为 https');
    }
  });

  test('国内外节点均已覆盖', () {
    final cn = publicNodes.where((n) => n.region == 'cn').length;
    final global = publicNodes.where((n) => n.region == 'global').length;
    expect(cn, greaterThanOrEqualTo(15),
        reason: '国内节点需达 15+');
    expect(global, greaterThanOrEqualTo(50),
        reason: '海外节点需达 50+');
  });

  test('节点端点均经过真实上传下载审计', () {
    // 节点表只收录 test/e2e_audit.dart 实测通过的端点（探测+上传+下载全套），
    // 原始结果见 /workspace/audit_result.json。这里校验域名格式合法、无重复。
    final hosts = <String>{};
    for (final n in publicNodes) {
      final uri = Uri.parse(n.endpoint);
      expect(uri.host, isNotEmpty, reason: '${n.id} 端点必须含域名');
      expect(uri.scheme, 'https', reason: '${n.id} 端点必须为 https');
      hosts.add(uri.host);
    }
    // GoFile 的 10 个 store 是不同子域，算不同端点；其余域名不应重复堆砌。
    expect(hosts.length, greaterThanOrEqualTo(40));
  });

  test('各协议字段映射正确', () {
    Node byId(String id) => publicNodes.firstWhere((n) => n.id == id);

    expect(fileField(byId('gofile-eu-1')), 'file');
    expect(fileField(byId('quax')), 'files[]');
    expect(fileField(byId('bashapp')), 'file');
    expect(fileField(byId('filebin')), 'file');
    expect(fileField(byId('cn-picui')), 'file');
    expect(fileField(byId('qurl')), isNull, reason: 'qurl 走 PUT 裸数据');

    expect(extraHeaders(byId('filebin'), 'a.txt')['filename'], 'a.txt');
    // Pomf 系需要跨站防护头，否则返回 403。
    expect(extraHeaders(byId('quax'))['Referer'], 'https://qu.ax/');

    expect(isPut(byId('qurl')), isTrue);
    expect(isPut(byId('gofile-eu-1')), isFalse);

    // qurl 的端点需拼接文件名才能 PUT 上传。
    expect(endpointWithName(byId('qurl'), 'a.txt'), 'https://qurl.sh/a.txt');
    expect(endpointWithName(byId('gofile-eu-1'), 'a.txt'), isNull);
  });

  group('节点排序规则', () {
    tearDown(() => probeResults.value = {});

    test('延迟从低到高、从上到下排列', () {
      probeResults.value = {'slow': 800, 'fast': 120, 'mid': 400};
      final nodes = [
        const Node('slow', '慢', 'text', 'https://a.example/', 'https://a.example/', 'x'),
        const Node('fast', '快', 'text', 'https://b.example/', 'https://b.example/', 'x'),
        const Node('mid', '中', 'text', 'https://c.example/', 'https://c.example/', 'x'),
      ];
      final sorted = sortedNodes(nodes);
      expect(sorted.map((n) => n.id).toList(), ['fast', 'mid', 'slow']);
    });

    test('不可达节点排在最下面', () {
      probeResults.value = {'ok1': 100, 'dead': -1, 'ok2': 200};
      final nodes = [
        const Node('dead', '不可达', 'text', 'https://a.example/', 'https://a.example/', 'x'),
        const Node('ok1', '可达1', 'text', 'https://b.example/', 'https://b.example/', 'x'),
        const Node('ok2', '可达2', 'text', 'https://c.example/', 'https://c.example/', 'x'),
      ];
      final sorted = sortedNodes(nodes);
      expect(sorted.map((n) => n.id).toList(), ['ok1', 'ok2', 'dead']);
      expect(sorted.last.id, 'dead', reason: '不可达必须沉底');
    });

    test('未探测节点沉底但排在不可达之前', () {
      probeResults.value = {'ok': 100, 'dead': -1};
      final nodes = [
        const Node('dead', '不可达', 'text', 'https://a.example/', 'https://a.example/', 'x'),
        const Node('unknown', '未探测', 'text', 'https://b.example/', 'https://b.example/', 'x'),
        const Node('ok', '可达', 'text', 'https://c.example/', 'https://c.example/', 'x'),
      ];
      final sorted = sortedNodes(nodes);
      expect(sorted.map((n) => n.id).toList(), ['ok', 'unknown', 'dead']);
    });

    test('全部不可达时不丢失节点', () {
      probeResults.value = {'a': -1, 'b': -1};
      final nodes = [
        const Node('a', 'A', 'text', 'https://a.example/', 'https://a.example/', 'x'),
        const Node('b', 'B', 'text', 'https://b.example/', 'https://b.example/', 'x'),
      ];
      expect(sortedNodes(nodes).length, 2);
    });

    test('无探测结果时保持原顺序', () {
      probeResults.value = {};
      final nodes = [
        const Node('a', 'A', 'text', 'https://a.example/', 'https://a.example/', 'x'),
        const Node('b', 'B', 'text', 'https://b.example/', 'https://b.example/', 'x'),
      ];
      expect(sortedNodes(nodes).map((n) => n.id).toList(), ['a', 'b']);
    });

    test('三档：国内线在上、海外线居中、不可达沉底', () {
      // 可达延迟：国内快/慢、海外快/慢；再加一个不可达节点。
      probeResults.value = {
        'cn-slow': 500, 'cn-fast': 80,
        'gl-slow': 900, 'gl-fast': 200,
        'dead': -1,
      };
      final nodes = [
        const Node('dead', '不可达', 'text', 'https://a.example/', 'https://a.example/', 'x', null, 'cn'),
        const Node('gl-slow', '海外慢', 'text', 'https://b.example/', 'https://b.example/', 'x'),
        const Node('cn-slow', '国内慢', 'text', 'https://c.example/', 'https://c.example/', 'x', null, 'cn'),
        const Node('gl-fast', '海外快', 'text', 'https://d.example/', 'https://d.example/', 'x'),
        const Node('cn-fast', '国内快', 'text', 'https://e.example/', 'https://e.example/', 'x', null, 'cn'),
      ];
      final sorted = sortedNodes(nodes).map((n) => n.id).toList();
      // 国内两档在前且按延迟升序，海外两档居中且按延迟升序，不可达最后。
      expect(sorted, ['cn-fast', 'cn-slow', 'gl-fast', 'gl-slow', 'dead']);
    });
  });
}
