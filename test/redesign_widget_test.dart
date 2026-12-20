import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:employeer_app/data/repositories/employee_repository.dart';
import 'package:employeer_app/data/services/local_storage_service.dart';
import 'package:employeer_app/main.dart';

void main() {
  testWidgets(
    'Profile & Salary Setup supports grade picker, step sync, and unsaved changes prompt',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'privacy_guarantee_accepted_v1': true,
      });
      final localStorage = await LocalStorageService.create();
      final repo = EmployeeRepository(
        localStorage: localStorage,
        firebaseReady: false,
      );

      await tester.pumpWidget(EmployeerApp(repository: repo));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Demo Employee'));
      await tester.tap(find.text('Demo Employee'));
      await tester.pumpAndSettle();

      // Open Profile & Salary Setup via Settings
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit Profile & Salary'));
      await tester.pumpAndSettle();
      expect(find.text('Profile & Salary Setup'), findsOneWidget);

      // Searchable Grade picker sheet
      await tester.scrollUntilVisible(
        find.text('Bangladesh Pay Scale Grade'),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bangladesh Pay Scale Grade'));
      await tester.pumpAndSettle();
      expect(find.text('Select Bangladesh Pay Scale Grade'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      // View All Steps sheet
      await tester.ensureVisible(find.textContaining('View All'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('View All'));
      await tester.pumpAndSettle();
      expect(find.textContaining('All Pay Steps'), findsOneWidget);
      await tester.tap(find.text('Step 2'));
      await tester.pumpAndSettle();

      // Scroll to Live Salary Preview
      await tester.drag(find.byType(ListView).first, const Offset(0, -350));
      await tester.pumpAndSettle();
      expect(find.text('Live Salary Preview'), findsOneWidget);

      // Editing field makes form dirty; back shows Unsaved Changes sheet
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Unsaved Changes'), findsOneWidget);
      expect(find.text('Continue Editing'), findsOneWidget);
      await tester.tap(find.text('Discard Changes'));
      await tester.pumpAndSettle();
      expect(find.text('Settings'), findsOneWidget);
    },
  );

  testWidgets(
    'Tools search filters across categories and Recreation Timeline opens cleanly',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'privacy_guarantee_accepted_v1': true,
      });
      final localStorage = await LocalStorageService.create();
      final repo = EmployeeRepository(
        localStorage: localStorage,
        firebaseReady: false,
      );

      await tester.pumpWidget(EmployeerApp(repository: repo));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Demo Employee'));
      await tester.tap(find.text('Demo Employee'));
      await tester.pumpAndSettle();

      // Verify Leaves & Recreation Timeline sheet
      await tester.tap(find.byIcon(Icons.event_available_outlined));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).first, const Offset(0, -300));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Recreation Leave (3-Year Cycle)'));
      await tester.pumpAndSettle();
      expect(find.text('Remaining Recreation Leave Schedule'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      // Verify Tools category grouping & live search
      await tester.tap(find.byIcon(Icons.auto_awesome_mosaic_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Salary & Finance'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'Pension');
      await tester.pumpAndSettle();
      expect(find.text('Pension & Gratuity'), findsOneWidget);
      expect(find.text('Arrear Calc'), findsNothing);

      // Clear search via icon button
      await tester.tap(find.byIcon(Icons.clear_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Arrear Calc'), findsOneWidget);
    },
  );

  testWidgets(
    'Ocean Blue preset, Dark Mode, and narrow 320px large-text viewport render cleanly without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 1.25;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      SharedPreferences.setMockInitialValues({
        'privacy_guarantee_accepted_v1': true,
      });
      final localStorage = await LocalStorageService.create();
      final repo = EmployeeRepository(
        localStorage: localStorage,
        firebaseReady: false,
      );

      await tester.pumpWidget(EmployeerApp(repository: repo));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Demo Employee'));
      await tester.tap(find.text('Demo Employee'));
      await tester.pumpAndSettle();

      // Open Settings, switch to Ocean Blue & Dark mode
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).last, const Offset(0, -350));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Ocean Blue'));
      await tester.pumpAndSettle();
      expect(find.text('Selected color: Ocean Blue'), findsOneWidget);

      await tester.drag(find.byType(ListView).last, const Offset(0, 250));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();

      await tester.pageBack();
      await tester.pumpAndSettle();

      // Switch across Payslip, Leaves, Tools at 320px without FlutterError overflow
      await tester.tap(find.byIcon(Icons.receipt_long_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Net Payable Salary'), findsWidgets);

      await tester.tap(find.byIcon(Icons.event_available_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Casual Leave'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.auto_awesome_mosaic_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Employee Utility Tools'), findsOneWidget);
    },
  );
}
