import 'package:flutter/material.dart';

import 'package:employeer_app/domain/models/employee_profile.dart';
import 'package:employeer_app/domain/models/leave_record.dart';
import 'package:employeer_app/domain/use_cases/service_calculator.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/bn_formatters.dart';
import 'package:employeer_app/ui/core/widgets/shared_ui.dart';

/// Displays the full Recreation Leave (শ্রান্তি বিনোদন ছুটি) timeline sheet
/// up to the employee's PRL start date with collapsible elapsed history.
void showRecreationScheduleTimelineSheet({
  required BuildContext context,
  required EmployeeProfile profile,
  required LanguageController lang,
  List<LeaveRecord> leaves = const [],
}) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _RecreationLeaveTimelineSheet(
      profile: profile,
      lang: lang,
      leaves: leaves,
    ),
  );
}

class _RecreationLeaveTimelineSheet extends StatefulWidget {
  const _RecreationLeaveTimelineSheet({
    required this.profile,
    required this.lang,
    required this.leaves,
  });

  final EmployeeProfile profile;
  final LanguageController lang;
  final List<LeaveRecord> leaves;

  @override
  State<_RecreationLeaveTimelineSheet> createState() =>
      _RecreationLeaveTimelineSheetState();
}

class _RecreationLeaveTimelineSheetState
    extends State<_RecreationLeaveTimelineSheet> {
  bool _showAllHistory = false;

  bool _wasCycleTaken(DateTime cycleDate) {
    final recreationLeaves = widget.leaves.where(
      (l) => l.type == LeaveType.recreation,
    );
    for (final lv in recreationLeaves) {
      if ((lv.startDate.difference(cycleDate).inDays).abs() <= 180) {
        return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.lang;
    final bn = lang.isBn;
    final tokens = context.tokens;
    final rec = ServiceCalculator.calculateRecreationLeave(widget.profile);
    final schedule = ServiceCalculator.calculateUpcomingRecreationCycles(
      widget.profile,
    );
    final ret = ServiceCalculator.calculateRetirement(widget.profile);

    final pastCycles = schedule.cycles.where((c) => c.isCompleted).toList();
    final upcomingCycles = schedule.cycles
        .where((c) => !c.isCompleted)
        .toList();

    final hiddenPastCount = upcomingCycles.isNotEmpty && pastCycles.length > 1
        ? pastCycles.length - 1
        : 0;
    final visiblePast = (!_showAllHistory && hiddenPastCount > 0)
        ? [pastCycles.last]
        : pastCycles;
    final visibleCycles = [...visiblePast, ...upcomingCycles];

    return DraggableScrollableSheet(
      initialChildSize: 0.82,
      minChildSize: 0.5,
      maxChildSize: 0.94,
      expand: false,
      builder: (context, scrollCtrl) => ListView(
        controller: scrollCtrl,
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          Text(
            lang.tr(
              'Remaining Recreation Leave Schedule',
              'বাকি শ্রান্তি বিনোদন ছুটির পূর্ণাঙ্গ তালিকা',
            ),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${lang.tr('PRL Cutoff', 'পিআরএল শুরু')}: ${BnFormatters.date(ret.prlStartDate, isBn: bn)} • '
            '${lang.tr('Remaining', 'অবশিষ্ট')}: ${BnFormatters.number(schedule.remainingCount, isBn: bn)} ${lang.tr('cycles', 'টি')}',
            style: AppTypography.tabular(
              TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: tokens.primary,
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Highlight Card for Next Eligible Date / Currently Due Window
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: rec.isCurrentlyDue ? tokens.successSoft : tokens.softTint,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(
                color: (rec.isCurrentlyDue ? tokens.success : tokens.primary)
                    .withValues(alpha: 0.28),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      rec.isCurrentlyDue
                          ? Icons.verified_rounded
                          : Icons.event_available_rounded,
                      color: rec.isCurrentlyDue
                          ? tokens.success
                          : tokens.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        rec.isCurrentlyDue
                            ? lang.tr(
                                'Currently Eligible for Recreation Leave',
                                'বর্তমানে শ্রান্তি বিনোদন ছুটির যোগ্য',
                              )
                            : lang.tr(
                                'Next Recreation Leave Due',
                                'পরবর্তী শ্রান্তি বিনোদন ছুটি',
                              ),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                          color: rec.isCurrentlyDue
                              ? tokens.success
                              : tokens.deep,
                        ),
                      ),
                    ),
                    StatusBadge(
                      label: rec.isCurrentlyDue
                          ? lang.tr('Eligible Now', 'এখন প্রাপ্য')
                          : '${BnFormatters.number(rec.daysRemaining, isBn: bn)} ${lang.tr('days left', 'দিন বাকি')}',
                      tone: rec.isCurrentlyDue
                          ? AppStatusTone.success
                          : AppStatusTone.primary,
                      compact: true,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  BnFormatters.date(rec.nextEligibleDate, isBn: bn),
                  style: AppTypography.tabular(
                    TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: tokens.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _CycleCounterPill(
                        label: lang.tr('Remaining', 'ভবিষ্যতে পাবেন'),
                        value: BnFormatters.number(
                          schedule.remainingCount,
                          isBn: bn,
                        ),
                        color: tokens.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _CycleCounterPill(
                        label: lang.tr(
                          'Elapsed / Completed',
                          'অতিক্রান্ত চক্র',
                        ),
                        value: BnFormatters.number(
                          schedule.completedCount,
                          isBn: bn,
                        ),
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          if (schedule.cycles.isEmpty)
            AppEmptyState(
              icon: Icons.beach_access_outlined,
              title: lang.tr(
                'No remaining 3-year recreation leave cycles before PRL date.',
                'পিআরএল শুরুর আগে আর কোনো ৩ বছরের শ্রান্তি বিনোদন চক্র বাকি নেই।',
              ),
            )
          else ...[
            if (hiddenPastCount > 0) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () =>
                      setState(() => _showAllHistory = !_showAllHistory),
                  icon: Icon(
                    _showAllHistory
                        ? Icons.expand_less_rounded
                        : Icons.history_rounded,
                    size: 18,
                  ),
                  label: Text(
                    _showAllHistory
                        ? lang.tr(
                            'Hide Earlier Past Cycles',
                            'পূর্ববর্তী পুরোনো চক্র লুকান',
                          )
                        : lang.tr(
                            'Show $hiddenPastCount Earlier Past Cycles',
                            'পূর্ববর্তী আরও ${BnFormatters.number(hiddenPastCount)}টি চক্র দেখুন',
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
            ],
            for (var i = 0; i < visibleCycles.length; i++)
              _buildTimelineNode(
                context: context,
                cycle: visibleCycles[i],
                isLast: i == visibleCycles.length - 1,
                bn: bn,
                lang: lang,
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildTimelineNode({
    required BuildContext context,
    required ({
      int cycleNumber,
      DateTime eligibleDate,
      bool isCompleted,
      bool isNext,
      int daysRemaining,
    })
    cycle,
    required bool isLast,
    required bool bn,
    required LanguageController lang,
  }) {
    final tokens = context.tokens;
    final taken = cycle.isCompleted && _wasCycleTaken(cycle.eligibleDate);

    final (
      AppStatusTone tone,
      Color accent,
      String badgeLabel,
      String sub,
    ) = cycle.isCompleted
        ? (
            taken ? AppStatusTone.success : AppStatusTone.neutral,
            taken ? tokens.success : tokens.textSecondary,
            taken
                ? lang.tr('Taken', 'গৃহীত')
                : lang.tr('Elapsed', 'সময় অতিক্রান্ত'),
            taken
                ? lang.tr('Recorded in leave history', 'ছুটির ইতিহাসে সংরক্ষিত')
                : lang.tr('3-Year cycle elapsed', '৩ বছর মেয়াদ পূর্ণ হয়েছে'),
          )
        : (
            cycle.isNext ? AppStatusTone.primary : AppStatusTone.warning,
            cycle.isNext ? tokens.primary : tokens.warning,
            cycle.isNext
                ? lang.tr('Next Due', 'পরবর্তী')
                : lang.tr('Upcoming', 'আসন্ন'),
            '${lang.tr('In', 'বাকি')} ${BnFormatters.number(cycle.daysRemaining, isBn: bn)} ${lang.tr('days', 'দিন')}',
          );

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 32,
            child: Column(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: cycle.isNext
                        ? tokens.primary
                        : cycle.isCompleted
                        ? (taken ? tokens.successSoft : tokens.surfaceMuted)
                        : tokens.warningSoft,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: accent,
                      width: cycle.isNext ? 2 : 1.4,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    BnFormatters.number(cycle.cycleNumber, isBn: bn),
                    style: AppTypography.tabular(
                      TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: cycle.isNext ? Colors.white : accent,
                      ),
                    ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 3),
                      color: cycle.isCompleted
                          ? tokens.border
                          : accent.withValues(alpha: 0.35),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              margin: EdgeInsets.only(bottom: isLast ? 0 : 10),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: cycle.isNext ? tokens.softTint : tokens.surface,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: cycle.isNext
                      ? tokens.primary.withValues(alpha: 0.38)
                      : tokens.border,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          BnFormatters.date(cycle.eligibleDate, isBn: bn),
                          style: AppTypography.tabular(
                            TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: cycle.isCompleted && !taken
                                  ? tokens.textSecondary
                                  : tokens.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          sub,
                          style: AppTypography.tabular(
                            TextStyle(
                              fontSize: 12,
                              color: tokens.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge(label: badgeLabel, tone: tone, compact: true),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CycleCounterPill extends StatelessWidget {
  const _CycleCounterPill({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: AppTypography.amount(
              context,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, color: tokens.textSecondary),
          ),
        ],
      ),
    );
  }
}
