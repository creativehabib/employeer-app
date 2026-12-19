import 'package:flutter/material.dart';

import 'package:employeer_app/data/services/bd_payscale_data.dart';
import 'package:employeer_app/data/services/govt_holidays_service.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/bn_formatters.dart';
import 'package:employeer_app/ui/core/widgets/shared_ui.dart';

/// Full-screen Admin manager to add, edit, delete, and publish Bangladesh
/// government holidays for any year (2026, 2027, 2028, 2029+) directly to
/// Firestore `/app_config/govt_holidays` without shipping a new APK.
class AdminHolidaysScreen extends StatefulWidget {
  const AdminHolidaysScreen({super.key, required this.languageController});

  final LanguageController languageController;

  @override
  State<AdminHolidaysScreen> createState() => _AdminHolidaysScreenState();
}

class _AdminHolidaysScreenState extends State<AdminHolidaysScreen> {
  int _selectedYear = DateTime.now().year < 2026 ? 2026 : DateTime.now().year;
  List<GovtHolidayEntry> _allHolidays = [];
  bool _loading = true;
  bool _publishing = false;
  bool _hasUnsavedChanges = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  List<GovtHolidayEntry> _seedDefaultsForMissingYears(
    List<GovtHolidayEntry> remote,
  ) {
    final result = [...remote];
    final existingKeys = remote
        .map((e) => '${e.date.year}-${e.date.month}-${e.date.day}-${e.title}')
        .toSet();
    for (final h in BdPayScaleData.govtHolidays) {
      final title = h.titleEn;
      final key = '${h.date.year}-${h.date.month}-${h.date.day}-$title';
      if (existingKeys.contains(key)) continue;
      final id =
          'seed_${h.date.year}_${h.date.month}_${h.date.day}_${title.hashCode}';
      result.add(
        GovtHolidayEntry(
          id: id,
          date: h.date,
          title: title,
          category: h.category,
          days: 1,
        ),
      );
    }
    result.sort((a, b) => a.date.compareTo(b.date));
    return result;
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final cached = await GovtHolidaysService.loadCached();
    if (mounted && cached.isNotEmpty) {
      setState(() {
        _allHolidays = _seedDefaultsForMissingYears(cached);
        _loading = false;
      });
    }
    final remote = await GovtHolidaysService.fetchRemote();
    if (!mounted) return;
    setState(() {
      _allHolidays = _seedDefaultsForMissingYears(remote);
      _loading = false;
      _hasUnsavedChanges = false;
    });
  }

  Future<void> _openEditor({GovtHolidayEntry? existing}) async {
    final lang = widget.languageController;
    final saved = await showModalBottomSheet<GovtHolidayEntry>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => _HolidayEditorSheet(
        initialYear: _selectedYear,
        existing: existing,
        lang: lang,
      ),
    );
    if (saved == null) return;
    setState(() {
      if (existing != null) {
        final idx = _allHolidays.indexWhere((e) => e.id == existing.id);
        if (idx >= 0) {
          _allHolidays[idx] = saved;
        } else {
          _allHolidays.add(saved);
        }
      } else {
        _allHolidays.add(saved);
      }
      _allHolidays.sort((a, b) => a.date.compareTo(b.date));
      _selectedYear = saved.date.year;
      _hasUnsavedChanges = true;
    });
    if (!mounted) return;
    final tokens = context.tokens;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: tokens.primary,
          duration: const Duration(seconds: 3),
          content: Row(
            children: [
              const Icon(
                Icons.check_circle_outline_rounded,
                color: Colors.white,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  existing != null
                      ? lang.tr(
                          'Holiday updated. Tap Publish to sync for all users.',
                          'ছুটি আপডেট হয়েছে। সবার জন্য সিঙ্ক করতে Publish চাপুন।',
                        )
                      : lang.tr(
                          'Holiday added. Tap Publish to sync for all users.',
                          'ছুটি যোগ হয়েছে। সবার জন্য সিঙ্ক করতে Publish চাপুন।',
                        ),
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      );
  }

  void _deleteEntry(GovtHolidayEntry entry) {
    final lang = widget.languageController;
    setState(() {
      _allHolidays.removeWhere((e) => e.id == entry.id);
      _hasUnsavedChanges = true;
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
          content: Text(
            lang.tr(
              'Holiday removed. Tap Publish to sync changes.',
              'ছুটি মুছে ফেলা হয়েছে। পরিবর্তন প্রকাশ করতে Publish চাপুন।',
            ),
          ),
        ),
      );
  }

  Future<void> _publish() async {
    final lang = widget.languageController;
    final tokens = context.tokens;
    setState(() => _publishing = true);
    final result = await GovtHolidaysService.publishHolidays(_allHolidays);
    if (!mounted) return;
    setState(() {
      _publishing = false;
      if (result.cloudError == null) {
        _hasUnsavedChanges = false;
      }
    });
    final hasError = result.cloudError != null;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: hasError ? tokens.error : tokens.success,
          duration: const Duration(seconds: 4),
          content: Row(
            children: [
              Icon(
                hasError
                    ? Icons.error_outline_rounded
                    : Icons.cloud_done_rounded,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  hasError
                      ? lang.tr(
                          'Saved locally only — sync failed: ${result.cloudError}',
                          'লোকালি সেভ হয়েছে, কিন্তু সার্ভারে সিঙ্ক হয়নি: ${result.cloudError}',
                        )
                      : lang.tr(
                          'Published! All users will see the updated holidays.',
                          'সফলভাবে প্রকাশিত হয়েছে! সব ব্যবহারকারী নতুন ছুটি দেখতে পাবেন।',
                        ),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.languageController;
    final bn = lang.isBn;
    final tokens = context.tokens;
    final yearItems = _allHolidays
        .where((h) => h.date.year == _selectedYear)
        .toList();

    return Scaffold(
      backgroundColor: tokens.background,
      appBar: AppBar(
        title: Text(
          lang.tr('Manage Govt Holidays', 'সরকারি ছুটি ব্যবস্থাপনা'),
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        actions: [
          IconButton(
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: lang.tr('Reload', 'রিফ্রেশ'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add_rounded),
        label: Text(lang.tr('Add Holiday', 'ছুটি যোগ করুন')),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: BoxDecoration(
            color: tokens.surface,
            border: Border(top: BorderSide(color: tokens.border)),
          ),
          child: FilledButton.icon(
            onPressed: _publishing ? null : _publish,
            icon: _publishing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.cloud_upload_outlined),
            label: Text(
              _hasUnsavedChanges
                  ? lang.tr(
                      'Publish Changes to All Users',
                      'পরিবর্তনগুলো সবার জন্য প্রকাশ করুন',
                    )
                  : lang.tr('Publish Holiday List', 'ছুটির তালিকা প্রকাশ করুন'),
            ),
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
              children: [
                AppSurfaceCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: _selectedYear <= 2020
                            ? null
                            : () => setState(() => _selectedYear -= 1),
                        icon: const Icon(Icons.chevron_left_rounded),
                        tooltip: lang.tr('Previous year', 'আগের বছর'),
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              BnFormatters.number(_selectedYear, isBn: bn),
                              style: AppTypography.tabular(
                                TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: tokens.primary,
                                ),
                              ),
                            ),
                            Text(
                              '${BnFormatters.number(yearItems.length, isBn: bn)} ${lang.tr('holidays listed', 'টি ছুটি তালিকাভুক্ত')}',
                              style: TextStyle(
                                fontSize: 12,
                                color: tokens.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: _selectedYear >= 2050
                            ? null
                            : () => setState(() => _selectedYear += 1),
                        icon: const Icon(Icons.chevron_right_rounded),
                        tooltip: lang.tr('Next year', 'পরের বছর'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (_hasUnsavedChanges) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.warningSoft,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(
                        color: tokens.warning.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.cloud_upload_outlined,
                          size: 18,
                          color: tokens.warning,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            lang.tr(
                              'Unpublished changes. Tap "Publish Changes" below to update all users.',
                              'অপ্রকাশিত পরিবর্তন রয়েছে। সবার জন্য আপডেট করতে নিচের "প্রকাশ করুন" বাটনে চাপুন।',
                            ),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: tokens.warning,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                if (yearItems.isEmpty)
                  AppEmptyState(
                    icon: Icons.event_busy_outlined,
                    title: lang.tr(
                      'No holidays added for $_selectedYear yet.',
                      '${BnFormatters.number(_selectedYear, isBn: bn)} সালের জন্য এখনো কোনো ছুটি যোগ করা হয়নি।',
                    ),
                    subtitle: lang.tr(
                      'Tap "Add Holiday" below to create the official list and publish it.',
                      'নিচের "ছুটি যোগ করুন" বাটনে ট্যাপ করে সরকারি ছুটি যুক্ত ও প্রকাশ করুন।',
                    ),
                  )
                else
                  for (final h in yearItems) ...[
                    AppSurfaceCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: tokens.softTint,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              BnFormatters.number(h.date.day, isBn: bn),
                              style: AppTypography.tabular(
                                TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: tokens.primary,
                                ),
                              ),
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
                                  '${BnFormatters.date(h.date, isBn: bn)} • ${h.category} • ${BnFormatters.number(h.days, isBn: bn)} ${lang.tr('day(s)', 'দিন')}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: tokens.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => _openEditor(existing: h),
                            icon: const Icon(Icons.edit_outlined, size: 20),
                            visualDensity: VisualDensity.compact,
                            tooltip: lang.tr('Edit', 'সম্পাদনা'),
                          ),
                          IconButton(
                            onPressed: () => _deleteEntry(h),
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              size: 20,
                              color: tokens.error,
                            ),
                            visualDensity: VisualDensity.compact,
                            tooltip: lang.tr('Delete', 'মুছুন'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
              ],
            ),
    );
  }
}

class _HolidayEditorSheet extends StatefulWidget {
  const _HolidayEditorSheet({
    required this.initialYear,
    required this.lang,
    this.existing,
  });

  final int initialYear;
  final GovtHolidayEntry? existing;
  final LanguageController lang;

  @override
  State<_HolidayEditorSheet> createState() => _HolidayEditorSheetState();
}

class _HolidayEditorSheetState extends State<_HolidayEditorSheet> {
  late final TextEditingController _titleCtrl;
  late DateTime _date;
  late String _category;
  late int _days;
  String? _titleError;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _date = e?.date ?? DateTime(widget.initialYear, 1, 1);
    _category = e?.category ?? 'General';
    _days = (e?.days ?? 1).clamp(1, 30);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2050, 12, 31),
    );
    if (picked != null && mounted) {
      setState(() => _date = picked);
    }
  }

  void _submit() {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      setState(() {
        _titleError = widget.lang.tr(
          'Please enter a holiday title',
          'অনুগ্রহ করে ছুটির নাম লিখুন',
        );
      });
      return;
    }
    Navigator.of(context).pop(
      GovtHolidayEntry(
        id:
            widget.existing?.id ??
            'gh_${DateTime.now().millisecondsSinceEpoch}',
        date: _date,
        title: title,
        category: _category,
        days: _days,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.lang;
    final bn = lang.isBn;
    final tokens = context.tokens;
    final categories = {'General', 'Executive', 'Optional', _category}.toList();

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: tokens.softTint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.event_note_rounded,
                    color: tokens.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.existing == null
                            ? lang.tr(
                                'Add Govt Holiday',
                                'সরকারি ছুটি যোগ করুন',
                              )
                            : lang.tr(
                                'Edit Govt Holiday',
                                'সরকারি ছুটি সম্পাদনা করুন',
                              ),
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: tokens.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        lang.tr(
                          'Changes sync after tapping Publish.',
                          'সংরক্ষণের পর Publish চাপলে সবার জন্য আপডেট হবে।',
                        ),
                        style: TextStyle(
                          fontSize: 12,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            TextField(
              controller: _titleCtrl,
              textCapitalization: TextCapitalization.words,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
              ),
              onChanged: (_) {
                if (_titleError != null) setState(() => _titleError = null);
              },
              decoration: InputDecoration(
                labelText: lang.tr('Holiday Title', 'ছুটির নাম'),
                hintText: lang.tr('e.g. Eid-ul-Fitr', 'যেমন: ঈদুল ফিতর'),
                errorText: _titleError,
                prefixIcon: Icon(
                  Icons.title_rounded,
                  size: 20,
                  color: tokens.primary,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 14),

            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: _pickDate,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 13,
                ),
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: tokens.border),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.calendar_today_rounded,
                      size: 19,
                      color: tokens.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lang.tr('Holiday Date', 'ছুটির তারিখ'),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: tokens.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            BnFormatters.date(_date, isBn: bn),
                            style: AppTypography.tabular(
                              TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: tokens.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.edit_calendar_rounded,
                      size: 20,
                      color: tokens.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            Text(
              lang.tr('Holiday Type', 'ছুটির ধরন'),
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: tokens.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final cat in categories)
                  ChoiceChip(
                    label: Text(
                      cat,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: _category == cat
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                    selected: _category == cat,
                    onSelected: (_) => setState(() => _category = cat),
                    visualDensity: VisualDensity.compact,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: tokens.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: tokens.border),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.timelapse_rounded,
                    size: 20,
                    color: tokens.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lang.tr('Duration (Days)', 'মেয়াদ (দিন)'),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: tokens.textSecondary,
                          ),
                        ),
                        Text(
                          '${BnFormatters.number(_days, isBn: bn)} ${lang.tr(_days == 1 ? 'day' : 'days', 'দিন')}',
                          style: AppTypography.tabular(
                            TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: tokens.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton.filledTonal(
                    onPressed: _days <= 1
                        ? null
                        : () => setState(() => _days -= 1),
                    icon: const Icon(Icons.remove_rounded, size: 18),
                    visualDensity: VisualDensity.compact,
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    onPressed: _days >= 30
                        ? null
                        : () => setState(() => _days += 1),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(lang.tr('Cancel', 'বাতিল')),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: _submit,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: Text(lang.tr('Save Holiday', 'ছুটি সংরক্ষণ')),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
