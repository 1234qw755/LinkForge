import 'package:flutter/material.dart';
import 'package:material_3_expressive/material_3_expressive.dart';

/// LinkForge 配色：淡紫体系，与首页视觉一致。
class AppColors {
  // 主色紫
  static const primary = Color(0xFF6750A4);
  static const onPrimary = Color(0xFFFFFFFF);
  static const primaryContainer = Color(0xFFEADDFF);
  static const onPrimaryContainer = Color(0xFF21005D);
  static const secondary = Color(0xFF625B71);
  static const secondaryContainer = Color(0xFFE8DEF8);
  static const tertiary = Color(0xFF7D5260);

  // 浅色页面背景：极淡浅紫白渐变
  static const bgTop = Color(0xFFF7F3FC);
  static const bgBottom = Color(0xFFEFE8F7);

  // 深色
  static const darkBgTop = Color(0xFF1B1620);
  static const darkBgBottom = Color(0xFF141118);
  static const darkPrimary = Color(0xFFD0BCFF);
  static const darkPrimaryContainer = Color(0xFF4F378B);

  // 设置页分组卡片：比页面背景明显更深的柔和低饱和紫
  static const cardLight = Color(0xFFE6DDF2);
  static const cardDark = Color(0xFF2E2738);

  static const error = Color(0xFFB3261E);
  static const outline = Color(0xFF79747E);
  static const onSurface = Color(0xFF1D1B20);
  static const onSurfaceVariant = Color(0xFF49454F);
}

/// 极淡浅紫渐变背景
class AppBackground extends StatelessWidget {
  final Widget child;
  final bool dark;
  const AppBackground({super.key, required this.child, this.dark = false});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? [AppColors.darkBgTop, AppColors.darkBgBottom]
              : [AppColors.bgTop, AppColors.bgBottom],
        ),
      ),
      child: child,
    );
  }
}

/// 构建 M3E 主题数据
M3EThemeData buildM3ETheme({required bool dark}) {
  // 用紫色种子生成 harmony 的 M3E 配色，浅色/深色各一套
  return dark
      ? M3EThemeData.dark(seedColor: AppColors.darkPrimary)
      : M3EThemeData.light(seedColor: AppColors.primary);
}
