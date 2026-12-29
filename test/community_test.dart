import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:employeer_app/data/services/chat_service.dart';
import 'package:employeer_app/data/services/community_service.dart';
import 'package:employeer_app/domain/models/call_session.dart';
import 'package:employeer_app/domain/models/chat_message.dart';
import 'package:employeer_app/domain/models/community_profile.dart';
import 'package:employeer_app/domain/models/employee_profile.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/time_format_helper.dart';
import 'package:employeer_app/ui/features/community/views/chat_screen.dart';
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
    expect(find.text('Chats'), findsOneWidget);
    expect(find.text('Colleagues'), findsOneWidget);
    expect(find.text('Calls'), findsOneWidget);
    expect(find.text('Amina Khatun'), findsOneWidget);
    expect(find.text('Same Office'), findsOneWidget);
    expect(find.text('Karim Uddin'), findsOneWidget);
    expect(find.text('Same District'), findsOneWidget);

    await tester.tap(find.text('Colleagues'));
    await tester.pumpAndSettle();
    expect(find.text('Call'), findsOneWidget);
    expect(find.text('WhatsApp'), findsOneWidget);
  });

  testWidgets('filters colleagues by Office and Department chips', (
    tester,
  ) async {
    final lang = LanguageController();

    final mockList = [
      const CommunityProfile(
        uid: 'u1',
        fullName: 'Amina Khatun',
        designation: 'Senior Officer',
        department: 'IT / Software',
        organizationName: 'ICT Division',
        organizationType: OrganizationType.government,
        division: 'dhaka',
        district: 'dhaka',
        showPhone: true,
        phone: '01700000001',
      ),
      const CommunityProfile(
        uid: 'u2',
        fullName: 'Karim Uddin',
        designation: 'Medical Officer',
        department: 'Health & Medical',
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

    expect(find.text('All Offices'), findsOneWidget);
    expect(find.text('All Depts'), findsOneWidget);

    await tester.tap(find.text('All Offices'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('DGHS').last);
    await tester.pumpAndSettle();

    expect(find.text('Karim Uddin'), findsOneWidget);
    expect(find.text('Amina Khatun'), findsNothing);
    expect(find.text('Clear'), findsOneWidget);

    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(find.text('Amina Khatun'), findsOneWidget);
    expect(find.text('Karim Uddin'), findsOneWidget);

    await tester.tap(find.text('All Depts'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Health & Medical').last);
    await tester.pumpAndSettle();

    expect(find.text('Karim Uddin'), findsOneWidget);
    expect(find.text('Amina Khatun'), findsNothing);
  });

  test('CallSession parses signaling payload and resolves peer metadata', () {
    final session = CallSession.fromMap('call_1', {
      'callerId': 'u1',
      'calleeId': 'u2',
      'callerName': 'Amina Khatun',
      'calleeName': 'Karim Uddin',
      'isVideo': true,
      'status': 'ringing',
      'offer': {'sdp': 'v=0...', 'type': 'offer'},
    });

    expect(session.status, CallStatus.ringing);
    expect(session.isVideo, isTrue);
    expect(session.isTerminal, isFalse);
    expect(session.peerNameFor('u1'), 'Karim Uddin');
    expect(session.peerNameFor('u2'), 'Amina Khatun');
    expect(CallStatus.fromString('rejected').name, 'rejected');
  });

  testWidgets('CommunityScreen renders Voice Call and Video Call buttons', (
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

    expect(find.byTooltip('Voice Call'), findsOneWidget);
    expect(find.byTooltip('Video Call'), findsOneWidget);

    // Tapping row in Colleagues tab opens Contact info
    await tester.tap(find.text('Colleagues'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Amina Khatun'));
    await tester.pumpAndSettle();
    expect(find.text('Contact info'), findsOneWidget);
    expect(find.text('Audio'), findsOneWidget);
    expect(find.text('Video'), findsOneWidget);
    expect(find.text('Message'), findsOneWidget);
  });

  test(
    'ChatService caches messages locally and generates stable chatId',
    () async {
      expect(ChatThread.chatIdFor('u2', 'u1'), 'u1_u2');
      expect(ChatThread.chatIdFor('u1', 'u2'), 'u1_u2');

      await ChatService.saveCachedMessages('u1_u2', [
        ChatMessage(
          id: 'm1',
          senderId: 'u1',
          senderName: 'Amina',
          text: 'Assalamu Alaikum',
          createdAt: DateTime(2026, 12, 20, 10, 30),
        ),
      ]);
      final loaded = await ChatService.loadCachedMessages('u1_u2');
      expect(loaded.length, 1);
      expect(loaded.first.text, 'Assalamu Alaikum');
    },
  );

  testWidgets('ChatScreen displays messages and sends new message', (
    tester,
  ) async {
    final lang = LanguageController();
    String? sentText;
    const peer = CommunityProfile(
      uid: 'u1',
      fullName: 'Amina Khatun',
      designation: 'Programmer',
      organizationName: 'ICT Division',
      organizationType: OrganizationType.government,
      division: 'dhaka',
      district: 'dhaka',
      showPhone: false,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(AppColorPreset.ocean),
        home: ChatScreen(
          myProfile: me,
          peer: peer,
          languageController: lang,
          messagesStream: Stream.value([
            ChatMessage(
              id: 'm1',
              senderId: 'u1',
              senderName: 'Amina Khatun',
              text: 'Hello Habib!',
              createdAt: DateTime(2026, 12, 20, 10, 15),
            ),
          ]),
          onSendMessage: (txt) async => sentText = txt,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hello Habib!'), findsOneWidget);
    // Empty input shows Mic button (WhatsApp-style)
    expect(find.byIcon(Icons.mic_rounded), findsOneWidget);
    expect(find.byTooltip('Emoji'), findsOneWidget);
    expect(find.byTooltip('Attach'), findsOneWidget);
    expect(find.byTooltip('More options'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Walikum Assalam');
    await tester.pump();
    // Typing switches Mic to Send
    expect(find.byIcon(Icons.send_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();
    expect(sentText, 'Walikum Assalam');

    // Long press enters WhatsApp-style multi-select mode with reaction bar
    await tester.longPress(find.text('Hello Habib!'));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
    expect(find.byTooltip('Reply'), findsOneWidget);
    expect(find.byTooltip('Star'), findsOneWidget);
    expect(find.byTooltip('Delete'), findsOneWidget);
    expect(find.byTooltip('Forward'), findsOneWidget);
    expect(find.text('❤️'), findsOneWidget);

    await tester.tap(find.byTooltip('Reply'));
    await tester.pumpAndSettle();
    expect(find.text('Amina Khatun'), findsWidgets);
  });

  test('TimeFormatHelper formats Today, Yesterday, date, and 12h/24h', () {
    final now = DateTime(2026, 12, 20, 20, 37);
    expect(
      TimeFormatHelper.formatCallTimestamp(
        DateTime(2026, 12, 20, 20, 15),
        bn: false,
        now: now,
      ),
      'Today, 8:15 PM',
    );
    expect(
      TimeFormatHelper.formatCallTimestamp(
        DateTime(2026, 12, 19, 14, 5),
        bn: false,
        now: now,
      ),
      'Yesterday, 2:05 PM',
    );
    expect(
      TimeFormatHelper.formatCallTimestamp(
        DateTime(2026, 12, 15, 9, 30),
        bn: false,
        now: now,
      ),
      '15 Dec 2026, 9:30 AM',
    );
    expect(
      TimeFormatHelper.formatTime(
        DateTime(2026, 12, 20, 20, 15),
        use24Hour: true,
      ),
      '20:15',
    );
  });
}
