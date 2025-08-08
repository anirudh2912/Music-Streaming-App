import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:websonix/utils/notification_helper.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  bool _isLoading = true;
  bool _notificationsEnabled = true;
  final NotificationHelper _notificationHelper = NotificationHelper();

  @override
  void initState() {
    super.initState();
    _loadNotificationSettings();
  }

  Future<void> _loadNotificationSettings() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final enabled = await _notificationHelper.areNotificationsEnabled();
      setState(() {
        _notificationsEnabled = enabled;
      });
    } catch (e) {
      debugPrint('Error loading notification settings: $e');
      // Show error message to user
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to load notification settings')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _toggleNotifications(bool value) async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    try {
      await _notificationHelper.toggleNotifications(value);
      setState(() {
        _notificationsEnabled = value;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              value 
                ? 'Notifications enabled'
                : 'Notifications disabled',
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error toggling notifications: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to update notification settings')),
        );
      }
      // Revert the toggle on error
      setState(() {
        _notificationsEnabled = !value;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Settings'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                SwitchListTile(
                  title: const Text('Enable Notifications'),
                  subtitle: const Text('Receive app notifications and updates'),
                  value: _notificationsEnabled,
                  onChanged: _toggleNotifications,
                  secondary: const Icon(Icons.notifications),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: Text(
                    'You will receive notifications about new buzz sessions, messages, and other important updates.',
                    style: TextStyle(color: Colors.grey, fontSize: 14),
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.schedule),
                  title: const Text('Scheduled Notifications'),
                  subtitle: const Text('Daily reminders and updates'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _notificationsEnabled
                      ? () {
                          // Navigate to scheduled notifications settings
                          // This can be implemented in a future update
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Scheduled notifications settings coming soon!'),
                            ),
                          );
                        }
                      : null,
                  enabled: _notificationsEnabled,
                ),
                if (!_notificationsEnabled)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    child: Text(
                      'Enable notifications to access scheduled notification settings',
                      style: TextStyle(color: Colors.orange, fontSize: 14),
                    ),
                  ),
              ],
            ),
    );
  }
}
