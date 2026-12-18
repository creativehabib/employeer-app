import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/bn_formatters.dart';

class CareerProgressCard extends StatelessWidget {
  const CareerProgressCard({
    super.key,
    required this.progress,
    required this.retirementAge,
    required this.completedText,
    required this.remainingText,
    required this.retirementDateText,
    required this.lang,
    required this.isBn,
    required this.accent,
    this.isInPrl = false,
    this.isRetired = false,
  });

  final double progress;
  final int retirementAge;
  final String completedText;
  final String remainingText;
  final String retirementDateText;
  final LanguageController lang;
  final bool isBn;
  final Color accent;
  final bool isInPrl;
  final bool isRetired;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? Colors.white : AppTheme.inkDark;
    final secondaryText = isDark ? Colors.white60 : AppTheme.mutedSlate;
    final trackColor = isDark
        ? accent.withValues(alpha: 0.2)
        : AppTheme.mintAccent;
    final pct = (progress * 100).toStringAsFixed(1);

    final statusLabel = isRetired
        ? lang.tr('Retired', 'অবসরপ্রাপ্ত')
        : isInPrl
        ? lang.tr('In PRL', 'পিআরএল চলছে')
        : '${BnFormatters.number(retirementAge, isBn: isBn)} ${lang.tr('yrs policy', 'বছর নীতি')}';

    return Container(
      decoration: AppTheme.cardDecoration(context, radius: 20),
      padding: const EdgeInsets.all(18),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 310;
          final ring = TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: progress.clamp(0.0, 1.0)),
            duration: const Duration(milliseconds: 380),
            curve: Curves.easeOutCubic,
            builder: (context, animatedValue, _) => SizedBox(
              width: 86,
              height: 86,
              child: CustomPaint(
                painter: _RingProgressPainter(
                  progress: animatedValue,
                  progressColor: accent,
                  trackColor: trackColor,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${BnFormatters.digits(pct, isBn: isBn)}%',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: primaryText,
                          letterSpacing: -0.3,
                        ),
                      ),
                      Text(
                        lang.tr('Done', 'সম্পন্ন'),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );

          final details = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      lang.tr('Career Journey', 'চাকরি জীবনের অগ্রগতি'),
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: primaryText,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: isRetired || isInPrl
                          ? AppTheme.warningAmber.withValues(alpha: 0.14)
                          : trackColor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: isRetired || isInPrl
                            ? const Color(0xFFB45309)
                            : accent,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _CareerMetricRow(
                label: lang.tr('Completed', 'সম্পন্ন'),
                value: completedText,
                primaryText: primaryText,
                secondaryText: secondaryText,
              ),
              const SizedBox(height: 4),
              _CareerMetricRow(
                label: lang.tr('Remaining', 'অবশিষ্ট'),
                value: remainingText,
                primaryText: primaryText,
                secondaryText: secondaryText,
              ),
              const SizedBox(height: 4),
              _CareerMetricRow(
                label: lang.tr('Retirement', 'অবসর তারিখ'),
                value: retirementDateText,
                primaryText: accent,
                secondaryText: secondaryText,
              ),
            ],
          );

          if (isCompact) {
            return Column(
              children: [ring, const SizedBox(height: 14), details],
            );
          }

          return Row(
            children: [
              ring,
              const SizedBox(width: 16),
              Expanded(child: details),
            ],
          );
        },
      ),
    );
  }
}

class _CareerMetricRow extends StatelessWidget {
  const _CareerMetricRow({
    required this.label,
    required this.value,
    required this.primaryText,
    required this.secondaryText,
  });

  final String label;
  final String value;
  final Color primaryText;
  final Color secondaryText;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label: ',
          style: TextStyle(
            fontSize: 12,
            color: secondaryText,
            fontWeight: FontWeight.w500,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 12.5,
              color: primaryText,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }
}

class _RingProgressPainter extends CustomPainter {
  const _RingProgressPainter({
    required this.progress,
    required this.progressColor,
    required this.trackColor,
  });

  final double progress;
  final Color progressColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 8.5;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        progressPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingProgressPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.progressColor != progressColor ||
      oldDelegate.trackColor != trackColor;
}
