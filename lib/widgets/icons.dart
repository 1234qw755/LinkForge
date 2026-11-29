import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 全部图标纯代码矢量绘制（CustomPainter），不使用 emoji 或图片资源。
class VIcon extends StatelessWidget {
  final String name;
  final Color color;
  final double size;
  final double stroke;

  const VIcon(this.name, {super.key, this.color = Colors.white, this.size = 24, this.stroke = 2});

  @override
  Widget build(BuildContext context) {
    return SizedBox(width: size, height: size, child: CustomPaint(painter: _IconPainter(name, color, stroke)));
  }
}

class _IconPainter extends CustomPainter {
  final String name;
  final Color color;
  final double stroke;
  _IconPainter(this.name, this.color, this.stroke);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final s = size.width;
    var path = Path();
    double x(double v) => v * s / 24;

    switch (name) {
      case 'back':
        // 简约左箭头：三角形去掉底边 = 一根竖线 + 两条斜线（轮廓，无填充）
        path.moveTo(x(4), x(12));
        path.lineTo(x(20), x(12));
        path.moveTo(x(4), x(12));
        path.lineTo(x(11), x(5));
        path.moveTo(x(4), x(12));
        path.lineTo(x(11), x(19));
        canvas.drawPath(path, p);
        break;
      case 'gear':
        // 齿轮：标准齿轮轮廓（8 齿，齿根半径 + 齿顶半径交替），中心留空。
        {
          const teeth = 8;
          final rOuter = x(9.6);
          final rInner = x(7.0);
          final c = Offset(x(12), x(12));
          final step = 2 * math.pi / teeth;
          // 每个齿占 step 的 45%：齿顶平段 + 齿侧斜面 + 齿根平段
          final toothTop = step * 0.24;
          final toothSide = step * 0.13;

          for (int i = 0; i < teeth; i++) {
            final a = i * step;
            // 齿根起点（当前齿前的平段结束处）
            final p0 = Offset(c.dx + rInner * math.cos(a - toothSide),
                c.dy + rInner * math.sin(a - toothSide));
            // 齿顶左端
            final p1 = Offset(c.dx + rOuter * math.cos(a - toothTop),
                c.dy + rOuter * math.sin(a - toothTop));
            // 齿顶右端
            final p2 = Offset(c.dx + rOuter * math.cos(a + toothTop),
                c.dy + rOuter * math.sin(a + toothTop));
            // 齿根右端
            final p3 = Offset(c.dx + rInner * math.cos(a + toothSide),
                c.dy + rInner * math.sin(a + toothSide));

            if (i == 0) {
              path.moveTo(p0.dx, p0.dy);
            } else {
              // 与上一个齿根之间沿内圆弧过渡
              path.arcTo(
                Rect.fromCircle(center: c, radius: rInner),
                a - step + toothSide,
                step - toothSide * 2,
                false,
              );
            }
            path.lineTo(p1.dx, p1.dy);
            path.arcTo(
              Rect.fromCircle(center: c, radius: rOuter),
              a - toothTop,
              toothTop * 2,
              false,
            );
            path.lineTo(p3.dx, p3.dy);
          }
          path.close();
          canvas.drawPath(path, p);
          // 中心孔
          canvas.drawCircle(c, x(3.2), p);
        }
        break;
      case 'folder':
        path.moveTo(x(3), x(6.5));
        path.lineTo(x(3), x(17.5));
        path.quadraticBezierTo(x(3), x(19.5), x(5), x(19.5));
        path.lineTo(x(19), x(19.5));
        path.quadraticBezierTo(x(21), x(19.5), x(21), x(17.5));
        path.lineTo(x(21), x(8.5));
        path.quadraticBezierTo(x(21), x(6.5), x(19), x(6.5));
        path.lineTo(x(11), x(6.5));
        path.lineTo(x(9), x(4.5));
        path.lineTo(x(5), x(4.5));
        path.quadraticBezierTo(x(3), x(4.5), x(3), x(6.5));
        path.close();
        canvas.drawPath(path, p);
        break;
      case 'file':
        path.moveTo(x(6), x(3));
        path.lineTo(x(14), x(3));
        path.lineTo(x(18.5), x(7.5));
        path.lineTo(x(18.5), x(20.5));
        path.quadraticBezierTo(x(18.5), x(21.5), x(17.5), x(21.5));
        path.lineTo(x(6.5), x(21.5));
        path.quadraticBezierTo(x(5.5), x(21.5), x(5.5), x(20.5));
        path.lineTo(x(5.5), x(4));
        path.quadraticBezierTo(x(5.5), x(3), x(6), x(3));
        path.close();
        canvas.drawPath(path, p);
        path.moveTo(x(14), x(3));
        path.lineTo(x(14), x(7.5));
        path.lineTo(x(18.5), x(7.5));
        canvas.drawPath(path, p);
        break;
      case 'close':
        path.moveTo(x(6), x(6));
        path.lineTo(x(18), x(18));
        path.moveTo(x(18), x(6));
        path.lineTo(x(6), x(18));
        canvas.drawPath(path, p);
        break;
      case 'star':
        path.moveTo(x(12), x(3));
        path.quadraticBezierTo(x(12.6), x(10.5), x(20), x(12));
        path.quadraticBezierTo(x(12.6), x(13.5), x(12), x(21));
        path.quadraticBezierTo(x(11.4), x(13.5), x(4), x(12));
        path.quadraticBezierTo(x(11.4), x(10.5), x(12), x(3));
        path.close();
        canvas.drawPath(path, p);
        break;
      case 'flash':
        path.moveTo(x(13), x(2));
        path.lineTo(x(5), x(13));
        path.lineTo(x(11), x(13));
        path.lineTo(x(10), x(22));
        path.lineTo(x(19), x(10));
        path.lineTo(x(13), x(10));
        path.close();
        canvas.drawPath(path, p);
        break;
      case 'rocket':
        // 对称流线机身
        path.moveTo(x(12), x(2));
        path.cubicTo(x(15.6), x(5), x(16.2), x(9.6), x(15.2), x(13.5));
        path.lineTo(x(8.8), x(13.5));
        path.cubicTo(x(7.8), x(9.6), x(8.4), x(5), x(12), x(2));
        path.close();
        canvas.drawPath(path, p);
        canvas.drawCircle(Offset(x(12), x(8.6)), x(2.2), p);
        path = Path();
        path.moveTo(x(8.8), x(10.8));
        path.lineTo(x(5.6), x(15));
        path.lineTo(x(8.8), x(14.2));
        path.close();
        canvas.drawPath(path, p);
        path = Path();
        path.moveTo(x(15.2), x(10.8));
        path.lineTo(x(18.4), x(15));
        path.lineTo(x(15.2), x(14.2));
        path.close();
        canvas.drawPath(path, p);
        path = Path();
        path.moveTo(x(12), x(16.2));
        path.lineTo(x(12), x(19.5));
        canvas.drawPath(path, p);
        break;
      case 'cloud':
        path.moveTo(x(7), x(18));
        path.quadraticBezierTo(x(3), x(18), x(3), x(14));
        path.quadraticBezierTo(x(3), x(10), x(7.5), x(10));
        path.quadraticBezierTo(x(9), x(6), x(14), x(6.5));
        path.quadraticBezierTo(x(19), x(6.5), x(19), x(11));
        path.quadraticBezierTo(x(22), x(11), x(21), x(14.5));
        path.quadraticBezierTo(x(20.5), x(18), x(17), x(18));
        path.close();
        canvas.drawPath(path, p);
        break;
      case 'trend':
        path.moveTo(x(3), x(17));
        path.lineTo(x(9), x(11));
        path.lineTo(x(13), x(14));
        path.lineTo(x(21), x(6));
        path.moveTo(x(16), x(6));
        path.lineTo(x(21), x(6));
        path.lineTo(x(21), x(11));
        canvas.drawPath(path, p);
        break;
      case 'shield':
        path.moveTo(x(12), x(2.5));
        path.lineTo(x(20), x(5.5));
        path.lineTo(x(20), x(12));
        path.quadraticBezierTo(x(20), x(18), x(12), x(21.5));
        path.quadraticBezierTo(x(4), x(18), x(4), x(12));
        path.lineTo(x(4), x(5.5));
        path.close();
        canvas.drawPath(path, p);
        path.moveTo(x(8.5), x(12));
        path.lineTo(x(11), x(14.5));
        path.lineTo(x(16), x(9));
        canvas.drawPath(path, p);
        break;
      case 'info':
        canvas.drawCircle(Offset(x(12), x(12)), x(9), p);
        path.moveTo(x(12), x(11));
        path.lineTo(x(12), x(17));
        canvas.drawPath(path, p);
        canvas.drawCircle(Offset(x(12), x(7.5)), x(0.6), p..style = PaintingStyle.fill);
        break;
      case 'refresh':
        path.moveTo(x(20), x(7));
        path.quadraticBezierTo(x(18), x(3), x(12), x(3));
        path.quadraticBezierTo(x(5), x(3), x(4), x(10));
        path.moveTo(x(4), x(10));
        path.lineTo(x(4), x(5));
        path.moveTo(x(4), x(10));
        path.lineTo(x(9), x(10));
        path.moveTo(x(4), x(17));
        path.quadraticBezierTo(x(6), x(21), x(12), x(21));
        path.quadraticBezierTo(x(19), x(21), x(20), x(14));
        path.moveTo(x(20), x(14));
        path.lineTo(x(20), x(19));
        path.moveTo(x(20), x(14));
        path.lineTo(x(15), x(14));
        canvas.drawPath(path, p);
        break;
      case 'arrowDown':
        // 下拉指示器矢量
        path.moveTo(x(6), x(9));
        path.lineTo(x(12), x(15));
        path.lineTo(x(18), x(9));
        canvas.drawPath(path, p);
        break;
      case 'arrowRightLine':
        // 短横线 + 右端向右的小箭头（视觉点缀用）
        path.moveTo(x(3), x(12));
        path.lineTo(x(13), x(12));
        path.moveTo(x(9.5), x(8));
        path.lineTo(x(14.5), x(12));
        path.lineTo(x(9.5), x(16));
        canvas.drawPath(path, p);
        break;
      case 'arrowRight':
        // 纯向右箭头
        path.moveTo(x(4), x(12));
        path.lineTo(x(20), x(12));
        path.moveTo(x(14), x(6));
        path.lineTo(x(20), x(12));
        path.lineTo(x(14), x(18));
        canvas.drawPath(path, p);
        break;
      case 'delete':
        path.moveTo(x(5), x(7));
        path.lineTo(x(19), x(7));
        path.moveTo(x(9), x(7));
        path.lineTo(x(9), x(4));
        path.lineTo(x(15), x(4));
        path.lineTo(x(15), x(7));
        path.moveTo(x(7), x(7));
        path.lineTo(x(8), x(20));
        path.lineTo(x(16), x(20));
        path.lineTo(x(17), x(7));
        path.moveTo(x(10), x(11));
        path.lineTo(x(10), x(17));
        path.moveTo(x(14), x(11));
        path.lineTo(x(14), x(17));
        canvas.drawPath(path, p);
        break;
      default:
        canvas.drawCircle(Offset(x(12), x(12)), x(8), p);
    }
  }

  @override
  bool shouldRepaint(covariant _IconPainter old) =>
      old.name != name || old.color != color || old.stroke != stroke;
}
