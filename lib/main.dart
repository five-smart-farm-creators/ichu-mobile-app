import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'features/cattle_information/application/services/cattle_management_service.dart';
import 'features/cattle_information/application/services/cattle_read_service.dart';
import 'features/cattle_information/application/facades/cattle_lookup_facade.dart';
import 'features/cattle_information/infrastructure/http/cattle_api_client.dart';
import 'features/cattle_information/infrastructure/repositories/rest_cattle_command_repository.dart';
import 'features/cattle_information/infrastructure/repositories/rest_cattle_repository.dart';
import 'features/iam/application/facades/authorized_ranch_session.dart';
import 'features/iam/application/services/auth_service.dart';
import 'features/iam/application/services/authentication_lifecycle.dart';
import 'features/iam/application/services/herd_advisory_service.dart';
import 'features/iam/application/services/registration_service.dart';
import 'features/iam/application/services/professional_profile_service.dart';
import 'features/iam/application/services/ranch_selection_service.dart';
import 'features/iam/infrastructure/configuration/firebase_client_config.dart';
import 'features/iam/infrastructure/http/authenticated_api_client.dart';
import 'features/iam/infrastructure/http/herd_advisory_api_client.dart';
import 'features/iam/infrastructure/repositories/firebase_auth_repository.dart';
import 'features/iam/infrastructure/repositories/firebase_registration_repository.dart';
import 'features/iam/infrastructure/repositories/iam_account_repository.dart';
import 'features/iam/infrastructure/repositories/iam_professional_profile_repository.dart';
import 'features/iam/infrastructure/repositories/iam_account_registration_repository.dart';
import 'features/iam/infrastructure/repositories/rest_herd_advisory_repository.dart';
import 'features/operations_monitoring/application/services/monitoring_read_service.dart';
import 'features/operations_monitoring/application/services/alert_read_service.dart';
import 'features/operations_monitoring/application/services/edge_alert_read_service.dart';
import 'features/operations_monitoring/application/services/waterer_read_service.dart';
import 'features/operations_monitoring/infrastructure/repositories/rest_waterer_repository.dart';
import 'features/operations_monitoring/application/services/alert_notification_service.dart';
import 'features/operations_monitoring/application/services/field_record_service.dart';
import 'features/operations_monitoring/infrastructure/http/monitoring_api_client.dart';
import 'features/operations_monitoring/infrastructure/repositories/rest_monitoring_repository.dart';
import 'features/operations_monitoring/infrastructure/repositories/rest_alert_repository.dart';
import 'features/operations_monitoring/infrastructure/repositories/rest_edge_alert_repository.dart';
import 'features/operations_monitoring/infrastructure/repositories/rest_field_record_sync_repository.dart';
import 'features/operations_monitoring/infrastructure/adapters/field_cattle_directory_adapter.dart';
import 'features/operations_monitoring/infrastructure/adapters/local_alert_notifier.dart';
import 'features/operations_monitoring/infrastructure/preferences/shared_preferences_field_record_repository.dart';
import 'features/operations_monitoring/infrastructure/preferences/shared_preferences_notified_alert_repository.dart';
import 'features/planning/application/services/planning_reminder_notification_service.dart';
import 'features/planning/application/services/reminder_lead_days_service.dart';
import 'features/planning/infrastructure/adapters/local_planning_reminder_notifier.dart';
import 'features/planning/infrastructure/http/planning_api_client.dart';
import 'features/planning/infrastructure/preferences/shared_preferences_notified_planning_reminder_repository.dart';
import 'features/planning/infrastructure/preferences/shared_preferences_reminder_lead_days_repository.dart';
import 'features/planning/infrastructure/repositories/rest_planning_reminder_repository.dart';
import 'shared/application/services/language_service.dart';
import 'shared/infrastructure/notifications/local_notification_platform.dart';
import 'shared/infrastructure/preferences/device_language_preference_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _registerFontLicenses();
  final language = LanguageService(
    DeviceLanguagePreferenceRepository(SharedPreferencesAsync()),
  );
  await language.initialize();
  final config = AppConfig.fromEnvironment();
  final platform = switch (defaultTargetPlatform) {
    TargetPlatform.android when !kIsWeb => FirebaseNativePlatform.android,
    TargetPlatform.iOS when !kIsWeb => FirebaseNativePlatform.ios,
    _ => FirebaseNativePlatform.unsupported,
  };
  final firebaseConfig = FirebaseClientConfig.fromEnvironment(platform);
  final identity = AuthenticationLifecycle(
    await FirebaseAuthRepository.initialize(firebaseConfig),
  );
  final registrationIdentity = AuthenticationLifecycle(
    await FirebaseRegistrationRepository.initialize(firebaseConfig),
  );
  final client = http.Client();
  final registration = RegistrationService(
    authentication: registrationIdentity,
    accounts: IamAccountRegistrationRepository(
      api: config.isApiConfigured
          ? AuthenticatedApiClient(
              baseUri: config.apiBaseUri!,
              client: client,
              authentication: registrationIdentity,
              languageTag: () =>
                  language.current.code == 'es' ? 'es-419' : 'en-US',
            )
          : null,
    ),
  );
  final api = config.isApiConfigured
      ? AuthenticatedApiClient(
          baseUri: config.apiBaseUri!,
          client: client,
          authentication: identity,
          languageTag: () => language.current.code == 'es' ? 'es-419' : 'en-US',
        )
      : null;
  final authentication = AuthService(
    authentication: identity,
    accounts: IamAccountRepository(api: api),
  );
  final profileService = ProfessionalProfileService(
    session: authentication,
    profiles: IamProfessionalProfileRepository(api: api),
  );
  final ranchSelection = RanchSelectionService(session: authentication);
  final ranchAccess = AuthorizedRanchSession(
    session: authentication,
    selection: ranchSelection,
    authentication: identity,
  );
  final cattleApi = config.isApiConfigured
      ? CattleApiClient(
          baseUri: config.apiBaseUri!,
          client: client,
          session: ranchAccess,
          languageTag: () => language.current.code == 'es' ? 'es-419' : 'en-US',
        )
      : null;
  final cattleRepository = RestCattleRepository(api: cattleApi);
  final cattleService = CattleReadService(
    access: ranchAccess,
    cattle: cattleRepository,
  );
  final fieldCattleDirectory = FieldCattleDirectoryAdapter(
    lookup: CattleLookupFacade(access: ranchAccess, cattle: cattleRepository),
  );
  final cattleManagementService = CattleManagementService(
    access: ranchAccess,
    commands: RestCattleCommandRepository(api: cattleApi),
  );
  final herdAdvisoryService = HerdAdvisoryService(
    advisories: RestHerdAdvisoryRepository(
      api: HerdAdvisoryApiClient(api: api, session: ranchAccess),
    ),
    selection: ranchSelection,
  );
  final monitoringApi = config.isApiConfigured
      ? MonitoringApiClient(
          baseUri: config.apiBaseUri!,
          client: client,
          session: ranchAccess,
          languageTag: () => language.current.code == 'es' ? 'es-419' : 'en-US',
        )
      : null;
  final monitoringService = MonitoringReadService(
    access: ranchAccess,
    monitoring: RestMonitoringRepository(api: monitoringApi),
  );
  final fieldRecordService = FieldRecordService(
    access: ranchAccess,
    repository: SharedPreferencesFieldRecordRepository(
      SharedPreferencesAsync(),
    ),
    syncRepository: RestFieldRecordSyncRepository(api: monitoringApi),
  );
  final alertRepository = RestAlertRepository(api: monitoringApi);
  final alertService = AlertReadService(
    access: ranchAccess,
    alerts: alertRepository,
  );
  final edgeAlertService = EdgeAlertReadService(
    access: ranchAccess,
    edgeAlerts: RestEdgeAlertRepository(alerts: alertRepository),
  );
  final notificationPlatform = LocalNotificationPlatform(
    plugin: FlutterLocalNotificationsPlugin(),
  );
  final alertNotifications = AlertNotificationService(
    access: ranchAccess,
    alerts: alertRepository,
    notifier: LocalAlertNotifier(
      platform: notificationPlatform,
      locale: () => Locale(language.current.code),
    ),
    notified: SharedPreferencesNotifiedAlertRepository(
      SharedPreferencesAsync(),
    ),
  );
  final watererService = WatererReadService(
    access: ranchAccess,
    waterers: RestWatererRepository(api: monitoringApi),
  );
  final reminderLeadDays = ReminderLeadDaysService(
    SharedPreferencesReminderLeadDaysRepository(SharedPreferencesAsync()),
  );
  await reminderLeadDays.initialize();
  final planningApi = config.isApiConfigured
      ? PlanningApiClient(
          baseUri: config.apiBaseUri!,
          client: client,
          session: ranchAccess,
        )
      : null;
  final planningReminders = PlanningReminderNotificationService(
    access: ranchAccess,
    reminders: RestPlanningReminderRepository(api: planningApi),
    notifier: LocalPlanningReminderNotifier(
      platform: notificationPlatform,
      locale: () => Locale(language.current.code),
    ),
    notified: SharedPreferencesNotifiedPlanningReminderRepository(
      SharedPreferencesAsync(),
    ),
    leadDays: reminderLeadDays,
  );
  runApp(
    IchuApp(
      language: language,
      authentication: authentication,
      registration: registration,
      profileService: profileService,
      ranchSelection: ranchSelection,
      cattleService: cattleService,
      herdAdvisoryService: herdAdvisoryService,
      cattleManagementService: cattleManagementService,
      monitoringService: monitoringService,
      alertService: alertService,
      alertNotifications: alertNotifications,
      edgeAlertService: edgeAlertService,
      watererService: watererService,
      fieldRecordService: fieldRecordService,
      fieldCattleDirectory: fieldCattleDirectory,
      reminderLeadDays: reminderLeadDays,
      planningReminders: planningReminders,
      onDispose: () {
        planningReminders.dispose();
        reminderLeadDays.dispose();
        watererService.dispose();
        edgeAlertService.dispose();
        alertNotifications.dispose();
        alertService.dispose();
        fieldRecordService.dispose();
        monitoringService.dispose();
        cattleManagementService.dispose();
        cattleService.dispose();
        ranchAccess.dispose();
        profileService.dispose();
        ranchSelection.dispose();
        authentication.dispose();
        registration.dispose();
        identity.dispose();
        registrationIdentity.dispose();
        client.close();
        language.dispose();
      },
    ),
  );
}

void _registerFontLicenses() {
  for (final (family, folder) in [
    ('Outfit', 'outfit'),
    ('Plus Jakarta Sans', 'plus_jakarta_sans'),
  ]) {
    LicenseRegistry.addLicense(() async* {
      final text = await rootBundle.loadString('assets/fonts/$folder/OFL.txt');
      yield LicenseEntryWithLineBreaks([family], text);
    });
  }
}
