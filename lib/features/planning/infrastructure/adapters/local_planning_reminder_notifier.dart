import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../../../shared/infrastructure/i18n/generated/app_localizations.dart';
import '../../../../shared/infrastructure/notifications/local_notification_platform.dart';
import '../../domain/model/planning_reminder.dart';
import '../../domain/repositories/planning_reminder_notifier.dart';
import '../i18n/planning_labels.dart';

/// Posts planning reminders through the shared notification platform.
final class LocalPlanningReminderNotifier implements PlanningReminderNotifier {
  LocalPlanningReminderNotifier({
    required this._platform,
    required this._locale,
  });

  static const _channelId = 'planning_reminders';
  // Lets the shared tap handler tell reminder taps apart from alert taps.
  static const _payload = 'planning-reminders';

  final LocalNotificationPlatform _platform;
  final Locale Function() _locale;

  @override
  Future<void> initialize() => _platform.initialize();

  @override
  Future<void> show(PlanningReminder reminder) {
    final strings = lookupAppLocalizations(_locale());
    return _platform.show(
      key: reminder.activityId,
      channelId: _channelId,
      channelName: strings.planningReminderChannelName,
      title: reminder.title,
      body: strings.planningReminderBody(
        planningCampaignKindLabel(strings, reminder.campaignKind),
        DateFormat.yMMMd(
          strings.localeName,
        ).add_jm().format(reminder.scheduledAt.toLocal()),
        reminder.pendingCattleCount,
      ),
      payload: _payload,
    );
  }
}
