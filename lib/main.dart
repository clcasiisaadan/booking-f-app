import 'dart:io' show Platform;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart'; 
import 'package:sarifle/views/adminProvider.dart' as admin_prov;
import 'package:sarifle/views/OnboardingScreen.dart';
import 'package:sarifle/views/splash_screen.dart';
import 'firebase_options.dart';
import 'package:sarifle/views/Login Screen.dart';
// Fadlan bedel ama hubi halka uu ka yimaado HomePage2-kaaga
import 'package:sarifle/views/Signup Screen.dart'; // ama halka uu ku yaal HomePage2

// Global navigator key
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// Flutter Local Notifications Plugin instance
final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

// Android Notification Channel oo leh sanqadh
const AndroidNotificationChannel channel = AndroidNotificationChannel(
  'high_importance_channel', // id
  'High Importance Notifications', // title
  description: 'This channel is used for important notifications.', // description
  importance: Importance.max,
  playSound: true,
);

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  debugPrint("Background notification: ${message.notification?.title}");
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  bool showHome = false; 

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    debugPrint("Firebase initialized successfully ✅");

    final prefs = await SharedPreferences.getInstance();
    showHome = prefs.getBool('showHome') ?? false;

    if (!kIsWeb && Platform.isAndroid) {
      FirebaseMessaging messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);
      await messaging.subscribeToTopic("macaamiisha");
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
      
      // Diyaarinta Channel-ka sanqadha ee Android
      await flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(channel);

      // Si Foreground-ka uu u ogolaado sanqadha ogeysiiska
      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      await FirebaseAppCheck.instance.activate(
        androidProvider: AndroidProvider.playIntegrity,
      );
    }
  } catch (e) {
    debugPrint("Firebase initialization error: $e");
  }

  runApp(
    ProviderScope(
      child: MyApp(showHome: showHome),
    ),
  );
}

class MyApp extends StatefulWidget {
  final bool showHome;
  const MyApp({super.key, required this.showHome});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();
    if (!kIsWeb && Platform.isAndroid) {
      // Bilowga Local Notifications initialization
      const AndroidInitializationSettings initializationSettingsAndroid =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      const InitializationSettings initializationSettings =
          InitializationSettings(android: initializationSettingsAndroid);

      flutterLocalNotificationsPlugin.initialize(initializationSettings);

      // Markuu app-ku furan yahay (Foreground) oo uu ogeysiis yimaado
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        RemoteNotification? notification = message.notification;
        AndroidNotification? android = message.notification?.android;

        if (notification != null && android != null) {
          flutterLocalNotificationsPlugin.show(
            notification.hashCode,
            notification.title,
            notification.body,
            NotificationDetails(
              android: AndroidNotificationDetails(
                channel.id,
                channel.name,
                channelDescription: channel.description,
                icon: android.smallIcon,
                playSound: true,
                importance: Importance.max,
                priority: Priority.high,
              ),
            ),
          );
        }
      });

      // Markuu user-ku gujiyo ogeysiiska
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        debugPrint("User-ku wuxuu gujiyay ogeysiiska: ${message.data}");
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'Sarifle App',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorSchemeSeed: const Color(0xFF8E3B6D),
        scaffoldBackgroundColor: const Color(0xFFF8F9FD),
      ),
      // Halkan waxaan ku kordhinay inuu app-ku hubiyo in user-ku login yahay iyo in kale
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(
                child: CircularProgressIndicator(color: Color(0xFF8E3B6D)),
              ),
            );
          }
          
          // Haddii uu user-ku horay u galay (Login yahay), toos ugu gudbi HomePage2
          if (snapshot.hasData) {
            return const LoginScreen(); // Ama bedel oo geli boggaaga Home-ka ah (Tusaale: HomePage2())
          }
          
          // Haddii uusan jirin, u gee bogga hore (SplashScreen ama Login/Signup)
          return widget.showHome ? const LoginScreen() : const SplashScreen();
        },
      ),
    );
  }
}