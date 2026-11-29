import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// 上传前台服务通知。
///
/// 为什么需要它：Android 在 App 切到后台后会回收进程以省电，上传这种长时间任务
/// 一旦进程被杀就中断。这里用「前台服务（Foreground Service）+ 常驻通知」让系统
/// 把 App 视为「用户正在使用」，显著提高进程优先级，避免上传中被杀掉。
///
/// 所有方法都做了异常兜底：通知失败不影响上传本身；在没有插件平台通道的
/// 单元测试环境里调用也是安全的空操作。
class UploadNotification {
  static final UploadNotification instance = UploadNotification._();
  UploadNotification._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const int _id = 1001;
  static const String _channelId = 'linkforge_upload';
  static const String _channelName = '上传进度';
  static const String _channelDesc = '文件上传时的常驻进度通知';

  bool _inited = false;
  bool _showing = false;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  Future<void> init() async {
    if (_inited) return;
    try {
      if (!Platform.isAndroid) {
        _inited = true;
        return;
      }
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      await _plugin.initialize(
        const InitializationSettings(android: android),
      );
      _inited = true;
    } catch (_) {
      // 初始化失败也不能影响上传，标记避免反复尝试。
      _inited = true;
    }
  }

  Future<void> _ensurePermission() async {
    try {
      if (!Platform.isAndroid) return;
      await _android?.requestNotificationsPermission();
    } catch (_) {}
  }

  AndroidNotificationDetails _details({int? progress, String? body}) =>
      AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDesc,
        importance: Importance.low,
        priority: Priority.low,
        // ongoing：常驻、不可滑动清除，表明后台有任务在跑。
        ongoing: true,
        autoCancel: false,
        showProgress: true,
        maxProgress: 100,
        progress: progress ?? 0,
        indeterminate: progress == null,
        onlyAlertOnce: true,
        icon: '@mipmap/ic_launcher',
      );

  /// 开始上传：启动前台服务并显示常驻通知。
  Future<void> start({required String fileName}) async {
    try {
      await init();
      if (!Platform.isAndroid) return;
      await _ensurePermission();
      await _android?.startForegroundService(
        _id,
        '正在上传',
        fileName,
        notificationDetails: _details(),
        foregroundServiceTypes: const {
          AndroidServiceForegroundType.foregroundServiceTypeDataSync,
        },
      );
      _showing = true;
    } catch (_) {
      // 某些 Android 版本对前台服务启动有限制，失败时退回普通常驻通知。
      try {
        await _plugin.show(_id, '正在上传', fileName,
            NotificationDetails(android: _details()));
        _showing = true;
      } catch (_) {}
    }
  }

  /// 更新进度（0~100）。
  Future<void> update({
    required String fileName,
    required int percent,
    String? stage,
  }) async {
    try {
      if (!Platform.isAndroid || !_showing) return;
      final p = percent.clamp(0, 100);
      await _plugin.show(
        _id,
        p >= 100 ? '上传完成' : '正在上传 $p%',
        stage ?? fileName,
        NotificationDetails(android: _details(progress: p)),
      );
    } catch (_) {}
  }

  /// 上传结束 / 取消：停止前台服务并移除通知。
  Future<void> stop() async {
    try {
      if (!Platform.isAndroid || !_showing) return;
      await _android?.stopForegroundService();
      await _plugin.cancel(_id);
      _showing = false;
    } catch (_) {
      try {
        await _plugin.cancel(_id);
        _showing = false;
      } catch (_) {}
    }
  }
}
