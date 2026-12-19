import 'dart:async';

import 'package:flutter/material.dart';

import 'package:employeer_app/data/services/prayer_times_service.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/bn_formatters.dart';
import 'package:employeer_app/ui/core/widgets/shared_ui.dart';

typedef PrayerTimesFetcher =
    Future<PrayerTimesData> Function({
      required PrayerCity city,
      required DateTime date,
      required int school,
      required bool forceRefresh,
    });

Future<void> showPrayerTimesSheet({
  required BuildContext context,
  required LanguageController lang,
  PrayerTimesFetcher? fetcher,
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => _PrayerTimesScreen(lang: lang, fetcher: fetcher),
    ),
  );
}

class _PrayerTimesScreen extends StatefulWidget {
  const _PrayerTimesScreen({required this.lang, this.fetcher});

  final LanguageController lang;
  final PrayerTimesFetcher? fetcher;

  @override
  State<_PrayerTimesScreen> createState() => _PrayerTimesScreenState();
}

class _PrayerTimesScreenState extends State<_PrayerTimesScreen> {
  PrayerCity _city = PrayerTimesService.bdCities.first;
  int _school = 1; // 1 = Hanafi (default for Bangladesh)
  DateTime _selectedDate = DateTime.now();
  PrayerTimesData? _data;
  bool _loading = true;
  String? _errorMessage;
  Timer? _ticker;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _initPrefsAndLoad();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _initPrefsAndLoad() async {
    final savedCityId = await PrayerTimesService.loadPreferredCityId();
    final savedSchool = await PrayerTimesService.loadPreferredSchool();
    if (!mounted) return;
    setState(() {
      _city = PrayerTimesService.cityById(savedCityId);
      _school = savedSchool;
    });
    await _load(forceRefresh: false);
  }

  Future<void> _load({bool forceRefresh = false}) async {
    if (mounted) {
      setState(() {
        _loading = true;
        _errorMessage = null;
      });
    }
    try {
      final result = widget.fetcher != null
          ? await widget.fetcher!(
              city: _city,
              date: _selectedDate,
              school: _school,
              forceRefresh: forceRefresh,
            )
          : await PrayerTimesService.fetchTimings(
              city: _city,
              date: _selectedDate,
              school: _school,
              forceRefresh: forceRefresh,
            );
      if (!mounted) return;
      setState(() {
        _data = result;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _errorMessage = widget.lang.tr(
          'Unable to load prayer times. Check your internet connection and try again.',
          'নামাজের সময়সূচী লোড করা যায়নি। ইন্টারনেট সংযোগ পরীক্ষা করে আবার চেষ্টা করুন।',
        );
      });
    }
  }

  bool get _isToday {
    final n = _now;
    return _selectedDate.year == n.year &&
        _selectedDate.month == n.month &&
        _selectedDate.day == n.day;
  }

  String _format12h(String hhmm, bool bn) {
    final parts = hhmm.split(':');
    if (parts.length < 2) return hhmm;
    final h24 = int.tryParse(parts[0].trim());
    final m = int.tryParse(parts[1].trim());
    if (h24 == null || m == null) return hhmm;
    final isPm = h24 >= 12;
    final h12 = h24 % 12 == 0 ? 12 : h24 % 12;
    final minStr = m.toString().padLeft(2, '0');
    final timeStr = BnFormatters.number(h12, isBn: bn).padLeft(bn ? 1 : 1, '0');
    final minDisp = bn ? BnFormatters.digits(minStr) : minStr;
    final suffix = bn ? (isPm ? 'অপ.' : 'পূ.') : (isPm ? 'PM' : 'AM');
    return '$timeStr:$minDisp $suffix';
  }

  String _formatCountdown(Duration d, bool bn) {
    final safe = d.isNegative ? Duration.zero : d;
    final h = safe.inHours.toString().padLeft(2, '0');
    final m = (safe.inMinutes % 60).toString().padLeft(2, '0');
    final s = (safe.inSeconds % 60).toString().padLeft(2, '0');
    final raw = '$h:$m:$s';
    return bn ? BnFormatters.digits(raw) : raw;
  }

  Future<void> _pickCity() async {
    final lang = widget.lang;
    final bn = lang.isBn;
    final selected = await showModalBottomSheet<PrayerCity>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) =>
          _CityPickerSheet(selectedCityId: _city.id, lang: lang, bn: bn),
    );
    if (selected != null && selected.id != _city.id) {
      setState(() => _city = selected);
      await PrayerTimesService.savePreferredCityId(selected.id);
      await _load(forceRefresh: false);
    }
  }

  void _shiftDay(int delta) {
    setState(() {
      _selectedDate = _selectedDate.add(Duration(days: delta));
    });
    _load(forceRefresh: false);
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.lang;
    final bn = lang.isBn;
    final tokens = context.tokens;
    final data = _data;
    final nextInfo = (_isToday && data != null) ? data.nextPrayer(_now) : null;

    return Scaffold(
      backgroundColor: tokens.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              lang.tr('Prayer Times', 'নামাজের সময়সূচী'),
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
            ),
            if (data != null && data.hijriDate.isNotEmpty)
              Text(
                '${data.hijriDate} • ${_city.label(bn)}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: tokens.primary,
                ),
              ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _loading ? null : () => _load(forceRefresh: true),
            icon: const Icon(Icons.refresh_rounded),
            tooltip: lang.tr('Refresh', 'রিফ্রেশ'),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            // City + Date Row
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickCity,
                    icon: const Icon(Icons.location_on_outlined, size: 18),
                    label: Text(
                      _city.label(bn),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: OutlinedButton.styleFrom(
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      side: BorderSide(color: tokens.border),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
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
                        onPressed: () => _shiftDay(-1),
                        icon: const Icon(Icons.chevron_left_rounded, size: 20),
                        visualDensity: VisualDensity.compact,
                      ),
                      InkWell(
                        onTap: () {
                          if (!_isToday) {
                            setState(() => _selectedDate = DateTime.now());
                            _load(forceRefresh: false);
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Text(
                            _isToday
                                ? lang.tr('Today', 'আজ')
                                : BnFormatters.date(_selectedDate, isBn: bn),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: tokens.textPrimary,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => _shiftDay(1),
                        icon: const Icon(Icons.chevron_right_rounded, size: 20),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Madhab toggle (Hanafi default in BD)
            SegmentedButton<int>(
              segments: [
                ButtonSegment<int>(
                  value: 1,
                  label: Text(lang.tr('Hanafi (BD)', 'হানাফী')),
                ),
                ButtonSegment<int>(
                  value: 0,
                  label: Text(lang.tr('Standard / Shafi', 'শাফেয়ী / সাধারণ')),
                ),
              ],
              selected: {_school},
              onSelectionChanged: (sel) async {
                final next = sel.first;
                if (next == _school) return;
                setState(() => _school = next);
                await PrayerTimesService.savePreferredSchool(next);
                await _load(forceRefresh: false);
              },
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

            if (_loading && data == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_errorMessage != null && data == null)
              AppSurfaceCard(
                child: Column(
                  children: [
                    Icon(Icons.wifi_off_rounded, size: 36, color: tokens.error),
                    const SizedBox(height: 10),
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: tokens.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => _load(forceRefresh: true),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: Text(lang.tr('Retry', 'আবার চেষ্টা করুন')),
                    ),
                  ],
                ),
              )
            else if (data != null) ...[
              if (data.isFromCache)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Icon(
                        Icons.offline_pin_outlined,
                        size: 16,
                        color: tokens.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          lang.tr(
                            'Showing saved timings for instant viewing. Tap refresh for live sync.',
                            'সংরক্ষিত সময়সূচী দেখানো হচ্ছে। হালনাগাদ করতে রিফ্রেশ বাটনে ট্যাপ করুন।',
                          ),
                          style: TextStyle(
                            fontSize: 11.5,
                            color: tokens.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Next Prayer Hero Card
              if (nextInfo != null) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: tokens.primary,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.mosque_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              nextInfo.isTomorrow
                                  ? lang.tr(
                                      'Next Prayer (Tomorrow)',
                                      'পরবর্তী নামাজ (আগামীকাল)',
                                    )
                                  : lang.tr('Next Prayer', 'পরবর্তী নামাজ'),
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white.withValues(alpha: 0.85),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${bn ? nextInfo.nameBn : nextInfo.nameEn} • ${_format12h('${nextInfo.time.hour.toString().padLeft(2, '0')}:${nextInfo.time.minute.toString().padLeft(2, '0')}', bn)}',
                              style: AppTypography.tabular(
                                const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          _formatCountdown(nextInfo.remaining, bn),
                          style: AppTypography.tabular(
                            const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // Daily Prayer Schedule Rows
              _PrayerTimeRow(
                icon: Icons.wb_twilight_rounded,
                label: lang.tr('Fajr', 'ফজর'),
                time: _format12h(data.fajr, bn),
                isNext: nextInfo?.key == 'fajr' && !nextInfo!.isTomorrow,
                nextLabel: lang.tr('Next', 'পরবর্তী'),
              ),
              const SizedBox(height: 8),
              _PrayerTimeRow(
                icon: Icons.wb_sunny_outlined,
                label: lang.tr('Sunrise', 'সূর্যোদয়'),
                time: _format12h(data.sunrise, bn),
                isSubtle: true,
                nextLabel: lang.tr('Next', 'পরবর্তী'),
              ),
              const SizedBox(height: 8),
              _PrayerTimeRow(
                icon: Icons.light_mode_rounded,
                label: lang.tr('Dhuhr', 'যোহর'),
                time: _format12h(data.dhuhr, bn),
                isNext: nextInfo?.key == 'dhuhr',
                nextLabel: lang.tr('Next', 'পরবর্তী'),
              ),
              const SizedBox(height: 8),
              _PrayerTimeRow(
                icon: Icons.wb_cloudy_outlined,
                label: lang.tr('Asr', 'আসর'),
                time: _format12h(data.asr, bn),
                isNext: nextInfo?.key == 'asr',
                nextLabel: lang.tr('Next', 'পরবর্তী'),
              ),
              const SizedBox(height: 8),
              _PrayerTimeRow(
                icon: Icons.nights_stay_outlined,
                label: lang.tr('Maghrib', 'মাগরিব'),
                time: _format12h(data.maghrib, bn),
                isNext: nextInfo?.key == 'maghrib',
                nextLabel: lang.tr('Next', 'পরবর্তী'),
              ),
              const SizedBox(height: 8),
              _PrayerTimeRow(
                icon: Icons.bedtime_rounded,
                label: lang.tr('Isha', 'এশা'),
                time: _format12h(data.isha, bn),
                isNext: nextInfo?.key == 'isha',
                nextLabel: lang.tr('Next', 'পরবর্তী'),
              ),
              const SizedBox(height: 14),

              // Sahri & Iftar strip
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: tokens.softTint,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(
                          color: tokens.primary.withValues(alpha: 0.22),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lang.tr('Sahri Ends (Imsak)', 'সেহরির শেষ সময়'),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: tokens.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _format12h(data.imsak, bn),
                            style: AppTypography.tabular(
                              TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: tokens.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: tokens.warningSoft,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(
                          color: tokens.warning.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lang.tr('Iftar (Maghrib)', 'ইফতারের সময়'),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: tokens.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _format12h(data.maghrib, bn),
                            style: AppTypography.tabular(
                              TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: tokens.warning,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                lang.tr(
                  'Source: Aladhan API (Karachi Method • ${_school == 1 ? 'Hanafi' : 'Standard'})',
                  'উৎস: Aladhan API (করাচি পদ্ধতি • ${_school == 1 ? 'হানাফী' : 'শাফেয়ী/সাধারণ'})',
                ),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: tokens.textSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PrayerTimeRow extends StatelessWidget {
  const _PrayerTimeRow({
    required this.icon,
    required this.label,
    required this.time,
    required this.nextLabel,
    this.isNext = false,
    this.isSubtle = false,
  });

  final IconData icon;
  final String label;
  final String time;
  final String nextLabel;
  final bool isNext;
  final bool isSubtle;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isNext
            ? tokens.softTint
            : (isSubtle ? tokens.surfaceMuted : tokens.surface),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: isNext
              ? tokens.primary.withValues(alpha: 0.45)
              : tokens.border,
          width: isNext ? 1.4 : 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: isNext
                ? tokens.primary
                : (isSubtle ? tokens.textSecondary : tokens.textPrimary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: isNext ? FontWeight.w800 : FontWeight.w600,
                color: isSubtle ? tokens.textSecondary : tokens.textPrimary,
              ),
            ),
          ),
          if (isNext) ...[
            StatusBadge(
              label: nextLabel,
              tone: AppStatusTone.primary,
              compact: true,
            ),
            const SizedBox(width: 8),
          ],
          Text(
            time,
            style: AppTypography.tabular(
              TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: isNext
                    ? tokens.primary
                    : (isSubtle ? tokens.textSecondary : tokens.textPrimary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CityPickerSheet extends StatefulWidget {
  const _CityPickerSheet({
    required this.selectedCityId,
    required this.lang,
    required this.bn,
  });

  final String selectedCityId;
  final LanguageController lang;
  final bool bn;

  @override
  State<_CityPickerSheet> createState() => _CityPickerSheetState();
}

class _CityPickerSheetState extends State<_CityPickerSheet> {
  final TextEditingController _queryCtrl = TextEditingController();

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _queryCtrl.text.trim().toLowerCase();
    final filtered = q.isEmpty
        ? PrayerTimesService.bdCities
        : PrayerTimesService.bdCities
              .where(
                (c) =>
                    c.nameEn.toLowerCase().contains(q) || c.nameBn.contains(q),
              )
              .toList();
    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.9,
      expand: false,
      builder: (ctx, scrollCtrl) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.lang.tr(
                    'Select District (64 Districts)',
                    'জেলা নির্বাচন করুন (৬৪ জেলা)',
                  ),
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _queryCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    hintText: widget.lang.tr(
                      'Search district...',
                      'জেলা খুঁজুন...',
                    ),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              controller: scrollCtrl,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const SizedBox(height: 4),
              itemBuilder: (ctx, idx) {
                final c = filtered[idx];
                final active = c.id == widget.selectedCityId;
                return ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  selected: active,
                  selectedTileColor: ctx.tokens.softTint,
                  leading: Icon(
                    Icons.location_on_outlined,
                    color: active
                        ? ctx.tokens.primary
                        : ctx.tokens.textSecondary,
                  ),
                  title: Text(
                    c.label(widget.bn),
                    style: TextStyle(
                      fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(widget.bn ? c.nameEn : c.nameBn),
                  trailing: active
                      ? Icon(
                          Icons.check_circle_rounded,
                          color: ctx.tokens.primary,
                        )
                      : null,
                  onTap: () => Navigator.of(ctx).pop(c),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
