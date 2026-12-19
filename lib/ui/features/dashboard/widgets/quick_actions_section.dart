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
    this.onHolidays,
  });

  final LanguageController lang;
  final AppColorPreset preset;
  final VoidCallback onPayslip;
  final VoidCallback onLeave;
  final VoidCallback onSalaryCalculator;
  final VoidCallback onPayScale;
  final VoidCallback? onHolidays;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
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
      if (onHolidays != null)
        (
          label: lang.tr('Holidays', 'ক্যালেন্ডার'),
          icon: Icons.calendar_month_rounded,
          color: tokens.success,
          bgColor: tokens.successSoft,
          onTap: onHolidays!,
        ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 380 || items.length >= 5;
        final gap = compact ? 4.0 : 10.0;
        final boxSize = constraints.maxWidth < 340
            ? 44.0
            : (compact ? 48.0 : 52.0);
        final iconSize = compact ? 22.0 : 24.0;
        final fontSize = constraints.maxWidth < 340
            ? 10.5
            : (compact ? 11.0 : 12.0);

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
                  boxSize: boxSize,
                  iconSize: iconSize,
                  fontSize: fontSize,
                  onTap: items[i].onTap,
                ),
              ),
              if (i < items.length - 1) SizedBox(width: gap),
            ],
          ],
        );
      },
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
    this.boxSize = 52,
    this.iconSize = 24,
    this.fontSize = 12,
  });

  final String label;
  final IconData icon;
  final Color iconColor;
  final Color tintColor;
  final VoidCallback onTap;
  final double boxSize;
  final double iconSize;
  final double fontSize;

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
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 1),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: widget.boxSize,
                  height: widget.boxSize,
                  decoration: BoxDecoration(
                    color: boxColor,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: widget.iconColor.withValues(
                        alpha: isDark ? 0.32 : 0.14,
                      ),
                    ),
                  ),
                  child: Icon(
                    widget.icon,
                    color: widget.iconColor,
                    size: widget.iconSize,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  widget.label,
                  style: TextStyle(
                    fontSize: widget.fontSize,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : AppTheme.inkDark,
                    height: 1.15,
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
