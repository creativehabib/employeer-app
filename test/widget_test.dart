import 'package:employeer_app/data/repositories/employee_repository.dart';
import 'package:employeer_app/data/services/local_storage_service.dart';
import 'package:employeer_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'Default English, Bangla switch, Settings toast, Employee and Admin flows render cleanly',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final localStorage = await LocalStorageService.create();
      final repo = EmployeeRepository(
        localStorage: localStorage,
        firebaseReady: false,
      );

      await tester.pumpWidget(EmployeerApp(repository: repo));
      await tester.pumpAndSettle();

      // Default language is English
      expect(find.text('Service Companion'), findsOneWidget);
      expect(find.text('Demo Employee'), findsOneWidget);
      expect(find.text('Demo Admin'), findsOneWidget);

      // Sign in as Demo Employee
      await tester.tap(find.text('Demo Employee'));
      await tester.pumpAndSettle();

      expect(find.text('Employee Dashboard'), findsOneWidget);

      // Toggle language to Bangla
      await tester.tap(find.text('EN | বাং'));
      await tester.pumpAndSettle();
      expect(find.text('চাকরিজীবী ড্যাশবোর্ড'), findsOneWidget);

      // Open Settings and toggle Dark Mode -> verify floating toast
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      expect(find.text('সেটিংস ও কাস্টমাইজেশন'), findsOneWidget);
      await tester.tap(find.text('ডার্ক'));
      await tester.pumpAndSettle();
      expect(find.text('ডার্ক মোড চালু হয়েছে'), findsOneWidget);

      // Switch back to English and return to shell
      await tester.tap(find.text('English (Default)'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Navigate across tabs
      await tester.scrollUntilVisible(
        find.text('Jan 2028 Full Pay Scale Preview'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Jan 2028 Full Pay Scale Preview'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.receipt_long_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Payslip & Loans'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Download iBAS++ Fixation Sheet (PDF)'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('9th Pay Scale Roadmap (2026–2028 iBAS++)'), findsOneWidget);
      expect(find.text('Download iBAS++ Fixation Sheet (PDF)'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.event_available_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Leaves & Encashment'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.auto_awesome_mosaic_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Tools & Reminders'), findsOneWidget);

      // Log out and sign in as Demo Admin
      await tester.tap(find.byIcon(Icons.logout_rounded));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Demo Admin'));
      await tester.tap(find.text('Demo Admin'));
      await tester.pumpAndSettle();

      final adminTabIcon = find.byIcon(Icons.admin_panel_settings_outlined);
      expect(adminTabIcon, findsOneWidget);
      await tester.tap(adminTabIcon);
      await tester.pumpAndSettle();
      expect(find.text('Admin Control Panel'), findsOneWidget);

      // Open upgraded Publish App Update sheet and verify polished form controls
      await tester.tap(find.text('Publish'));
      await tester.pumpAndSettle();
      expect(find.text('Publish App Update'), findsOneWidget);
      expect(find.text('Use GitHub Release URL Template'), findsOneWidget);
      expect(find.text('Publish Update'), findsOneWidget);
    },
  );
}
