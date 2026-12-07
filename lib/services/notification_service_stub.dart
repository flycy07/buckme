// Notifications exist only in the web app added to the Home Screen.
// Everywhere else these calls do nothing.

Future<String> notificationPermission() async => 'unsupported';

Future<bool> requestNotifications() async => false;

Future<void> showBalanceNotification({
  required String title,
  required String body,
  String tag = 'buckme-saldo',
  bool force = false,
}) async {}
