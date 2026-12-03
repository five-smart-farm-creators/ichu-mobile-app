import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Owns the single notification plugin, whose tap handler is shared by every feature.
final class LocalNotificationPlatform {
  LocalNotificationPlatform({required this._plugin});

  final FlutterLocalNotificationsPlugin _plugin;
  final _taps = StreamController<String?>.broadcast();
  Future<void>? _initialization;

  /// Payloads of tapped notifications, so each feature handles only its own.
  Stream<String?> get taps => _taps.stream;

  /// Prepares the plugin and asks for permission; calls after the first are no-ops.
  Future<void> initialize() => _initialization ??= _initializePlugin();

  Future<void> show({
    required String key,
    required String channelId,
    required String channelName,
    required String title,
    required String body,
    required String payload,
  }) async {
    await initialize();
    await _plugin.show(
      // The plugin expects a 32-bit ID; masking keeps the hash non-negative.
      id: key.hashCode & 0x7fffffff,
      title: title,
      body: body,
      payload: payload,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }

  Future<void> _initializePlugin() async {
    // The Darwin defaults request iOS alert and sound permission here, at first use.
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(requestBadgePermission: false),
      ),
      onDidReceiveNotificationResponse: (response) =>
          _taps.add(response.payload),
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
  }
}
