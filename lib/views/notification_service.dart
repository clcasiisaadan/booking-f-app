import 'dart:convert';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;

class NotificationService {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();

  Future<void> initNotification() async {
    // 1. Weydiiso fasax (Permission)
    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // 2. Subscribe u samee qof kasta topic-ga "all"
    await _messaging.subscribeToTopic("all");

    // 3. Setup-ka Local Notifications
    const androidSetup = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _localNotifications.initialize(
      const InitializationSettings(android: androidSetup),
    );

    // 4. Dhageyso fariimaha marka app-ku furan yahay (Foreground)
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      _showLocalNotification(message);
    });
  }

  void _showLocalNotification(RemoteMessage message) {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'high_importance_channel',
        'General Notifications',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
      ),
    );

    _localNotifications.show(
      message.hashCode,
      message.notification?.title,
      message.notification?.body,
      details,
    );
  }

  Future<void> sendNotificationToAll(String title, String body) async {
    // Furahaagii rasmiga ahaa ee aad soo qaadday
    const String serverKey = 'AIzaSyBr65c4Q-Xl25I7oq_sNynv5zAJ4RWk2hA'; 

    try {
      final response = await http.post(
        Uri.parse('https://fcm.googleapis.com/fcm/send'),
        headers: <String, String>{
          'Content-Type': 'application/json',
          'Authorization': 'key=$serverKey',
        },
        body: jsonEncode(<String, dynamic>{
          'notification': {
            'title': title,
            'body': body,
            'sound': 'default',
          },
          'priority': 'high',
          'to': '/topics/all',
        }),
      );

      if (response.statusCode == 200) {
        print("✅ Ogeysiisku si guul leh ayuu u baxay.");
      } else {
        print("❌ Khalad: ${response.statusCode} - ${response.body}");
        // Haddii aad hesho 401, waxay ka dhigan tahay in Legacy API uu weli "Disabled" yahay Firebase Console-ka
      }
    } catch (e) {
      print("⚠️ Error: $e");
    }
  }
}