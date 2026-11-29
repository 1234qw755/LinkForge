import 'package:flutter/material.dart';

/// 诊断用的错误页：release 模式下 Flutter 默认是空白 ErrorWidget，
/// 这里把异常内容直接显示在屏幕上，便于定位真机首帧崩溃原因。
Widget buildErrorPage(FlutterErrorDetails details) {
  final error = details.exceptionAsString();
  final stack = details.stack?.toString() ?? '(无堆栈)';
  // 只保留堆栈前若干行，避免屏幕溢出。
  final shortStack = stack.split('\n').take(8).join('\n');
  return Directionality(
    textDirection: TextDirection.ltr,
    child: Material(
      color: const Color(0xFF1B1620),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 40),
            const Text('应用遇到错误',
                style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Text(error, style: const TextStyle(color: Color(0xFFFFB4AB), fontSize: 14)),
            const SizedBox(height: 16),
            const Text('堆栈:', style: TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 4),
            Text(shortStack, style: const TextStyle(color: Colors.white54, fontSize: 11, fontFamily: 'monospace')),
          ],
        ),
      ),
    ),
  );
}
