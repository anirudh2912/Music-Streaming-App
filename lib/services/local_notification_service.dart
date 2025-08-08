import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import 'package:shared_preferences/shared_preferences.dart';

// Time helper class since we can't use the Time class directly
class NotificationTime {
  final int hour;
  final int minute;
  
  const NotificationTime(this.hour, this.minute);
}

class LocalNotificationService {
  static final LocalNotificationService _instance = LocalNotificationService._internal();
  factory LocalNotificationService() => _instance;
  LocalNotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();
  static const String _scheduledNotificationsKey = 'scheduled_notifications';

  // Pre-defined notification messages
  final List<String> _notificationMessages = [
    "🎵 Time to check out new buzz sessions!",
    "🔥 New matches are waiting for you!",
    "💬 Someone sent you a message!",
    "🌟 Don't miss out on trending buzz topics!",
    "👋 Welcome back! We missed you!"
  ];

  // Initialize the notification service
  Future<void> initialize() async {
    // Initialize time zones
    tz.initializeTimeZones();

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    
    final InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: DarwinInitializationSettings(),
    );

    await _notificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (details) {
        // Handle notification tap
      },
    );

    // Request notification permissions
    await _requestPermissions();
    
    // Schedule daily notifications
    await _scheduleDailyNotifications();
  }

  // Request notification permissions
  Future<bool> _requestPermissions() async {
    try {
      final bool? result = await _notificationsPlugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      
      log('Notification permission granted: $result');
      return result ?? false;
    } catch (e) {
      log('Error requesting notification permissions: $e');
      return false;
    }
  }

  // Schedule daily notifications at specific times
  Future<void> _scheduleDailyNotifications() async {
    // Cancel any existing scheduled notifications
    await _notificationsPlugin.cancelAll();

    // Schedule notifications at specific times (3 PM, 6 PM, 9 PM)
    final times = [
      const NotificationTime(15, 0),  // 3 PM
      const NotificationTime(18, 0),  // 6 PM
      const NotificationTime(21, 0),  // 9 PM
    ];

    for (int i = 0; i < times.length; i++) {
      try {
        final time = times[i];
        await _scheduleDailyNotification(
          id: i,
          title: 'Websonix Buzz',
          body: _notificationMessages[i % _notificationMessages.length],
          hour: time.hour,
          minute: time.minute,
        );
      } catch (e) {
        log('Error scheduling notification: $e');
      }
    }
  }

  // Schedule a daily notification at specific time
  Future<void> _scheduleDailyNotification({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
  }) async {
    try {
      final now = tz.TZDateTime.now(tz.local);
      var scheduledDate = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        hour,
        minute,
      );

      // If the time has already passed today, schedule for tomorrow
      if (scheduledDate.isBefore(now)) {
        scheduledDate = scheduledDate.add(const Duration(days: 1));
      }

      // For Android 12+ we need to handle exact alarms permission
      final androidInfo = await DeviceInfoPlugin().androidInfo;
      final sdkInt = androidInfo.version.sdkInt ?? 0;
      
      await _notificationsPlugin.zonedSchedule(
        id,
        title,
        body,
        scheduledDate,
        NotificationDetails(
          android: AndroidNotificationDetails(
            'daily_notification_channel',
            'Daily Notifications',
            channelDescription: 'Daily notification reminders',
            importance: Importance.max,
            priority: Priority.high,
            showWhen: false,
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        androidScheduleMode: sdkInt >= 31 ? AndroidScheduleMode.inexact : AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: 'daily_notification',
      );
    } catch (e, stackTrace) {
      log('Error scheduling daily notification: $e');
      log('Stack trace: $stackTrace');
      // Fallback to non-precise scheduling
      await _notificationsPlugin.zonedSchedule(
        id,
        title,
        body,
        tz.TZDateTime.now(tz.local).add(const Duration(seconds: 10)),
        NotificationDetails(
          android: AndroidNotificationDetails(
            'daily_notification_channel',
            'Daily Notifications',
            channelDescription: 'Daily notification reminders',
            importance: Importance.max,
            priority: Priority.high,
            showWhen: false,
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexact,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: 'daily_notification',
      );
    }
  }

  // Show a random notification
  Future<void> showRandomNotification() async {
    final random = DateTime.now().millisecondsSinceEpoch % _notificationMessages.length;
    await showNotification(
      id: 1000 + random, // Use a high ID to avoid conflicts
      title: 'Websonix Buzz',
      body: _notificationMessages[random],
    );
  }

  // Show a notification immediately
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    await _notificationsPlugin.show(
      id,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          'immediate_notification_channel',
          'Immediate Notifications',
          channelDescription: 'For instant notifications',
          importance: Importance.max,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      payload: payload,
    );
  }

  // Schedule a custom notification
  Future<void> scheduleCustomNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    String? payload,
  }) async {
    try {
      // For Android 12+ we need to handle exact alarms permission
      final androidInfo = await DeviceInfoPlugin().androidInfo;
      final sdkInt = androidInfo.version.sdkInt ?? 0;
      
      await _notificationsPlugin.zonedSchedule(
        id,
        title,
        body,
        tz.TZDateTime.from(scheduledDate, tz.local),
        NotificationDetails(
          android: AndroidNotificationDetails(
            'custom_notification_channel',
            'Custom Notifications',
            channelDescription: 'For custom scheduled notifications',
            importance: Importance.max,
            priority: Priority.high,
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        androidScheduleMode: sdkInt >= 31 ? AndroidScheduleMode.inexact : AndroidScheduleMode.exactAllowWhileIdle,
        payload: payload,
      );
    } catch (e, stackTrace) {
      log('Error scheduling custom notification: $e');
      log('Stack trace: $stackTrace');
      
      // Fallback to non-precise scheduling
      await _notificationsPlugin.zonedSchedule(
        id,
        title,
        body,
        tz.TZDateTime.now(tz.local).add(const Duration(seconds: 10)),
        NotificationDetails(
          android: AndroidNotificationDetails(
            'custom_notification_channel',
            'Custom Notifications',
            channelDescription: 'For custom scheduled notifications',
            importance: Importance.max,
            priority: Priority.high,
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexact,
        payload: payload,
      );
    }
  }

  // Cancel a specific notification by ID
  Future<void> cancelNotification(int id) async {
    await _notificationsPlugin.cancel(id);
  }

  // Cancel all notifications
  Future<void> cancelAllNotifications() async {
    await _notificationsPlugin.cancelAll();
  }
}
