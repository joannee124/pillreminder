// After registering, the app opens the health profile first; saving or
// skipping it lands on the dashboard. Logging in to an existing account
// still goes straight to the dashboard.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pill_reminder/app.dart';
import 'package:pill_reminder/core/notifications/notification_service.dart';
import 'package:pill_reminder/core/notifications/reminder_planner.dart';
import 'package:pill_reminder/features/auth/data/demo_auth_repository.dart';
import 'package:pill_reminder/features/dashboard/data/demo_dashboard_repository.dart';
import 'package:pill_reminder/features/dashboard/view/dashboard_screen.dart';
import 'package:pill_reminder/features/facilities/data/demo_facility_repository.dart';
import 'package:pill_reminder/features/facilities/data/location_service.dart';
import 'package:pill_reminder/features/medications/data/demo_medication_repository.dart';
import 'package:pill_reminder/features/profile/data/profile_repository.dart';
import 'package:pill_reminder/features/profile/view/profile_screen.dart';

class _NoReminders implements ReminderPlatform {
  @override
  Stream<DoseNotificationTap> get taps => const Stream.empty();
  @override
  DoseNotificationTap? takeLaunchTap() => null;
  @override
  Future<ReminderPermission> permission() async => ReminderPermission.granted;
  @override
  Future<bool> requestNotifications() async => true;
  @override
  Future<void> requestExactAlarms() async {}
  @override
  Future<void> requestBackgroundRun() async {}
  @override
  Future<void> openAppDetails() async {}
  @override
  Future<String?> deviceMaker() async => null;
  @override
  Future<void> openSettings() async {}
  @override
  Future<void> replaceAll(List<PlannedReminder> reminders, {required bool exact}) async {}
  @override
  Future<void> cancel(int id) async {}
  @override
  Future<void> cancelAll() async {}
  @override
  Future<void> scheduleTest({required bool exact, Duration delay = const Duration(seconds: 10)}) async {}
}

/// The first pump starts any animation or timer; the second lets it finish.
Future<void> _wait(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 2));
}

Future<void> _type(WidgetTester tester, String label, String text) =>
    tester.enterText(find.widgetWithText(TextFormField, label), text);

void main() {
  late DemoDashboardRepository dashboard;

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    dashboard = DemoDashboardRepository();
    await tester.pumpWidget(PillReminderApp(
      authRepository: DemoAuthRepository(),
      dashboardRepository: dashboard,
      medicationRepository: DemoMedicationRepository(dashboard),
      reminderPlatform: _NoReminders(),
      facilityRepository: DemoFacilityRepository(),
      locationService: GeolocatorLocationService(),
      profileRepository: DemoProfileRepository(),
    ));
    await _wait(tester);
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 7)); // let snack bars close
    await tester.pumpWidget(const SizedBox());
    await dashboard.dispose();
  }

  Future<void> register(WidgetTester tester) async {
    await tester.tap(find.text('Create an account'));
    await _wait(tester);
    await _type(tester, 'Full name', 'Aminah Binti Ali');
    await _type(tester, 'Email', 'aminah@example.com');
    await _type(tester, 'Password', 'secret123');
    await _type(tester, 'Confirm password', 'secret123');
    final submit = find.text('Create account');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await _wait(tester);
    await _wait(tester);
  }

  testWidgets('a new account opens the health profile, and skipping it shows the dashboard',
      (tester) async {
    await pumpApp(tester);
    await register(tester);

    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.text('Your health profile'), findsOneWidget);
    expect(find.text('Account created'), findsOneWidget);

    await tester.tap(find.text('Skip for now'));
    await _wait(tester);
    expect(find.byType(ProfileScreen), findsNothing);
    expect(find.byType(DashboardScreen), findsOneWidget);
    await finish(tester);
  });

  testWidgets('saving the health profile after sign-up shows the dashboard', (tester) async {
    await pumpApp(tester);
    await register(tester);

    await tester.tap(find.text('Male'));
    await tester.pump();
    await tester.tap(find.text('Save and continue'));
    await _wait(tester); // saves on the phone
    await _wait(tester); // closes the profile
    expect(find.byType(ProfileScreen), findsNothing);
    expect(find.byType(DashboardScreen), findsOneWidget);
    expect(find.text('Health profile saved'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('logging in to an existing account goes straight to the dashboard', (tester) async {
    await pumpApp(tester);
    await _type(tester, 'Email', 'aminah@example.com');
    await _type(tester, 'Password', 'secret123');
    await tester.tap(find.text('Log in').last);
    await _wait(tester);
    await _wait(tester);

    expect(find.byType(ProfileScreen), findsNothing);
    expect(find.byType(DashboardScreen), findsOneWidget);
    await finish(tester);
  });
}
