import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../../shared/infrastructure/i18n/generated/app_localizations.dart';
import '../../../../shared/infrastructure/notifications/local_notification_platform.dart';
import '../../domain/model/ranch_alert.dart';
import '../../domain/repositories/alert_notifier.dart';
import '../i18n/alert_type_labels.dart';

/// Posts alert notifications through the shared notification platform.
final class LocalAlertNotifier implements AlertNotifier {
  LocalAlertNotifier({required this._platform, required this._locale});

  static const _channelId = 'cloud_alerts';
  // Lets the shared tap handler tell alert taps apart from other features.
  static const _payload = 'cloud-alerts';

  final LocalNotificationPlatform _platform;
  final Locale Function() _locale;

  @override
  Stream<void> get taps =>
      _platform.taps.where((payload) => payload == _payload).map<void>((_) {});

  @override
  Future<void> initialize() => _platform.initialize();

  @override
  Future<void> show(RanchAlert alert) {
    final strings = lookupAppLocalizations(_locale());
    return _platform.show(
      key: alert.alertId,
      channelId: _channelId,
      channelName: strings.alertNotificationChannelName,
      title: switch (alert.severity) {
        AlertSeverity.informative => strings.alertNotificationTitleInformative,
        AlertSeverity.warning => strings.alertNotificationTitleWarning,
        AlertSeverity.critical => strings.alertNotificationTitleCritical,
      },
      body: strings.alertNotificationBody(
        alertTypeLabel(strings, alert.type),
        alert.deviceId,
      ),
      payload: _payload,
    );
  }
}
