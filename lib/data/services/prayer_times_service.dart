import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

import 'bd_location_service.dart';

class PrayerCity {
  const PrayerCity({
    required this.id,
    required this.nameEn,
    required this.nameBn,
    required this.latitude,
    required this.longitude,
  });

  final String id;
  final String nameEn;
  final String nameBn;
  final double latitude;
  final double longitude;

  String label(bool isBn) => isBn ? nameBn : nameEn;
}

class NextPrayerInfo {
  const NextPrayerInfo({
    required this.key,
    required this.nameEn,
    required this.nameBn,
    required this.time,
    required this.remaining,
    required this.isTomorrow,
  });

  final String key;
  final String nameEn;
  final String nameBn;
  final DateTime time;
  final Duration remaining;
  final bool isTomorrow;
}

class PrayerTimesData {
  const PrayerTimesData({
    required this.dateKey,
    required this.cityId,
    required this.school,
    required this.method,
    required this.readableDate,
    required this.hijriDate,
    required this.imsak,
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.sunset,
    required this.maghrib,
    required this.isha,
    required this.midnight,
    this.isFromCache = false,
  });

  final String dateKey; // DD-MM-YYYY
  final String cityId;
  final int school; // 0 = Shafi/Standard, 1 = Hanafi
  final int method; // 1 = Karachi (widely used in Bangladesh)
  final String readableDate;
  final String hijriDate;
  final String imsak;
  final String fajr;
  final String sunrise;
  final String dhuhr;
  final String asr;
  final String sunset;
  final String maghrib;
  final String isha;
  final String midnight;
  final bool isFromCache;

  PrayerTimesData copyWith({bool? isFromCache}) => PrayerTimesData(
    dateKey: dateKey,
    cityId: cityId,
    school: school,
    method: method,
    readableDate: readableDate,
    hijriDate: hijriDate,
    imsak: imsak,
    fajr: fajr,
    sunrise: sunrise,
    dhuhr: dhuhr,
    asr: asr,
    sunset: sunset,
    maghrib: maghrib,
    isha: isha,
    midnight: midnight,
    isFromCache: isFromCache ?? this.isFromCache,
  );

  Map<String, dynamic> toJson() => {
    'dateKey': dateKey,
    'cityId': cityId,
    'school': school,
    'method': method,
    'readableDate': readableDate,
    'hijriDate': hijriDate,
    'imsak': imsak,
    'fajr': fajr,
    'sunrise': sunrise,
    'dhuhr': dhuhr,
    'asr': asr,
    'sunset': sunset,
    'maghrib': maghrib,
    'isha': isha,
    'midnight': midnight,
  };

  factory PrayerTimesData.fromJson(
    Map<String, dynamic> json, {
    bool isFromCache = false,
  }) {
    return PrayerTimesData(
      dateKey: json['dateKey'] as String? ?? '',
      cityId: json['cityId'] as String? ?? 'dhaka',
      school: (json['school'] as num?)?.toInt() ?? 1,
      method: (json['method'] as num?)?.toInt() ?? 1,
      readableDate: json['readableDate'] as String? ?? '',
      hijriDate: json['hijriDate'] as String? ?? '',
      imsak: json['imsak'] as String? ?? '--:--',
      fajr: json['fajr'] as String? ?? '--:--',
      sunrise: json['sunrise'] as String? ?? '--:--',
      dhuhr: json['dhuhr'] as String? ?? '--:--',
      asr: json['asr'] as String? ?? '--:--',
      sunset: json['sunset'] as String? ?? '--:--',
      maghrib: json['maghrib'] as String? ?? '--:--',
      isha: json['isha'] as String? ?? '--:--',
      midnight: json['midnight'] as String? ?? '--:--',
      isFromCache: isFromCache,
    );
  }

  static String _stripTz(String raw) {
    final trimmed = raw.trim();
    final spaceIdx = trimmed.indexOf(' ');
    return spaceIdx == -1 ? trimmed : trimmed.substring(0, spaceIdx);
  }

  factory PrayerTimesData.fromAladhanResponse(
    Map<String, dynamic> root, {
    required String dateKey,
    required String cityId,
    required int school,
    required int method,
  }) {
    final data = root['data'] as Map<String, dynamic>? ?? const {};
    final timings = data['timings'] as Map<String, dynamic>? ?? const {};
    final dateMap = data['date'] as Map<String, dynamic>? ?? const {};
    final hijri = dateMap['hijri'] as Map<String, dynamic>? ?? const {};
    final hijriDay = hijri['day']?.toString() ?? '';
    final hijriMonthMap = hijri['month'] as Map<String, dynamic>? ?? const {};
    final hijriMonthEn = hijriMonthMap['en']?.toString() ?? '';
    final hijriYear = hijri['year']?.toString() ?? '';
    final hijriLabel = [
      hijriDay,
      hijriMonthEn,
      hijriYear,
    ].where((s) => s.isNotEmpty).join(' ');

    return PrayerTimesData(
      dateKey: dateKey,
      cityId: cityId,
      school: school,
      method: method,
      readableDate: dateMap['readable']?.toString() ?? dateKey,
      hijriDate: hijriLabel,
      imsak: _stripTz(timings['Imsak']?.toString() ?? '--:--'),
      fajr: _stripTz(timings['Fajr']?.toString() ?? '--:--'),
      sunrise: _stripTz(timings['Sunrise']?.toString() ?? '--:--'),
      dhuhr: _stripTz(timings['Dhuhr']?.toString() ?? '--:--'),
      asr: _stripTz(timings['Asr']?.toString() ?? '--:--'),
      sunset: _stripTz(timings['Sunset']?.toString() ?? '--:--'),
      maghrib: _stripTz(timings['Maghrib']?.toString() ?? '--:--'),
      isha: _stripTz(timings['Isha']?.toString() ?? '--:--'),
      midnight: _stripTz(timings['Midnight']?.toString() ?? '--:--'),
    );
  }

  /// Parses an `"HH:mm"` string into a [DateTime] on [day].
  static DateTime? parseTimeOnDay(String hhmm, DateTime day) {
    final parts = hhmm.split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0].trim());
    final m = int.tryParse(parts[1].trim());
    if (h == null || m == null) return null;
    return DateTime(day.year, day.month, day.day, h, m);
  }

  /// Returns the next upcoming obligatory prayer (Fajr, Dhuhr, Asr, Maghrib, Isha).
  NextPrayerInfo? nextPrayer(DateTime now) {
    const entries = <(String, String, String)>[
      ('fajr', 'Fajr', 'ফজর'),
      ('dhuhr', 'Dhuhr', 'যোহর'),
      ('asr', 'Asr', 'আসর'),
      ('maghrib', 'Maghrib', 'মাগরিব'),
      ('isha', 'Isha', 'এশা'),
    ];
    final map = <String, String>{
      'fajr': fajr,
      'dhuhr': dhuhr,
      'asr': asr,
      'maghrib': maghrib,
      'isha': isha,
    };

    for (final (key, en, bn) in entries) {
      final dt = parseTimeOnDay(map[key]!, now);
      if (dt != null && dt.isAfter(now)) {
        return NextPrayerInfo(
          key: key,
          nameEn: en,
          nameBn: bn,
          time: dt,
          remaining: dt.difference(now),
          isTomorrow: false,
        );
      }
    }

    final tomorrowFajr = parseTimeOnDay(fajr, now.add(const Duration(days: 1)));
    if (tomorrowFajr == null) return null;
    return NextPrayerInfo(
      key: 'fajr',
      nameEn: 'Fajr',
      nameBn: 'ফজর',
      time: tomorrowFajr,
      remaining: tomorrowFajr.difference(now),
      isTomorrow: true,
    );
  }
}

class PrayerTimesService {
  PrayerTimesService._();

  static const String _prefCityKey = 'prayer_times_city_id';
  static const String _prefSchoolKey = 'prayer_times_school';
  static const String _cachePrefix = 'prayer_times_cache_';

  /// Default method 1 = University of Islamic Sciences, Karachi (standard in BD).
  static const int defaultMethod = 1;

  /// All 64 Bangladesh districts with coordinates (backed by BdLocationService).
  static final List<PrayerCity> bdCities = BdLocationService.districts
      .map(
        (d) => PrayerCity(
          id: d.id,
          nameEn: d.nameEn,
          nameBn: d.nameBn,
          latitude: d.latitude,
          longitude: d.longitude,
        ),
      )
      .toList(growable: false);

  static PrayerCity cityById(String id) =>
      bdCities.firstWhere((c) => c.id == id, orElse: () => bdCities.first);

  static String formatDateKey(DateTime date) {
    final dd = date.day.toString().padLeft(2, '0');
    final mm = date.month.toString().padLeft(2, '0');
    return '$dd-$mm-${date.year}';
  }

  static Uri buildEndpointUri({
    required PrayerCity city,
    required DateTime date,
    int school = 1,
    int method = defaultMethod,
  }) {
    final dateKey = formatDateKey(date);
    return Uri.https('api.aladhan.com', '/v1/timings/$dateKey', {
      'latitude': city.latitude.toString(),
      'longitude': city.longitude.toString(),
      'method': method.toString(),
      'school': school.toString(),
    });
  }

  static Future<String> loadPreferredCityId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_prefCityKey) ?? 'dhaka';
    } catch (_) {
      return 'dhaka';
    }
  }

  static Future<void> savePreferredCityId(String cityId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefCityKey, cityId);
    } catch (_) {}
  }

  static Future<int> loadPreferredSchool() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt(_prefSchoolKey) ?? 1; // Hanafi default for BD
    } catch (_) {
      return 1;
    }
  }

  static Future<void> savePreferredSchool(int school) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_prefSchoolKey, school);
    } catch (_) {}
  }

  static String _cacheKey(String cityId, String dateKey, int school) =>
      '$_cachePrefix${cityId}_${dateKey}_$school';

  static Future<PrayerTimesData?> loadCached({
    required PrayerCity city,
    required DateTime date,
    required int school,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(
        _cacheKey(city.id, formatDateKey(date), school),
      );
      if (raw == null || raw.isEmpty) return null;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return PrayerTimesData.fromJson(map, isFromCache: true);
    } catch (_) {
      return null;
    }
  }

  static Future<void> _saveCache(PrayerTimesData data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _cacheKey(data.cityId, data.dateKey, data.school),
        jsonEncode(data.toJson()),
      );
    } catch (_) {}
  }

  /// Fetches daily prayer timings from the Aladhan API and caches the result.
  /// If [forceRefresh] is false and today's entry is cached, returns the fresh
  /// remote value first and falls back to cache on network failure.
  static Future<PrayerTimesData> fetchTimings({
    required PrayerCity city,
    required DateTime date,
    int school = 1,
    int method = defaultMethod,
    bool forceRefresh = false,
  }) async {
    final dateKey = formatDateKey(date);
    final cached = await loadCached(city: city, date: date, school: school);
    if (!forceRefresh && cached != null) {
      // Return cached immediately? Callers usually want fresh or fallback;
      // returning cached here keeps date switching instant and saves data.
      return cached;
    }

    final uri = buildEndpointUri(
      city: city,
      date: date,
      school: school,
      method: method,
    );

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10);
    try {
      final request = await client
          .getUrl(uri)
          .timeout(const Duration(seconds: 10));
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close().timeout(
        const Duration(seconds: 10),
      );
      if (response.statusCode != 200) {
        if (cached != null) return cached;
        throw HttpException(
          'Server returned status ${response.statusCode}',
          uri: uri,
        );
      }
      final body = await response.transform(utf8.decoder).join();
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      final parsed = PrayerTimesData.fromAladhanResponse(
        decoded,
        dateKey: dateKey,
        cityId: city.id,
        school: school,
        method: method,
      );
      await _saveCache(parsed);
      return parsed;
    } catch (_) {
      if (cached != null) return cached;
      rethrow;
    } finally {
      client.close(force: true);
    }
  }
}
