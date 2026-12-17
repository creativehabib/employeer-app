import 'package:employeer_app/data/repositories/employee_repository.dart';
import 'package:employeer_app/data/services/local_storage_service.dart';
import 'package:employeer_app/domain/models/app_update_info.dart';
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
      await tester.drag(find.byType(ListView).first, const Offset(0, -350));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Recreation Leave (3-Year Cycle)'));
      await tester.pumpAndSettle();
      expect(find.text('Remaining Recreation Leave Schedule'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.auto_awesome_mosaic_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Tools & Reminders'), findsOneWidget);
      expect(find.text('Arrear Calc'), findsOneWidget);
      expect(find.text('Bonus Tracker'), findsOneWidget);
      await tester.drag(find.byType(ListView).first, const Offset(0, -250));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Age & Service'));
      await tester.pumpAndSettle();
      expect(find.text('Age Calculator'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).first, const Offset(0, -850));
      await tester.pumpAndSettle();
      expect(find.text('Holidays (Govt/Org)'), findsOneWidget);
      expect(find.text('TA/DA Tour Bill'), findsOneWidget);
      expect(find.text('Document Vault'), findsOneWidget);

      // Verify custom institution/university holiday calendar (Add & Sample Preset)
      await tester.tap(find.text('Holidays (Govt/Org)'));
      await tester.pumpAndSettle();
      expect(find.text('Holiday Calendar (Govt & Institution)'), findsOneWidget);
      await tester.tap(find.text('Load Sample University Calendar'));
      await tester.pumpAndSettle();
      expect(find.text('National University Foundation Day'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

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

      // Open upgraded Publish App Update sheet and verify polished form + Auto Build sync
      final expectedBuild1 = AppUpdateInfo.currentAppBuild + 1;
      final expectedBuild2 = AppUpdateInfo.currentAppBuild + 2;
      await tester.tap(find.text('Publish'));
      await tester.pumpAndSettle();
      expect(find.text('Publish App Update'), findsOneWidget);
      expect(find.text('Build # (Auto)'), findsOneWidget);
      expect(find.text('$expectedBuild1'), findsWidgets);
      await tester.tap(find.byIcon(Icons.add_circle_outline_rounded));
      await tester.pumpAndSettle();
      expect(find.text('$expectedBuild2'), findsWidgets);
      expect(find.text('Use GitHub Release URL Template'), findsOneWidget);
      expect(find.text('Publish Update'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Publish Update'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(find.text('Publish Update'));
      await tester.tap(find.text('Publish Update'));
      await tester.pumpAndSettle();

      // Verify upgraded AppUpdateDialog modal via Settings update banner
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).last, const Offset(0, -300));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New App Update Available'));
      await tester.pumpAndSettle();
      expect(find.text('MANDATORY UPDATE'), findsOneWidget);
      expect(find.text('Update Now'), findsOneWidget);
      await tester.tap(find.text('Close Preview'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Verify mandatory update locks out non-admin employees completely
      await tester.tap(find.byIcon(Icons.logout_rounded));
      await tester.pumpAndSettle(const Duration(seconds: 4));
      await tester.ensureVisible(find.text('Demo Employee'));
      await tester.tap(find.text('Demo Employee'));
      await tester.pumpAndSettle();
      expect(find.text('Update Required'), findsOneWidget);
      expect(
        find.text(
          'Please update the app to continue. You cannot use any features until you install the latest version.',
        ),
        findsOneWidget,
      );
      expect(find.text('Employee Dashboard'), findsNothing);
    },
  );

  testWidgets(
    'Deactivated employee cannot sign in and sees Contact Admin message',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final localStorage = await LocalStorageService.create();
      final repo = EmployeeRepository(
        localStorage: localStorage,
        firebaseReady: false,
      );

      await tester.pumpWidget(EmployeerApp(repository: repo));
      await tester.pumpAndSettle();

      // Sign in as Admin and toggle Demo Employee inactive
      await tester.ensureVisible(find.text('Demo Admin'));
      await tester.tap(find.text('Demo Admin'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.admin_panel_settings_outlined));
      await tester.pumpAndSettle();

      final toggle = find.byType(Switch).first;
      await tester.drag(find.byType(ListView).last, const Offset(0, -450));
      await tester.pumpAndSettle();
      await tester.ensureVisible(toggle);
      await tester.tap(toggle);
      await tester.pumpAndSettle();

      // Sign out and attempt to sign in as Demo Employee
      await tester.tap(find.byIcon(Icons.logout_rounded));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Demo Employee'));
      await tester.tap(find.text('Demo Employee'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Your account is inactive. Please contact Admin.'),
        findsOneWidget,
      );
      expect(find.text('Employee Dashboard'), findsNothing);
    },
  );
}
