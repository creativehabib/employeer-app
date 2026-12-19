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
  bool _calendarView = false;
  int _calYear = DateTime.now().year;
  int _calMonth = DateTime.now().month;
  DateTime? _selectedDate;
  bool _didInitCalendar = false;

  static const _shortMonthsEn = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  static const _shortMonthsBn = [
    'জানু',
    'ফেব্রু',
    'মার্চ',
    'এপ্রি',
    'মে',
    'জুন',
    'জুলাই',
    'আগ',
    'সেপ্টে',
    'অক্টো',
    'নভে',
    'ডিসে',
  ];
  static const _fullMonthsEn = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  static const _fullMonthsBn = [
    'জানুয়ারি',
    'ফেব্রুয়ারি',
    'মার্চ',
    'এপ্রিল',
    'মে',
    'জুন',
    'জুলাই',
    'আগস্ট',
    'সেপ্টেম্বর',
    'অক্টোবর',
    'নভেম্বর',
    'ডিসেম্বর',
  ];

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _shortMonthYear(DateTime date, bool bn) {
    final m = (bn ? _shortMonthsBn : _shortMonthsEn)[date.month - 1];
    final y = BnFormatters.number(date.year, isBn: bn);
    return '$m $y';
  }

  String _fullMonthYear(int year, int month, bool bn) {
    final m = (bn ? _fullMonthsBn : _fullMonthsEn)[month - 1];
    final y = BnFormatters.number(year, isBn: bn);
    return '$m $y';
  }

  void _shiftMonth(int delta) {
    setState(() {
      var m = _calMonth + delta;
      var y = _calYear;
      while (m > 12) {
        m -= 12;
        y += 1;
      }
      while (m < 1) {
        m += 12;
        y -= 1;
      }
      _calYear = y;
      _calMonth = m;
    });
  }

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

    if (!_didInitCalendar) {
      _didInitCalendar = true;
      final focus = rec.nextEligibleDate;
      _calYear = focus.year;
      _calMonth = focus.month;
      _selectedDate = DateTime(focus.year, focus.month, focus.day);
    }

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
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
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
            SegmentedButton<bool>(
              segments: [
                ButtonSegment<bool>(
                  value: false,
                  icon: const Icon(Icons.view_list_rounded, size: 18),
                  label: Text(lang.tr('List View', 'লিস্ট ভিউ')),
                ),
                ButtonSegment<bool>(
                  value: true,
                  icon: const Icon(Icons.calendar_month_rounded, size: 18),
                  label: Text(lang.tr('Calendar View', 'ক্যালেন্ডার ভিউ')),
                ),
              ],
              selected: {_calendarView},
              onSelectionChanged: (sel) =>
                  setState(() => _calendarView = sel.first),
              showSelectedIcon: false,
              style: ButtonStyle(
                visualDensity: VisualDensity.compact,
                shape: WidgetStatePropertyAll(
                  RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (!_calendarView) ...[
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
            ] else ...[
              _buildCalendarView(
                context: context,
                cycles: schedule.cycles,
                bn: bn,
                lang: lang,
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildCalendarView({
    required BuildContext context,
    required List<
      ({
        int cycleNumber,
        DateTime eligibleDate,
        bool isCompleted,
        bool isNext,
        int daysRemaining,
      })
    >
    cycles,
    required bool bn,
    required LanguageController lang,
  }) {
    final tokens = context.tokens;
    final firstOfMonth = DateTime(_calYear, _calMonth, 1);
    final daysInMonth = DateUtils.getDaysInMonth(_calYear, _calMonth);
    final leadingBlanks = firstOfMonth.weekday % 7; // Sunday = 0
    final totalCells = ((leadingBlanks + daysInMonth + 6) ~/ 7) * 7;

    final weekdays = bn
        ? const ['রবি', 'সোম', 'মঙ্গল', 'বুধ', 'বৃহ', 'শুক্র', 'শনি']
        : const ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

    final today = DateTime.now();
    final selectedCycle = _selectedDate == null
        ? null
        : cycles
              .where((c) => _isSameDay(c.eligibleDate, _selectedDate!))
              .firstOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Quick jump chips to any cycle month
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: cycles.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, idx) {
              final c = cycles[idx];
              final isSelected =
                  _calYear == c.eligibleDate.year &&
                  _calMonth == c.eligibleDate.month;
              final taken = c.isCompleted && _wasCycleTaken(c.eligibleDate);
              final accent = c.isCompleted
                  ? (taken ? tokens.success : tokens.textSecondary)
                  : (c.isNext ? tokens.primary : tokens.warning);
              return ActionChip(
                onPressed: () {
                  setState(() {
                    _calYear = c.eligibleDate.year;
                    _calMonth = c.eligibleDate.month;
                    _selectedDate = DateTime(
                      c.eligibleDate.year,
                      c.eligibleDate.month,
                      c.eligibleDate.day,
                    );
                  });
                },
                avatar: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: accent,
                    shape: BoxShape.circle,
                  ),
                ),
                label: Text(
                  '${c.isNext ? '${lang.tr('Next', 'পরবর্তী')} • ' : ''}${_shortMonthYear(c.eligibleDate, bn)}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected ? tokens.primary : tokens.textPrimary,
                  ),
                ),
                backgroundColor: isSelected ? tokens.softTint : tokens.surface,
                side: BorderSide(
                  color: isSelected ? tokens.primary : tokens.border,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 6),
                visualDensity: VisualDensity.compact,
              );
            },
          ),
        ),
        const SizedBox(height: 12),

        // Calendar Card
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: tokens.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: tokens.border),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => _shiftMonth(-1),
                    icon: const Icon(Icons.chevron_left_rounded),
                    visualDensity: VisualDensity.compact,
                    tooltip: lang.tr('Previous month', 'আগের মাস'),
                  ),
                  Expanded(
                    child: Text(
                      _fullMonthYear(_calYear, _calMonth, bn),
                      textAlign: TextAlign.center,
                      style: AppTypography.tabular(
                        TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _shiftMonth(1),
                    icon: const Icon(Icons.chevron_right_rounded),
                    visualDensity: VisualDensity.compact,
                    tooltip: lang.tr('Next month', 'পরের মাস'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  for (var i = 0; i < 7; i++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(
                          weekdays[i],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: (i == 5 || i == 6)
                                ? tokens.error
                                : tokens.textSecondary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: totalCells,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 4,
                  crossAxisSpacing: 4,
                  childAspectRatio: 1.08,
                ),
                itemBuilder: (context, index) {
                  final dayNum = index - leadingBlanks + 1;
                  if (dayNum < 1 || dayNum > daysInMonth) {
                    return const SizedBox.shrink();
                  }
                  final cellDate = DateTime(_calYear, _calMonth, dayNum);
                  final isWeekend =
                      cellDate.weekday == DateTime.friday ||
                      cellDate.weekday == DateTime.saturday;
                  final isToday = _isSameDay(cellDate, today);
                  final isSelected =
                      _selectedDate != null &&
                      _isSameDay(cellDate, _selectedDate!);
                  final cycle = cycles
                      .where((c) => _isSameDay(c.eligibleDate, cellDate))
                      .firstOrNull;
                  final taken =
                      cycle != null &&
                      cycle.isCompleted &&
                      _wasCycleTaken(cycle.eligibleDate);

                  Color? fill;
                  Color? borderColor;
                  Color textColor = isWeekend
                      ? tokens.error
                      : tokens.textPrimary;

                  if (cycle != null) {
                    if (cycle.isNext) {
                      fill = tokens.primary;
                      textColor = Colors.white;
                    } else if (cycle.isCompleted) {
                      fill = taken ? tokens.successSoft : tokens.surfaceMuted;
                      borderColor = taken
                          ? tokens.success
                          : tokens.textSecondary.withValues(alpha: 0.45);
                      textColor = taken ? tokens.success : tokens.textSecondary;
                    } else {
                      fill = tokens.warningSoft;
                      borderColor = tokens.warning;
                      textColor = tokens.warning;
                    }
                  } else if (isSelected) {
                    fill = tokens.softTint;
                    borderColor = tokens.primary;
                  } else if (isToday) {
                    borderColor = tokens.primary.withValues(alpha: 0.5);
                  } else if (isWeekend) {
                    fill = tokens.error.withValues(alpha: 0.06);
                  }

                  return InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => setState(() => _selectedDate = cellDate),
                    child: Container(
                      decoration: BoxDecoration(
                        color: fill,
                        borderRadius: BorderRadius.circular(10),
                        border: (isSelected || borderColor != null)
                            ? Border.all(
                                color: isSelected
                                    ? tokens.primary
                                    : borderColor!,
                                width: isSelected ? 1.8 : 1.0,
                              )
                            : null,
                      ),
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            BnFormatters.number(dayNum, isBn: bn),
                            style: AppTypography.tabular(
                              TextStyle(
                                fontSize: 12.5,
                                fontWeight: cycle != null || isSelected
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: textColor,
                              ),
                            ),
                          ),
                          if (cycle != null)
                            Container(
                              width: 5,
                              height: 5,
                              margin: const EdgeInsets.only(top: 1),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: cycle.isNext ? Colors.white : textColor,
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  _LegendDot(
                    color: tokens.primary,
                    label: lang.tr('Next Due', 'পরবর্তী'),
                  ),
                  _LegendDot(
                    color: tokens.warning,
                    label: lang.tr('Upcoming', 'আসন্ন'),
                  ),
                  _LegendDot(
                    color: tokens.success,
                    label: lang.tr('Taken', 'গৃহীত'),
                  ),
                  _LegendDot(
                    color: tokens.textSecondary,
                    label: lang.tr('Elapsed', 'অতিক্রান্ত'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Selected day details
        if (selectedCycle != null)
          _buildTimelineNode(
            context: context,
            cycle: selectedCycle,
            isLast: true,
            bn: bn,
            lang: lang,
          )
        else if (_selectedDate != null)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: tokens.border),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.event_note_outlined,
                  size: 18,
                  color: tokens.textSecondary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${BnFormatters.date(_selectedDate!, isBn: bn)} • ${lang.tr('No recreation leave cycle due on this date. Use the chips above to jump to a cycle month.', 'এই তারিখে কোনো শ্রান্তি বিনোদন চক্র নেই। উপরের বাটনে ট্যাপ করে নির্দিষ্ট মাসে যান।')}',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: tokens.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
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

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: tokens.textSecondary,
          ),
        ),
      ],
    );
  }
}
