import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    const AndroidInitializationSettings androidInit =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings settings =
        InitializationSettings(android: androidInit);

    await _notifications.initialize(settings);
  }

  static Future<void> showDriverNearNotification() async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'delivery_channel',
      'Delivery Notifications',
      importance: Importance.high,
      priority: Priority.high,
    );

    const NotificationDetails details =
        NotificationDetails(android: androidDetails);

    await _notifications.show(
      0,
      "🛵 Darawalku wuu soo dhaw yahay",
      "Fadlan diyaar garow, order-kaagu wuu imanayaa",
      details,
    );
  }
}
