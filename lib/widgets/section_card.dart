import 'package:flutter/material.dart';
import 'package:material_3_expressive/material_3_expressive.dart';

import '../theme/app_theme.dart';

/// 分组卡片：标题左对齐放在卡片上方，控件放在偏深的浅紫 M3E 形变卡片内。
class SectionCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool dark;
  final Widget child;
  const SectionCard({
    super.key,
    required this.title,
    this.subtitle,
    required this.dark,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: dark ? Colors.white : AppColors.onSurface,
              ),
            ),
            if (subtitle != null) ...[
              const Spacer(),
              Text(
                subtitle!,
                style: const TextStyle(
                  fontSize: 10,
                  letterSpacing: 1.2,
                  color: AppColors.outline,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        M3ECard(
          color: dark ? AppColors.cardDark : AppColors.cardLight,
          borderRadius: BorderRadius.circular(24),
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      ],
    );
  }
}

/// 分组内控件标签
class SettingLabel extends StatelessWidget {
  final String text;
  final bool dark;
  const SettingLabel(this.text, {super.key, this.dark = false});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 13,
        color: dark ? Colors.white70 : AppColors.onSurfaceVariant,
      ),
    );
  }
}
