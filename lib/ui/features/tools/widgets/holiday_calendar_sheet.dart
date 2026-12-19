import 'package:flutter/material.dart';

import 'package:employeer_app/data/services/bd_payscale_data.dart';
import 'package:employeer_app/data/services/govt_holidays_service.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/bn_formatters.dart';
import 'package:employeer_app/ui/core/widgets/shared_ui.dart';
import 'package:employeer_app/ui/features/dashboard/view_models/employee_view_model.dart';

typedef _HolidayEntry = ({
  String? id,
  DateTime date,
  String title,
  String category,
  int days,
  bool isCustom,
  Map<String, dynamic>? raw,
});

void showHolidayCalendarSheet({
  required BuildContext context,
  required EmployeeViewModel viewModel,
  required LanguageController lang,
}) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _HolidayCalendarSheet(viewModel: viewModel, lang: lang),
  );
}

class _HolidayCalendarSheet extends StatefulWidget {
  const _HolidayCalendarSheet({required this.viewModel, required this.lang});

  final EmployeeViewModel viewModel;
  final LanguageController lang;

  @override
  State<_HolidayCalendarSheet> createState() => _HolidayCalendarSheetState();
}

class _HolidayCalendarSheetState extends State<_HolidayCalendarSheet> {
  late int _selectedYear;
  late int _selectedMonth;
  DateTime? _selectedDay;
  String _scopeFilter = 'all'; // 'all' | 'govt' | 'org'
  bool _calendarView = false;
  List<GovtHolidayEntry> _remoteGovtHolidays = const [];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedYear = now.year < 2026 ? 2026 : now.year;
    _selectedMonth = (now.year == _selectedYear) ? now.month : 1;
    _loadRemoteGovtHolidays();
  }

  Future<void> _loadRemoteGovtHolidays() async {
    final cached = await GovtHolidaysService.loadCached();
    if (mounted && cached.isNotEmpty) {
      setState(() => _remoteGovtHolidays = cached);
    }
    final remote = await GovtHolidaysService.fetchRemote();
    if (mounted && remote.isNotEmpty) {
      setState(() => _remoteGovtHolidays = remote);
    }
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  bool _holidayCoversDate(_HolidayEntry h, DateTime day) {
    final start = _dateOnly(h.date);
    final end = start.add(Duration(days: (h.days - 1).clamp(0, 90)));
    final target = _dateOnly(day);
    return !target.isBefore(start) && !target.isAfter(end);
  }

  Future<void> _showHolidayForm({Map<String, dynamic>? existing}) async {
    final lang = widget.lang;
    final bn = lang.isBn;
    final titleCtrl = TextEditingController(
      text: existing?['title'] as String? ?? '',
    );
    final daysCtrl = TextEditingController(text: '${existing?['days'] ?? 1}');
    var pickedDate = existing?['date'] != null
        ? (DateTime.tryParse(existing!['date'] as String) ??
              DateTime(_selectedYear, _selectedMonth, 15))
        : DateTime(_selectedYear, _selectedMonth, 15);
    var category = existing?['category'] as String? ?? 'Institution';

    final saved = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dCtx) => StatefulBuilder(
        builder: (dCtx, setD) => AlertDialog(
          title: Text(
            existing == null
                ? lang.tr(
                    'Add Institution Holiday',
                    'প্রতিষ্ঠানের ছুটি যোগ করুন',
                  )
                : lang.tr('Edit Institution Holiday', 'ছুটি সম্পাদনা করুন'),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: InputDecoration(
                    labelText: lang.tr(
                      'Holiday Title',
                      'ছুটির নাম (যেমন: প্রতিষ্ঠা দিবস)',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String>(
                        initialValue: category,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: lang.tr('Category', 'ধরন'),
                        ),
                        items: [
                          DropdownMenuItem(
                            value: 'Institution',
                            child: Text(lang.tr('Institution', 'প্রতিষ্ঠান')),
                          ),
                          DropdownMenuItem(
                            value: 'Academic',
                            child: Text(lang.tr('Academic', 'একাডেমিক')),
                          ),
                          DropdownMenuItem(
                            value: 'Executive',
                            child: Text(lang.tr('Executive', 'নির্বাহী')),
                          ),
                          DropdownMenuItem(
                            value: 'Optional',
                            child: Text(lang.tr('Optional', 'ঐচ্ছিক')),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setD(() => category = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: daysCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: lang.tr('Days', 'দিন'),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                AppDatePickerField(
                  label: lang.tr('Start Date', 'শুরুর তারিখ'),
                  valueText: BnFormatters.date(pickedDate, isBn: bn),
                  icon: Icons.calendar_today_outlined,
                  onTap: () async {
                    final res = await showDatePicker(
                      context: dCtx,
                      initialDate: pickedDate,
                      firstDate: DateTime(2025),
                      lastDate: DateTime(2032),
                    );
                    if (res != null) setD(() => pickedDate = res);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dCtx),
              child: Text(lang.tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () {
                final title = titleCtrl.text.trim();
                if (title.isEmpty) return;
                final days = (int.tryParse(daysCtrl.text.trim()) ?? 1).clamp(
                  1,
                  90,
                );
                Navigator.pop(dCtx, {
                  'id':
                      existing?['id'] ??
                      'orgh_${DateTime.now().millisecondsSinceEpoch}',
                  'title': title,
                  'category': category,
                  'days': days,
                  'date': pickedDate.toIso8601String(),
                });
              },
              child: Text(lang.tr('Save', 'সংরক্ষণ')),
            ),
          ],
        ),
      ),
    );

    if (saved != null) {
      final list = widget.viewModel.getServiceMetaList('org_holidays');
      final updated = existing == null
          ? [...list, saved]
          : list.map((e) => e['id'] == saved['id'] ? saved : e).toList();
      await widget.viewModel.saveServiceMetaList('org_holidays', updated);
      if (mounted) {
        setState(() {
          _selectedYear = pickedDate.year;
          _selectedMonth = pickedDate.month;
          _selectedDay = _dateOnly(pickedDate);
        });
      }
    }
  }

  Future<void> _deleteCustomHoliday(String? id) async {
    if (id == null) return;
    final list = widget.viewModel.getServiceMetaList('org_holidays');
    final updated = list.where((e) => e['id'] != id).toList();
    await widget.viewModel.saveServiceMetaList('org_holidays', updated);
    if (mounted) setState(() {});
  }

  List<_HolidayEntry> _buildMergedHolidays(
    List<Map<String, dynamic>> customOrgList,
  ) {
    final bn = widget.lang.isBn;
    final merged = <_HolidayEntry>[];

    if (_scopeFilter == 'all' || _scopeFilter == 'govt') {
      final seenKeys = <String>{};
      for (final h in _remoteGovtHolidays) {
        if (h.date.year != _selectedYear) continue;
        final k =
            '${h.date.year}-${h.date.month}-${h.date.day}-${h.title.toLowerCase()}';
        seenKeys.add(k);
        merged.add((
          id: h.id,
          date: h.date,
          title: h.title,
          category: h.category,
          days: h.days,
          isCustom: false,
          raw: null,
        ));
      }
      for (final h in BdPayScaleData.govtHolidays) {
        if (h.date.year != _selectedYear) continue;
        final kEn =
            '${h.date.year}-${h.date.month}-${h.date.day}-${h.titleEn.toLowerCase()}';
        final kBn =
            '${h.date.year}-${h.date.month}-${h.date.day}-${h.titleBn.toLowerCase()}';
        if (seenKeys.contains(kEn) || seenKeys.contains(kBn)) continue;
        merged.add((
          id: null,
          date: h.date,
          title: bn ? h.titleBn : h.titleEn,
          category: h.category,
          days: 1,
          isCustom: false,
          raw: null,
        ));
      }
    }

    if (_scopeFilter == 'all' || _scopeFilter == 'org') {
      for (final m in customOrgList) {
        final d = DateTime.tryParse(m['date'] as String? ?? '');
        if (d == null || d.year != _selectedYear) continue;
        merged.add((
          id: m['id'] as String?,
          date: d,
          title: m['title'] as String? ?? '',
          category: m['category'] as String? ?? 'Institution',
          days: (m['days'] as num?)?.toInt() ?? 1,
          isCustom: true,
          raw: m,
        ));
      }
    }

    merged.sort((a, b) => a.date.compareTo(b.date));
    return merged;
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.lang;
    final bn = lang.isBn;
    final tokens = context.tokens;
    final orgName = widget.viewModel.profile.organizationName.trim();
    final orgLabel = orgName.isEmpty
        ? lang.tr('Institution', 'প্রতিষ্ঠান')
        : orgName;
    final customOrgList = widget.viewModel.getServiceMetaList('org_holidays');
    final merged = _buildMergedHolidays(customOrgList);

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.55,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollCtrl) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header row with clean short title (no wrapping!)
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lang.tr('Holiday Calendar', 'ছুটির ক্যালেন্ডার'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: tokens.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        lang.tr(
                          'Govt & Institution Holidays',
                          'সরকারি ও নিজ প্রতিষ্ঠানের ছুটি',
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  decoration: BoxDecoration(
                    color: tokens.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: tokens.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        onPressed: _selectedYear <= 2020
                            ? null
                            : () => setState(() {
                                _selectedYear -= 1;
                                _selectedDay = null;
                              }),
                        icon: const Icon(Icons.chevron_left_rounded, size: 18),
                        visualDensity: VisualDensity.compact,
                        tooltip: lang.tr('Previous year', 'আগের বছর'),
                      ),
                      Text(
                        BnFormatters.number(_selectedYear, isBn: bn),
                        style: AppTypography.tabular(
                          TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: tokens.textPrimary,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _selectedYear >= 2050
                            ? null
                            : () => setState(() {
                                _selectedYear += 1;
                                _selectedDay = null;
                              }),
                        icon: const Icon(Icons.chevron_right_rounded, size: 18),
                        visualDensity: VisualDensity.compact,
                        tooltip: lang.tr('Next year', 'পরের বছর'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // View toggle: List vs Calendar
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                  value: false,
                  icon: const Icon(Icons.view_agenda_outlined, size: 17),
                  label: Text(lang.tr('List View', 'লিস্ট ভিউ')),
                ),
                ButtonSegment(
                  value: true,
                  icon: const Icon(Icons.calendar_month_outlined, size: 17),
                  label: Text(lang.tr('Calendar View', 'ক্যালেন্ডার ভিউ')),
                ),
              ],
              selected: {_calendarView},
              onSelectionChanged: (s) => setState(() {
                _calendarView = s.first;
                if (_calendarView) {
                  _selectedDay = null;
                }
              }),
            ),
            const SizedBox(height: 10),

            // Scope filter chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(
                    label: Text(lang.tr('All Holidays', 'সব ছুটি')),
                    selected: _scopeFilter == 'all',
                    onSelected: (_) => setState(() => _scopeFilter = 'all'),
                  ),
                  const SizedBox(width: 6),
                  ChoiceChip(
                    label: Text(lang.tr('BD Govt', 'সরকারি')),
                    selected: _scopeFilter == 'govt',
                    onSelected: (_) => setState(() => _scopeFilter = 'govt'),
                  ),
                  const SizedBox(width: 6),
                  ChoiceChip(
                    label: Text(orgLabel),
                    selected: _scopeFilter == 'org',
                    onSelected: (_) => setState(() => _scopeFilter = 'org'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Action row
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(lang.tr('Add Holiday', 'ছুটি যোগ করুন')),
                  onPressed: () => _showHolidayForm(),
                ),
                if (customOrgList.isEmpty)
                  ActionChip(
                    avatar: const Icon(Icons.school_outlined, size: 16),
                    label: Text(
                      lang.tr(
                        'Load Sample University Calendar',
                        'নমুনা বিশ্ববিদ্যালয় ছুটি যোগ',
                      ),
                      style: const TextStyle(fontSize: 12),
                    ),
                    onPressed: () async {
                      final samples = [
                        {
                          'id': 'nu_1',
                          'title': bn
                              ? 'জাতীয় বিশ্ববিদ্যালয় প্রতিষ্ঠা দিবস'
                              : 'National University Foundation Day',
                          'category': 'Institution',
                          'days': 1,
                          'date': DateTime(
                            _selectedYear,
                            10,
                            21,
                          ).toIso8601String(),
                        },
                        {
                          'id': 'nu_2',
                          'title': bn
                              ? 'গ্রীষ্মকালীন অবকাশ (প্রতিষ্ঠান)'
                              : 'Summer Academic Vacation',
                          'category': 'Academic',
                          'days': 7,
                          'date': DateTime(
                            _selectedYear,
                            6,
                            14,
                          ).toIso8601String(),
                        },
                        {
                          'id': 'nu_3',
                          'title': bn
                              ? 'শীতকালীন অবকাশ (প্রতিষ্ঠান)'
                              : 'Winter Academic Vacation',
                          'category': 'Academic',
                          'days': 10,
                          'date': DateTime(
                            _selectedYear,
                            12,
                            20,
                          ).toIso8601String(),
                        },
                      ];
                      await widget.viewModel.saveServiceMetaList(
                        'org_holidays',
                        samples,
                      );
                      if (mounted) {
                        setState(() => _scopeFilter = 'org');
                      }
                    },
                  ),
              ],
            ),
            const SizedBox(height: 10),

            // Body: either List View or Calendar View
            Expanded(
              child: _calendarView
                  ? _buildCalendarView(
                      context: context,
                      merged: merged,
                      scrollCtrl: scrollCtrl,
                    )
                  : _buildListView(
                      context: context,
                      merged: merged,
                      scrollCtrl: scrollCtrl,
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildListView({
    required BuildContext context,
    required List<_HolidayEntry> merged,
    required ScrollController scrollCtrl,
  }) {
    final lang = widget.lang;
    final bn = lang.isBn;
    final tokens = context.tokens;

    if (merged.isEmpty) {
      return AppEmptyState(
        icon: Icons.event_busy_outlined,
        title: lang.tr(
          'No holidays in this filter',
          'এই ফিল্টারে কোনো ছুটি নেই',
        ),
        subtitle: lang.tr(
          'Tap "Add Holiday" to create your institution calendar.',
          '"ছুটি যোগ করুন" চেপে আপনার প্রতিষ্ঠানের ছুটি যুক্ত করুন।',
        ),
      );
    }

    return ListView.separated(
      controller: scrollCtrl,
      itemCount: merged.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, idx) => _buildHolidayCard(
        context: context,
        h: merged[idx],
        bn: bn,
        tokens: tokens,
      ),
    );
  }

  Widget _buildCalendarView({
    required BuildContext context,
    required List<_HolidayEntry> merged,
    required ScrollController scrollCtrl,
  }) {
    final lang = widget.lang;
    final bn = lang.isBn;
    final tokens = context.tokens;

    final firstOfMonth = DateTime(_selectedYear, _selectedMonth, 1);
    final daysInMonth = DateTime(_selectedYear, _selectedMonth + 1, 0).day;
    // Sunday = 0 .. Saturday = 6
    final leadingBlanks = firstOfMonth.weekday % 7;
    final totalCells = ((leadingBlanks + daysInMonth + 6) ~/ 7) * 7;
    final today = _dateOnly(DateTime.now());

    final monthHolidays = merged.where((h) {
      final start = _dateOnly(h.date);
      final end = start.add(Duration(days: (h.days - 1).clamp(0, 90)));
      final mStart = DateTime(_selectedYear, _selectedMonth, 1);
      final mEnd = DateTime(_selectedYear, _selectedMonth, daysInMonth);
      return !end.isBefore(mStart) && !start.isAfter(mEnd);
    }).toList();

    final displayedHolidays = _selectedDay == null
        ? monthHolidays
        : monthHolidays
              .where((h) => _holidayCoversDate(h, _selectedDay!))
              .toList();

    final weekdays = bn
        ? const ['রবি', 'সোম', 'মঙ্গল', 'বুধ', 'বৃহঃ', 'শুক্র', 'শনি']
        : const ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

    return ListView(
      controller: scrollCtrl,
      children: [
        AppSurfaceCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              // Month navigator
              Row(
                children: [
                  IconButton(
                    tooltip: lang.tr('Previous Month', 'আগের মাস'),
                    onPressed: _selectedMonth > 1
                        ? () => setState(() {
                            _selectedMonth--;
                            _selectedDay = null;
                          })
                        : null,
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          BnFormatters.monthYear(firstOfMonth, isBn: bn),
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: tokens.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${BnFormatters.number(monthHolidays.length, isBn: bn)} ${lang.tr('holidays this month', 'টি ছুটি এই মাসে')}',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: tokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: lang.tr('Next Month', 'পরের মাস'),
                    onPressed: _selectedMonth < 12
                        ? () => setState(() {
                            _selectedMonth++;
                            _selectedDay = null;
                          })
                        : null,
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              // Weekday headers
              Row(
                children: [
                  for (var i = 0; i < 7; i++)
                    Expanded(
                      child: Center(
                        child: Text(
                          weekdays[i],
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: (i == 5 || i == 6)
                                ? tokens.error.withValues(alpha: 0.8)
                                : tokens.textSecondary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              // Month day grid
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: totalCells,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 4,
                  crossAxisSpacing: 4,
                  childAspectRatio: 1.0,
                ),
                itemBuilder: (context, index) {
                  final dayNum = index - leadingBlanks + 1;
                  if (dayNum < 1 || dayNum > daysInMonth) {
                    return const SizedBox.shrink();
                  }

                  final cellDate = DateTime(
                    _selectedYear,
                    _selectedMonth,
                    dayNum,
                  );
                  final isWeekend =
                      cellDate.weekday == DateTime.friday ||
                      cellDate.weekday == DateTime.saturday;
                  final isToday = cellDate == today;
                  final isSelected =
                      _selectedDay != null &&
                      _dateOnly(_selectedDay!) == cellDate;

                  final dayHits = monthHolidays
                      .where((h) => _holidayCoversDate(h, cellDate))
                      .toList();
                  final hasGovt = dayHits.any((h) => !h.isCustom);
                  final hasCustom = dayHits.any((h) => h.isCustom);

                  final bgColor = isSelected
                      ? tokens.primary
                      : hasCustom
                      ? tokens.warningSoft
                      : hasGovt
                      ? tokens.softTint
                      : isWeekend
                      ? tokens.errorSoft.withValues(alpha: 0.5)
                      : Colors.transparent;

                  final textColor = isSelected
                      ? Colors.white
                      : hasCustom
                      ? tokens.warning
                      : hasGovt
                      ? tokens.primary
                      : isWeekend
                      ? tokens.error
                      : tokens.textPrimary;

                  return InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () {
                      setState(() {
                        if (_selectedDay == cellDate) {
                          _selectedDay = null;
                        } else {
                          _selectedDay = cellDate;
                        }
                      });
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: bgColor,
                        borderRadius: BorderRadius.circular(10),
                        border: isToday && !isSelected
                            ? Border.all(color: tokens.primary, width: 1.6)
                            : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            BnFormatters.number(dayNum, isBn: bn),
                            style: AppTypography.tabular(
                              TextStyle(
                                fontSize: 12.5,
                                fontWeight: (hasGovt || hasCustom || isSelected)
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: textColor,
                              ),
                            ),
                          ),
                          if (hasGovt || hasCustom) ...[
                            const SizedBox(height: 2),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (hasGovt)
                                  _dot(
                                    isSelected ? Colors.white : tokens.primary,
                                  ),
                                if (hasGovt && hasCustom)
                                  const SizedBox(width: 2),
                                if (hasCustom)
                                  _dot(
                                    isSelected ? Colors.white : tokens.warning,
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              // Legend
              Wrap(
                spacing: 12,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  _legendItem(tokens.primary, lang.tr('Govt', 'সরকারি')),
                  _legendItem(
                    tokens.warning,
                    lang.tr('Institution', 'প্রতিষ্ঠান'),
                  ),
                  _legendItem(
                    tokens.error.withValues(alpha: 0.75),
                    lang.tr('Weekend', 'সাপ্তাহিক'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Text(
                _selectedDay == null
                    ? lang.tr(
                        'Holidays in ${BnFormatters.monthYear(firstOfMonth, isBn: bn)}',
                        '${BnFormatters.monthYear(firstOfMonth, isBn: bn)}-এর ছুটিসমূহ',
                      )
                    : BnFormatters.date(_selectedDay!, isBn: bn),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: tokens.textPrimary,
                ),
              ),
            ),
            if (_selectedDay != null)
              TextButton(
                onPressed: () => setState(() => _selectedDay = null),
                child: Text(lang.tr('Show Month', 'পুরো মাস')),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (displayedHolidays.isEmpty)
          AppSurfaceCard(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                _selectedDay == null
                    ? lang.tr(
                        'No holidays scheduled in this month.',
                        'এই মাসে কোনো নির্ধারিত ছুটি নেই।',
                      )
                    : lang.tr(
                        'No holiday on this date.',
                        'এই তারিখে কোনো ছুটি নেই।',
                      ),
                textAlign: TextAlign.center,
                style: TextStyle(color: tokens.textSecondary, fontSize: 13),
              ),
            ),
          )
        else
          for (final h in displayedHolidays) ...[
            _buildHolidayCard(context: context, h: h, bn: bn, tokens: tokens),
            const SizedBox(height: 8),
          ],
      ],
    );
  }

  Widget _dot(Color color) {
    return Container(
      width: 5,
      height: 5,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }

  Widget _legendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            color: context.tokens.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildHolidayCard({
    required BuildContext context,
    required _HolidayEntry h,
    required bool bn,
    required AppColorTokens tokens,
  }) {
    final lang = widget.lang;
    final isLongWeekend =
        h.date.weekday == DateTime.thursday ||
        h.date.weekday == DateTime.sunday;
    final accent = h.isCustom ? tokens.warning : tokens.primary;
    final accentSoft = h.isCustom ? tokens.warningSoft : tokens.softTint;
    final daysNote = h.days > 1
        ? ' • ${BnFormatters.number(h.days, isBn: bn)} ${lang.tr('days', 'দিন')}'
        : '';

    return AppSurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accentSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  BnFormatters.number(h.date.day, isBn: bn),
                  style: AppTypography.tabular(
                    TextStyle(
                      color: accent,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      height: 1.0,
                    ),
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  bn
                      ? const [
                          'জানু',
                          'ফেব্রু',
                          'মার্চ',
                          'এপ্রিল',
                          'মে',
                          'জুন',
                          'জুলাই',
                          'আগস্ট',
                          'সেপ্টে',
                          'অক্টো',
                          'নভে',
                          'ডিসে',
                        ][h.date.month - 1]
                      : const [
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
                        ][h.date.month - 1],
                  maxLines: 1,
                  style: TextStyle(
                    color: accent,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    height: 1.0,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  h.title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: tokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${BnFormatters.date(h.date, isBn: bn)} • ${h.category}$daysNote',
                  style: AppTypography.tabular(
                    TextStyle(fontSize: 12, color: tokens.textSecondary),
                  ),
                ),
              ],
            ),
          ),
          if (h.isCustom) ...[
            IconButton(
              tooltip: lang.tr('Edit', 'সম্পাদনা'),
              icon: Icon(Icons.edit_outlined, size: 18, color: tokens.primary),
              onPressed: () => _showHolidayForm(existing: h.raw),
            ),
            IconButton(
              tooltip: lang.tr('Delete', 'মুছুন'),
              icon: Icon(
                Icons.delete_outline_rounded,
                size: 18,
                color: tokens.error,
              ),
              onPressed: () => _deleteCustomHoliday(h.id),
            ),
          ] else if (isLongWeekend)
            StatusBadge(
              label: lang.tr('3-Day', 'টানা ৩ দিন'),
              tone: AppStatusTone.warning,
              compact: true,
            ),
        ],
      ),
    );
  }
}
