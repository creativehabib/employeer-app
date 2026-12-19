import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:employeer_app/data/services/community_service.dart';
import 'package:employeer_app/domain/models/community_profile.dart';
import 'package:employeer_app/domain/models/employee_profile.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/features/community/views/community_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  final me = EmployeeProfile(
    id: 'me',
    fullName: 'Habib Rahman',
    email: 'habib@gov.bd',
    phone: '01711111111',
    designation: 'Assistant Programmer',
    organizationName: 'ICT Division',
    organizationType: OrganizationType.government,
    dateOfBirth: DateTime(1992, 1, 1),
    joiningDate: DateTime(2019, 1, 1),
    basicSalary: 32000,
    division: 'dhaka',
    district: 'dhaka',
    upazila: 'Mirpur',
  );

  test('CommunityProfile ranks colleagues and enforces privacy flag', () {
    final hidden = CommunityProfile.fromEmployeeProfile(me, showPhone: false);
    expect(hidden.phone, '');
    expect(hidden.email, '');

    final sameOffice = CommunityProfile(
      uid: 'u1',
      fullName: 'Amina',
      designation: 'Programmer',
      organizationName: 'ICT Division',
      organizationType: OrganizationType.government,
      division: 'dhaka',
      district: 'dhaka',
      upazila: 'Mirpur',
      showPhone: true,
      phone: '01722222222',
    );
    final sameDistrict = CommunityProfile(
      uid: 'u2',
      fullName: 'Karim',
      designation: 'Officer',
      organizationName: 'Health Dept',
      organizationType: OrganizationType.government,
      division: 'dhaka',
      district: 'dhaka',
      showPhone: false,
    );
    final otherArea = CommunityProfile(
      uid: 'u3',
      fullName: 'Salma',
      designation: 'Manager',
      organizationName: 'Private Co',
      organizationType: OrganizationType.private,
      division: 'sylhet',
      district: 'sylhet',
      showPhone: false,
    );

    expect(sameOffice.matchScore(me), greaterThan(sameDistrict.matchScore(me)));
    expect(sameDistrict.matchScore(me), greaterThan(otherArea.matchScore(me)));
    expect(
      CommunityService.normalizeBdPhoneForWhatsApp('01711-111111'),
      '8801711111111',
    );
  });

  testWidgets('CommunityScreen renders smart badges and contact buttons', (
    tester,
  ) async {
    final lang = LanguageController();
    final mockList = [
      const CommunityProfile(
        uid: 'u1',
        fullName: 'Amina Khatun',
        designation: 'Programmer',
        organizationName: 'ICT Division',
        organizationType: OrganizationType.government,
        division: 'dhaka',
        district: 'dhaka',
        upazila: 'Mirpur',
        showPhone: true,
        phone: '01722222222',
        email: 'amina@gov.bd',
        isVerified: true,
      ),
      const CommunityProfile(
        uid: 'u2',
        fullName: 'Karim Uddin',
        designation: 'Medical Officer',
        organizationName: 'DGHS',
        organizationType: OrganizationType.government,
        division: 'dhaka',
        district: 'dhaka',
        showPhone: false,
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(AppColorPreset.ocean),
        home: CommunityScreen(
          myProfile: me,
          languageController: lang,
          profilesLoader: () async => mockList,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Community & Colleagues'), findsOneWidget);
    expect(find.text('Amina Khatun'), findsOneWidget);
    expect(find.text('Same Office'), findsOneWidget);
    expect(find.text('Call'), findsOneWidget);
    expect(find.text('WhatsApp'), findsOneWidget);
    expect(find.text('Karim Uddin'), findsOneWidget);
    expect(find.text('Same District'), findsOneWidget);
  });
}
