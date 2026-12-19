import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:employeer_app/data/services/bd_location_service.dart';
import 'package:employeer_app/data/services/prayer_times_service.dart';
import 'package:employeer_app/domain/models/employee_profile.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/features/tools/widgets/prayer_times_sheet.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('PrayerTimesData parses Aladhan response and finds next prayer', () {
    final sample = {
      'data': {
        'timings': {
          'Imsak': '04:55 (+06)',
          'Fajr': '05:05 (+06)',
          'Sunrise': '06:28 (+06)',
          'Dhuhr': '11:57 (+06)',
          'Asr': '15:39 (+06)',
          'Sunset': '17:26 (+06)',
          'Maghrib': '17:26 (+06)',
          'Isha': '18:45 (+06)',
          'Midnight': '23:57 (+06)',
        },
        'date': {
          'readable': '19 Dec 2026',
          'hijri': {
            'day': '9',
            'year': '1448',
            'month': {'en': 'Rajab'},
          },
        },
      },
    };

    final parsed = PrayerTimesData.fromAladhanResponse(
      sample,
      dateKey: '19-12-2026',
      cityId: 'dhaka',
      school: 1,
      method: 1,
    );

    expect(parsed.fajr, '05:05');
    expect(parsed.maghrib, '17:26');
    expect(parsed.hijriDate, '9 Rajab 1448');

    final nextBeforeAsr = parsed.nextPrayer(DateTime(2026, 12, 19, 14, 0));
    expect(nextBeforeAsr?.key, 'asr');
    expect(nextBeforeAsr?.isTomorrow, isFalse);

    final nextAfterIsha = parsed.nextPrayer(DateTime(2026, 12, 19, 20, 0));
    expect(nextAfterIsha?.key, 'fajr');
    expect(nextAfterIsha?.isTomorrow, isTrue);
  });

  test('PrayerTimesService builds valid Aladhan HTTPS endpoint URI', () {
    final city = PrayerTimesService.cityById('chattogram');
    final uri = PrayerTimesService.buildEndpointUri(
      city: city,
      date: DateTime(2026, 12, 19),
      school: 1,
    );

    expect(uri.scheme, 'https');
    expect(uri.host, 'api.aladhan.com');
    expect(uri.path, '/v1/timings/19-12-2026');
    expect(uri.queryParameters['method'], '1');
    expect(uri.queryParameters['school'], '1');
  });

  testWidgets('PrayerTimesSheet renders schedule and Hanafi toggle cleanly', (
    tester,
  ) async {
    final lang = LanguageController();
    final mockData = PrayerTimesData(
      dateKey: '19-12-2026',
      cityId: 'dhaka',
      school: 1,
      method: 1,
      readableDate: '19 Dec 2026',
      hijriDate: '9 Rajab 1448',
      imsak: '04:55',
      fajr: '05:05',
      sunrise: '06:28',
      dhuhr: '11:57',
      asr: '15:39',
      sunset: '17:26',
      maghrib: '17:26',
      isha: '18:45',
      midnight: '23:57',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(AppColorPreset.ocean),
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () => showPrayerTimesSheet(
                  context: context,
                  lang: lang,
                  fetcher:
                      ({
                        required city,
                        required date,
                        required school,
                        required forceRefresh,
                      }) async => mockData,
                ),
                child: const Text('Open Prayer Times'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Prayer Times'));
    await tester.pumpAndSettle();

    expect(find.text('Prayer Times'), findsOneWidget);
    expect(find.text('Fajr'), findsOneWidget);
    expect(find.text('Dhuhr'), findsOneWidget);
    expect(find.text('Asr'), findsOneWidget);
    final scrollable = find.byType(Scrollable).last;
    await tester.scrollUntilVisible(
      find.text('Iftar (Maghrib)'),
      180,
      scrollable: scrollable,
    );
    await tester.pumpAndSettle();
    expect(find.text('Maghrib'), findsOneWidget);
    expect(find.text('Isha'), findsOneWidget);
    expect(find.text('Sahri Ends (Imsak)'), findsOneWidget);
    expect(find.text('Iftar (Maghrib)'), findsOneWidget);
  });

  test('BdLocationService covers 8 divisions, 64 districts and parses API', () {
    expect(BdLocationService.divisions.length, 8);
    expect(BdLocationService.districts.length, 64);
    expect(PrayerTimesService.bdCities.length, 64);

    final sylhetDistricts = BdLocationService.districtsForDivision('sylhet');
    expect(sylhetDistricts.length, 4);

    final upazilas = BdLocationService.parseUpazilasResponse({
      'data': [
        {
          'district': 'Dhaka',
          'upazillas': ['Dhamrai', 'Dohar', 'Keraniganj', 'Nawabganj', 'Savar'],
        },
      ],
    });
    expect(upazilas, ['Dhamrai', 'Dohar', 'Keraniganj', 'Nawabganj', 'Savar']);

    final profile = EmployeeProfile(
      id: 'u1',
      fullName: 'Habib',
      email: 'h@example.com',
      designation: 'Officer',
      organizationName: 'Gov',
      organizationType: OrganizationType.government,
      dateOfBirth: DateTime(1992, 1, 1),
      joiningDate: DateTime(2018, 1, 1),
      basicSalary: 30000,
      division: 'sylhet',
      district: 'sylhet',
      upazila: 'Sylhet Sadar',
    );
    final restored = EmployeeProfile.fromJson(profile.toJson());
    expect(restored.division, 'sylhet');
    expect(restored.district, 'sylhet');
    expect(restored.upazila, 'Sylhet Sadar');
  });
}
