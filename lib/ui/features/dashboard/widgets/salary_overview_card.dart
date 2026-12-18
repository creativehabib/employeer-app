import 'package:flutter/material.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/bn_formatters.dart';

class SalaryOverviewCard extends StatefulWidget {
  const SalaryOverviewCard({
    super.key,
    required this.monthLabel,
    required this.netSalary,
    required this.grossSalary,
    required this.totalDeductions,
    required this.nextMonthNet,
    required this.lang,
    required this.preset,
    required this.isBn,
    required this.onTapPayslip,
  });

  final String monthLabel;
  final double netSalary;
  final double grossSalary;
  final double totalDeductions;
  final double nextMonthNet;
  final LanguageController lang;
  final AppColorPreset preset;
  final bool isBn;
  final VoidCallback onTapPayslip;

  @override
  State<SalaryOverviewCard> createState() => _SalaryOverviewCardState();
}

class _SalaryOverviewCardState extends State<SalaryOverviewCard> {
  bool _hideAmounts = false;

  List<Color> _gradientColors() {
    if (widget.preset == AppColorPreset.emerald) {
      return const [
        AppTheme.primaryDeep,
        AppTheme.darkGreen,
        AppTheme.primaryEmerald,
      ];
    }
    return [
      widget.preset.deep,
      Color.lerp(widget.preset.deep, widget.preset.primary, 0.5)!,
      widget.preset.primary,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.lang;
    final isBn = widget.isBn;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _gradientColors(),
        ),
        borderRadius: BorderRadius.circular(AppTheme.heroRadius),
        boxShadow: [
          BoxShadow(
            color: widget.preset.deep.withValues(alpha: 0.26),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _HeroGeometricPainter()),
            ),
          ),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.onTapPayslip,
              borderRadius: BorderRadius.circular(AppTheme.heroRadius),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                lang.tr('Net Monthly Salary', 'মাসিক নিট বেতন'),
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  widget.monthLabel,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Material(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () =>
                                setState(() => _hideAmounts = !_hideAmounts),
                            child: Padding(
                              padding: const EdgeInsets.all(7),
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 220),
                                child: Icon(
                                  _hideAmounts
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  key: ValueKey(_hideAmounts),
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 240),
                      switchInCurve: Curves.easeOut,
                      switchOutCurve: Curves.easeIn,
                      child: _hideAmounts
                          ? Text(
                              '৳ ••••••',
                              key: const ValueKey('masked_salary'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 33,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.5,
                              ),
                            )
                          : TweenAnimationBuilder<double>(
                              key: const ValueKey('visible_salary'),
                              tween: Tween<double>(
                                begin: 0,
                                end: widget.netSalary,
                              ),
                              duration: const Duration(milliseconds: 360),
                              curve: Curves.easeOutCubic,
                              builder: (context, animatedNet, _) => FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  BnFormatters.taka(animatedNet, isBn: isBn),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 34,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.6,
                                  ),
                                ),
                              ),
                            ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.16),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _BreakdownStat(
                              label: lang.tr('Gross Pay', 'মোট বেতন'),
                              value: _hideAmounts
                                  ? '৳ ••••'
                                  : BnFormatters.taka(
                                      widget.grossSalary,
                                      isBn: isBn,
                                    ),
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 28,
                            margin: const EdgeInsets.symmetric(horizontal: 8),
                            color: Colors.white.withValues(alpha: 0.2),
                          ),
                          Expanded(
                            child: _BreakdownStat(
                              label: lang.tr('Deductions', 'মোট কর্তন'),
                              value: _hideAmounts
                                  ? '৳ ••••'
                                  : BnFormatters.taka(
                                      widget.totalDeductions,
                                      isBn: isBn,
                                    ),
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 28,
                            margin: const EdgeInsets.symmetric(horizontal: 8),
                            color: Colors.white.withValues(alpha: 0.2),
                          ),
                          Expanded(
                            child: _BreakdownStat(
                              label: lang.tr('Next Month', 'পরবর্তী মাস'),
                              value: _hideAmounts
                                  ? '৳ ••••'
                                  : BnFormatters.taka(
                                      widget.nextMonthNet,
                                      isBn: isBn,
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.24),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                lang.tr('View Payslip', 'পে-স্লিপ দেখুন'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.arrow_forward_rounded,
                                color: Colors.white,
                                size: 15,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BreakdownStat extends StatelessWidget {
  const _BreakdownStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.78),
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _HeroGeometricPainter extends CustomPainter {
  const _HeroGeometricPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final fillPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.05)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(size.width * 0.92, size.height * 0.14),
      72,
      fillPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.78, size.height * 0.88),
      54,
      fillPaint,
    );

    final strokePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.07)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    canvas.drawCircle(
      Offset(size.width * 0.92, size.height * 0.14),
      102,
      strokePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
