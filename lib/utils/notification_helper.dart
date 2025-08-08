import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/local_notification_service.dart';

class NotificationHelper {
  static final NotificationHelper _instance = NotificationHelper._internal();
  factory NotificationHelper() => _instance;
  NotificationHelper._internal();

  final LocalNotificationService _notificationService = LocalNotificationService();
  static const String _notificationsEnabledKey = 'notifications_enabled';
  static const String _lastNotificationTimeKey = 'last_notification_time';

  // Initialize the notification service
  Future<void> initialize() async {
    await _notificationService.initialize();
    
    // Check if notifications are enabled (default to true)
    final prefs = await SharedPreferences.getInstance();
    final notificationsEnabled = prefs.getBool(_notificationsEnabledKey) ?? true;
    
    if (notificationsEnabled) {
      await _scheduleRandomNotifications();
    }
  }

  // Toggle notifications on/off
  Future<void> toggleNotifications(bool enable) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_notificationsEnabledKey, enable);
    
    if (enable) {
      await _scheduleRandomNotifications();
    } else {
      await _notificationService.cancelAllNotifications();
    }
  }

  // Check if notifications are enabled
  Future<bool> areNotificationsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_notificationsEnabledKey) ?? true;
  }

  // Schedule random notifications throughout the day
  Future<void> _scheduleRandomNotifications() async {
    // Cancel any existing notifications
    await _notificationService.cancelAllNotifications();
    
    // Schedule the standard daily notifications
    await _notificationService.initialize();
    
    // Schedule some random notifications
    await _scheduleRandomNotificationAfterDelay(
      minDelay: const Duration(hours: 6),  // First random notification after 6 hours
      maxDelay: const Duration(hours: 12), 
    );
    
    await _scheduleRandomNotificationAfterDelay(
      minDelay: const Duration(hours: 18),
      maxDelay: const Duration(hours: 36),
    );
  }

  // Schedule a single random notification after a random delay
  Future<void> _scheduleRandomNotificationAfterDelay({
    required Duration minDelay,
    required Duration maxDelay,
  }) async {
    final random = DateTime.now().millisecondsSinceEpoch;
    final delayInSeconds = minDelay.inSeconds +
        (random % (maxDelay.inSeconds - minDelay.inSeconds));
    
    final scheduledTime = DateTime.now().add(Duration(seconds: delayInSeconds));
    
    await _notificationService.scheduleCustomNotification(
      id: 2000 + (random % 1000), // Random ID between 2000-3000
      title: 'Websonix Buzz',
      body: _getRandomNotificationMessage(),
      scheduledDate: scheduledTime,
    );
    
    debugPrint('Scheduled random notification for $scheduledTime');
  }

  // Get a random notification message
  String _getRandomNotificationMessage() {
    final messages = [
      "🎵 New buzz sessions are live!",
      "🔥 Check out trending topics!",
      "💬 You have unread messages!",
      "🌟 Don't miss out on live buzz!",
      "👋 Your buzz session is ready!",
      "✨ Discover new connections!",
      "📢 Special buzz event starting soon!",
    ];
    
    return messages[DateTime.now().millisecond % messages.length];
  }

  // Show a test notification immediately
  Future<void> showTestNotification() async {
    await _notificationService.showRandomNotification();
  }
}
