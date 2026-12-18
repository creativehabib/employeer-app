import 'package:flutter/material.dart';

import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/widgets/shared_ui.dart';

/// Grouped expandable form section keeping child [FormField]s mounted so
/// validation runs even when collapsed, and highlights validation issues.
class ExpandableFormSection extends StatelessWidget {
  const ExpandableFormSection({
    super.key,
    required this.title,
    required this.summary,
    required this.icon,
    required this.expanded,
    required this.onToggle,
    required this.child,
    this.hasError = false,
  });

  final String title;
  final String summary;
  final IconData icon;
  final bool expanded;
  final VoidCallback onToggle;
  final Widget child;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return AppSurfaceCard(
      padding: EdgeInsets.zero,
      borderColor: hasError ? tokens.error : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.vertical(
              top: const Radius.circular(AppRadius.lg),
              bottom: Radius.circular(expanded ? 0 : AppRadius.lg),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: hasError ? tokens.errorSoft : tokens.softTint,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      icon,
                      size: 19,
                      color: hasError ? tokens.error : tokens.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: hasError ? tokens.error : tokens.textPrimary,
                          ),
                        ),
                        if (!expanded && summary.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            summary,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.tabular(
                              TextStyle(
                                fontSize: 12.5,
                                color: tokens.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedRotation(
                    turns: expanded ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 220),
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: Visibility(
              visible: expanded,
              maintainState: true,
              maintainAnimation: true,
              maintainSize: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Divider(height: 1, color: tokens.border),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                    child: child,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
