import 'package:flutter/material.dart';
import 'package:employeer_app/ui/core/app_theme.dart';

class SettingsSection extends StatelessWidget {
  const SettingsSection({
    super.key,
    required this.title,
    this.subtitle,
    required this.children,
    this.showDividers = true,
    this.contentPadding = EdgeInsets.zero,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;
  final bool showDividers;
  final EdgeInsetsGeometry contentPadding;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryColor = isDark ? Colors.white60 : AppTheme.mutedSlate;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                  color: cs.primary,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: TextStyle(fontSize: 12, color: secondaryColor),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: AppTheme.cardDecoration(context, radius: 20),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: contentPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  children[i],
                  if (showDividers && i < children.length - 1)
                    Divider(
                      height: 1,
                      indent: 62,
                      endIndent: 16,
                      color: isDark
                          ? const Color(0xFF253230)
                          : AppTheme.borderSubtle,
                    ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
