// lib/services/notification_service.dart
import 'dart:ui' show Color;
import 'dart:typed_data';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Callback type for when user interacts with a notification (tap or action).
typedef OnNotificationTapped = void Function(int id);

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  /// Called when user taps on a notification or presses "STOP ALARM" action
  /// or swipes it away — used to stop alarm sound.
  OnNotificationTapped? onNotificationTapped;

  Future<void> init() async {
    if (_initialized) return;

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: false,
    );
    final settings = InitializationSettings(android: android, iOS: ios);
    await _plugin.initialize(
      settings,
      onDidReceiveNotificationResponse: _onNotificationResponse,
    );
    _initialized = true;
  }

  /// Handles ALL notification interactions — tap, action button press.
  /// This stops the alarm sound without closing the app.
  void _onNotificationResponse(NotificationResponse response) {
    final id = response.id ?? -1;
    onNotificationTapped?.call(id);
    // Also cancel the notification itself after interaction
    if (id >= 0) {
      _plugin.cancel(id);
    }
  }

  /// Show a notification with a unique [id] per alarm type.
  ///
  /// - autoCancel: true → tapping dismisses it and triggers callback
  /// - "STOP ALARM" action button → pressing it triggers callback  
  /// - NOT ongoing → user can swipe to dismiss
  Future<void> showAlarm({
    required int id,
    required String title,
    required String body,
    bool isCritical = false,
  }) async {
    await init();
    final androidDetails = AndroidNotificationDetails(
      'incubator_alarms',
      'Incubator Alarms',
      channelDescription: 'Critical alerts from the baby incubator monitor',
      importance: Importance.max,
      priority: Priority.high,
      ongoing: false,
      autoCancel: true,
      playSound: false,
      enableVibration: true,
      vibrationPattern: isCritical
          ? Int64List.fromList([0, 300, 200, 300, 200, 300])
          : Int64List.fromList([0, 200, 100, 200]),
      color: isCritical
          ? const Color(0xFFFF3B30)
          : const Color(0xFFFF9500),
      // Action button so user can stop alarm from notification shade
      actions: <AndroidNotificationAction>[
        AndroidNotificationAction(
          'stop_alarm_$id',
          '✅ DISMISS',
          cancelNotification: true,
          showsUserInterface: false,
        ),
      ],
    );
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: false,
    );
    final details =
        NotificationDetails(android: androidDetails, iOS: iosDetails);
    await _plugin.show(id, title, body, details);
  }

  /// Check which notifications are currently active/showing.
  /// Used to detect when user swiped away notifications.
  Future<List<ActiveNotification>> getActiveNotifications() async {
    await init();
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      return await android.getActiveNotifications() ?? [];
    }
    return [];
  }

  /// Cancel a specific notification by ID (when alarm clears).
  Future<void> cancel(int id) async {
    await _plugin.cancel(id);
  }

  Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }
}
