import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:ichu_mobile_app/app.dart';
import 'package:ichu_mobile_app/features/cattle_information/application/facades/cattle_lookup_facade.dart';
import 'package:ichu_mobile_app/features/cattle_information/application/services/cattle_management_service.dart';
import 'package:ichu_mobile_app/features/cattle_information/application/services/cattle_read_service.dart';
import 'package:ichu_mobile_app/features/cattle_information/domain/model/cattle.dart';
import 'package:ichu_mobile_app/features/cattle_information/presentation/pages/cattle_list_page.dart';
import 'package:ichu_mobile_app/features/cattle_information/presentation/pages/cattle_master_detail_page.dart';
import 'package:ichu_mobile_app/features/cattle_information/presentation/pages/cattle_profile_page.dart';
import 'package:ichu_mobile_app/features/iam/application/facades/authorized_ranch_session.dart';
import 'package:ichu_mobile_app/features/iam/application/services/auth_service.dart';
import 'package:ichu_mobile_app/features/iam/application/services/authentication_lifecycle.dart';
import 'package:ichu_mobile_app/features/iam/application/services/herd_advisory_service.dart';
import 'package:ichu_mobile_app/features/iam/application/services/professional_profile_service.dart';
import 'package:ichu_mobile_app/features/iam/application/services/ranch_selection_service.dart';
import 'package:ichu_mobile_app/features/iam/application/services/registration_service.dart';
import 'package:ichu_mobile_app/features/iam/domain/model/auth_user.dart';
import 'package:ichu_mobile_app/features/iam/domain/model/iam_account.dart';
import 'package:ichu_mobile_app/features/iam/domain/model/ranch_access.dart';
import 'package:ichu_mobile_app/features/operations_monitoring/application/services/alert_notification_service.dart';
import 'package:ichu_mobile_app/features/operations_monitoring/application/services/alert_read_service.dart';
import 'package:ichu_mobile_app/features/operations_monitoring/application/services/edge_alert_read_service.dart';
import 'package:ichu_mobile_app/features/operations_monitoring/application/services/field_record_service.dart';
import 'package:ichu_mobile_app/features/operations_monitoring/application/services/monitoring_read_service.dart';
import 'package:ichu_mobile_app/features/operations_monitoring/application/services/waterer_read_service.dart';
import 'package:ichu_mobile_app/features/operations_monitoring/infrastructure/adapters/field_cattle_directory_adapter.dart';
import 'package:ichu_mobile_app/features/planning/application/services/planning_reminder_notification_service.dart';
import 'package:ichu_mobile_app/features/planning/application/services/reminder_lead_days_service.dart';
import 'package:ichu_mobile_app/shared/application/services/language_service.dart';
import 'package:ichu_mobile_app/shared/domain/model/app_language.dart';
import 'package:ichu_mobile_app/shared/infrastructure/i18n/generated/app_localizations.dart';

import 'support/fake_alert_notifier.dart';
import 'support/fake_alert_repository.dart';
import 'support/fake_cattle_command_repository.dart';
import 'support/fake_cattle_repository.dart';
import 'support/fake_edge_alert_repository.dart';
import 'support/fake_herd_advisory_repository.dart';
import 'support/fake_iam_repositories.dart';
import 'support/fake_monitoring_repository.dart';
import 'support/fake_planning_reminder_notifier.dart';
import 'support/fake_planning_reminder_repository.dart';
import 'support/fake_professional_profile_repository.dart';
import 'support/fake_registration_repositories.dart';
import 'support/memory_field_record_repository.dart';
import 'support/memory_language_preferences.dart';
import 'support/memory_notified_alert_repository.dart';
import 'support/memory_notified_planning_reminder_repository.dart';
import 'support/memory_reminder_lead_days_repository.dart';
import 'support/waterer_test_support.dart';

const _user = AuthUser(
  uid: 'tablet-layout-user',
  email: 'user@example.test',
  emailVerified: true,
);
const _account = IamAccount(
  id: '11111111-1111-4111-8111-111111111111',
  email: 'user@example.test',
  role: AccountRole.ranchManager,
  status: 'Active',
);
const _ranch = RanchAccess(
  ranchId: '22222222-2222-4222-8222-222222222222',
  scope: AccessScope.read,
  name: 'North ranch',
  region: 'Cusco',
  district: 'Anta',
);
const _cattleId = '33333333-3333-4333-8333-333333333333';

void main() {
  testWidgets(
    'tablets show the herd list and the selected profile in the same screen',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final fixture = await _pumpApp(tester);
      _stageAnimal(fixture.cattle);
      expect(fixture.ranchSelection.select(_ranch.ranchId), isTrue);
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('account-animals')));

      final master = find.byType(CattleMasterDetailPage);
      final strings = AppLocalizations.of(tester.element(master));
      expect(master, findsOneWidget);
      expect(find.byType(CattleListPage), findsOneWidget);
      expect(find.text(strings.cattleSelectPrompt), findsOneWidget);

      await _tap(tester, find.byKey(const Key('cattle-open-$_cattleId')));

      expect(find.text(strings.cattleSelectPrompt), findsNothing);
      expect(
        find.descendant(of: master, matching: find.byType(CattleProfilePage)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: master,
          matching: find.byKey(const Key('cattle-profile-data')),
        ),
        findsOneWidget,
      );
      expect(find.byType(CattleListPage), findsOneWidget);
      expect(
        GoRouterState.of(tester.element(master)).uri.path,
        '/account/animals',
      );
    },
  );

  testWidgets('phones keep the single animal list and profile routes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final fixture = await _pumpApp(tester);
    _stageAnimal(fixture.cattle);
    expect(fixture.ranchSelection.select(_ranch.ranchId), isTrue);
    await tester.pumpAndSettle();
    await _tap(tester, find.byKey(const Key('account-animals')));

    expect(find.byType(CattleListPage), findsOneWidget);
    expect(find.byType(CattleMasterDetailPage), findsNothing);

    await _tap(tester, find.byKey(const Key('cattle-open-$_cattleId')));
    expect(find.byType(CattleProfilePage), findsOneWidget);
    expect(find.byType(CattleMasterDetailPage), findsNothing);
  });
}

void _stageAnimal(FakeCattleRepository cattle) {
  final animal = syntheticCattle(ranchId: _ranch.ranchId, id: _cattleId);
  cattle
    ..listResult = <Cattle>[animal]
    ..profileResult = CattleProfile(
      cattle: animal,
      device: const CattleDevice(isAvailable: true),
    );
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<({FakeCattleRepository cattle, RanchSelectionService ranchSelection})>
_pumpApp(WidgetTester tester) async {
  final language = LanguageService(
    MemoryLanguagePreferences(language: AppLanguage.english),
  );
  await language.initialize();
  final identity = FakeAuthenticationRepository()
    ..isConfigured = true
    ..user = _user
    ..signInUser = _user;
  final accounts = FakeAccountRepository()
    ..isConfigured = true
    ..ranches = [_ranch]
    ..account = _account;
  final lifecycle = AuthenticationLifecycle(identity);
  final auth = AuthService(authentication: lifecycle, accounts: accounts);
  final ranchSelection = RanchSelectionService(session: auth);
  final ranchAccess = AuthorizedRanchSession(
    session: auth,
    selection: ranchSelection,
    authentication: lifecycle,
  );
  final cattle = FakeCattleRepository();
  final cattleService = CattleReadService(access: ranchAccess, cattle: cattle);
  final fieldRecordService = FieldRecordService(
    access: ranchAccess,
    repository: MemoryFieldRecordRepository(),
  );
  final fieldCattleDirectory = FieldCattleDirectoryAdapter(
    lookup: CattleLookupFacade(access: ranchAccess, cattle: cattle),
  );
  final herdAdvisoryService = HerdAdvisoryService(
    advisories: FakeHerdAdvisoryRepository(),
    selection: ranchSelection,
  );
  final cattleManagementService = CattleManagementService(
    access: ranchAccess,
    commands: FakeCattleCommandRepository(),
  );
  final monitoringService = MonitoringReadService(
    access: ranchAccess,
    monitoring: FakeMonitoringRepository(),
  );
  final alertService = AlertReadService(
    access: ranchAccess,
    alerts: FakeAlertRepository(),
  );
  // Polling has its own tests; enabling it here would leave a timer pending.
  final alertNotifications = AlertNotificationService(
    access: ranchAccess,
    alerts: FakeAlertRepository()..configured = false,
    notifier: FakeAlertNotifier(),
    notified: MemoryNotifiedAlertRepository(),
  );
  final reminderLeadDays = ReminderLeadDaysService(
    MemoryReminderLeadDaysRepository(),
  );
  // Polling is covered by its own tests; here it would leave a periodic timer pending.
  final planningReminders = PlanningReminderNotificationService(
    access: ranchAccess,
    reminders: FakePlanningReminderRepository()..configured = false,
    notifier: FakePlanningReminderNotifier(),
    notified: MemoryNotifiedPlanningReminderRepository(),
    leadDays: reminderLeadDays,
  );
  final edgeAlertService = EdgeAlertReadService(
    access: ranchAccess,
    edgeAlerts: FakeEdgeAlertRepository(),
  );
  final watererService = WatererReadService(
    access: ranchAccess,
    waterers: FakeWatererRepository(),
  );
  final profileService = ProfessionalProfileService(
    session: auth,
    profiles: FakeProfessionalProfileRepository()..account = _account,
  );
  final registrationIdentity = FakeIdentityRegistrationRepository()
    ..isConfigured = true;
  final registrationLifecycle = AuthenticationLifecycle(registrationIdentity);
  final registration = RegistrationService(
    authentication: registrationLifecycle,
    accounts: FakeAccountRegistrationRepository()..isConfigured = true,
  );
  addTearDown(() async {
    watererService.dispose();
    edgeAlertService.dispose();
    planningReminders.dispose();
    reminderLeadDays.dispose();
    alertNotifications.dispose();
    alertService.dispose();
    fieldRecordService.dispose();
    monitoringService.dispose();
    cattleManagementService.dispose();
    cattleService.dispose();
    ranchAccess.dispose();
    profileService.dispose();
    ranchSelection.dispose();
    auth.dispose();
    registration.dispose();
    lifecycle.dispose();
    registrationLifecycle.dispose();
    await identity.close();
    await registrationIdentity.close();
    language.dispose();
  });
  await tester.pumpWidget(
    IchuApp(
      language: language,
      authentication: auth,
      registration: registration,
      profileService: profileService,
      ranchSelection: ranchSelection,
      cattleService: cattleService,
      herdAdvisoryService: herdAdvisoryService,
      cattleManagementService: cattleManagementService,
      monitoringService: monitoringService,
      alertService: alertService,
      alertNotifications: alertNotifications,
      reminderLeadDays: reminderLeadDays,
      planningReminders: planningReminders,
      edgeAlertService: edgeAlertService,
      watererService: watererService,
      fieldRecordService: fieldRecordService,
      fieldCattleDirectory: fieldCattleDirectory,
    ),
  );
  await tester.pumpAndSettle();
  return (cattle: cattle, ranchSelection: ranchSelection);
}
