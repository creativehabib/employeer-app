import 'package:flutter/material.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';

class QuickActionsSection extends StatelessWidget {
  const QuickActionsSection({
    super.key,
    required this.lang,
    required this.preset,
    required this.onPayslip,
    required this.onLeave,
    required this.onSalaryCalculator,
    required this.onPayScale,
  });

  final LanguageController lang;
  final AppColorPreset preset;
  final VoidCallback onPayslip;
  final VoidCallback onLeave;
  final VoidCallback onSalaryCalculator;
  final VoidCallback onPayScale;

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        label: lang.tr('Payslip', 'পে-স্লিপ'),
        icon: Icons.payments_outlined,
        color: preset.primary,
        bgColor: preset == AppColorPreset.emerald
            ? AppTheme.mintAccent
            : preset.primary.withValues(alpha: 0.12),
        onTap: onPayslip,
      ),
      (
        label: lang.tr('Leave', 'ছুটি'),
        icon: Icons.calendar_today_outlined,
        color: AppTheme.infoBlue,
        bgColor: const Color(0xFFE3EEFD),
        onTap: onLeave,
      ),
      (
        label: lang.tr('Salary Calc', 'বেতন ও কর'),
        icon: Icons.calculate_outlined,
        color: const Color(0xFFB45309),
        bgColor: const Color(0xFFFEF3C7),
        onTap: onSalaryCalculator,
      ),
      (
        label: lang.tr('Pay Scale', 'পে-স্কেল'),
        icon: Icons.layers_outlined,
        color: AppTheme.lavenderAccent,
        bgColor: const Color(0xFFEDE9FE),
        onTap: onPayScale,
      ),
    ];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          Expanded(
            child: _QuickActionItem(
              label: items[i].label,
              icon: items[i].icon,
              iconColor: items[i].color,
              tintColor: items[i].bgColor,
              onTap: items[i].onTap,
            ),
          ),
          if (i < items.length - 1) const SizedBox(width: 10),
        ],
      ],
    );
  }
}

class _QuickActionItem extends StatefulWidget {
  const _QuickActionItem({
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.tintColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color iconColor;
  final Color tintColor;
  final VoidCallback onTap;

  @override
  State<_QuickActionItem> createState() => _QuickActionItemState();
}

class _QuickActionItemState extends State<_QuickActionItem> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final boxColor = isDark
        ? widget.iconColor.withValues(alpha: 0.18)
        : widget.tintColor;

    return AnimatedScale(
      scale: _pressed ? 0.94 : 1.0,
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOut,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: boxColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: widget.iconColor.withValues(
                        alpha: isDark ? 0.32 : 0.14,
                      ),
                    ),
                  ),
                  child: Icon(widget.icon, color: widget.iconColor, size: 24),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : AppTheme.inkDark,
                    height: 1.2,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
