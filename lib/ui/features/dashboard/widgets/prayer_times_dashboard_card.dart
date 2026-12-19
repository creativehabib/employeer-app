import 'dart:async';

import 'package:flutter/material.dart';

import 'package:employeer_app/data/services/prayer_times_service.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/bn_formatters.dart';
import 'package:employeer_app/ui/features/tools/widgets/prayer_times_sheet.dart';

/// Compact, live-updating Prayer Times card for the Employee Dashboard.
/// Tapping opens the full [showPrayerTimesSheet] with city selector,
/// Hanafi/Standard toggle, date navigation, and Sahri/Iftar times.
class PrayerTimesDashboardCard extends StatefulWidget {
  const PrayerTimesDashboardCard({super.key, required this.lang});

  final LanguageController lang;

  @override
  State<PrayerTimesDashboardCard> createState() =>
      _PrayerTimesDashboardCardState();
}

class _PrayerTimesDashboardCardState extends State<PrayerTimesDashboardCard> {
  PrayerCity _city = PrayerTimesService.bdCities.first;
  PrayerTimesData? _data;
  Timer? _ticker;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _load();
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

  Future<void> _load() async {
    final cityId = await PrayerTimesService.loadPreferredCityId();
    final school = await PrayerTimesService.loadPreferredSchool();
    final city = PrayerTimesService.cityById(cityId);
    if (!mounted) return;
    setState(() => _city = city);
    final today = DateTime.now();
    final cached = await PrayerTimesService.loadCached(
      city: city,
      date: today,
      school: school,
    );
    if (cached != null && mounted) {
      setState(() => _data = cached);
    }
    try {
      final fresh = await PrayerTimesService.fetchTimings(
        city: city,
        date: today,
        school: school,
        forceRefresh: false,
      );
      if (mounted) {
        setState(() => _data = fresh);
      }
    } catch (_) {
      // Safe no-op when offline or in test environment.
    }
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
    final hDisp = BnFormatters.number(h12, isBn: bn);
    final mDisp = BnFormatters.digits(minStr, isBn: bn);
    final suffix = bn ? (isPm ? 'অপ.' : 'পূ.') : (isPm ? 'PM' : 'AM');
    return '$hDisp:$mDisp $suffix';
  }

  String _formatCountdown(Duration d, bool bn) {
    final safe = d.isNegative ? Duration.zero : d;
    final h = safe.inHours.toString().padLeft(2, '0');
    final m = (safe.inMinutes % 60).toString().padLeft(2, '0');
    final s = (safe.inSeconds % 60).toString().padLeft(2, '0');
    return BnFormatters.digits('$h:$m:$s', isBn: bn);
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.lang;
    final bn = lang.isBn;
    final tokens = context.tokens;
    final data = _data;
    final next = data?.nextPrayer(_now);

    return Material(
      color: tokens.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: () async {
          await showPrayerTimesSheet(context: context, lang: lang);
          if (mounted) _load();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: tokens.border),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: tokens.softTint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.mosque_rounded,
                  color: tokens.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            lang.tr('Prayer Times', 'নামাজের সময়সূচী'),
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: tokens.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '• ${_city.label(bn)}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: tokens.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    if (next != null)
                      Text(
                        '${bn ? next.nameBn : next.nameEn}: '
                        '${_format12h('${next.time.hour.toString().padLeft(2, '0')}:${next.time.minute.toString().padLeft(2, '0')}', bn)}'
                        '${next.isTomorrow ? ' (${lang.tr('Tomorrow', 'আগামীকাল')})' : ''}',
                        style: AppTypography.tabular(
                          TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: tokens.textSecondary,
                          ),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      )
                    else
                      Text(
                        lang.tr(
                          'Tap for live schedule, Sahri & Iftar',
                          'ওয়াক্ত, সেহরি ও ইফতারের সময় দেখতে ট্যাপ করুন',
                        ),
                        style: TextStyle(
                          fontSize: 12,
                          color: tokens.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (next != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.softTint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _formatCountdown(next.remaining, bn),
                    style: AppTypography.tabular(
                      TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: tokens.primary,
                      ),
                    ),
                  ),
                )
              else
                Icon(Icons.chevron_right_rounded, color: tokens.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
