import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;

      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  // 🔥 ANDROID CONFIG (Waa la saxay oo la waafajiyay google-services.json)
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBr65c4Q-Xl25I7oq_sNynv5zAJ4RWk2hA',
    appId: '1:804644282422:android:2241c914fa2ac562cbb897',
    messagingSenderId: '804644282422',
    projectId: 'sarifle-11095',
    storageBucket: 'sarifle-11095.firebasestorage.app',
  );

  // 🌐 WEB CONFIG
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyABlrc7V5C0bkqp10-qBqyFF5jiWyOwaFg',
    authDomain: 'sarifle-11095.firebaseapp.com',
    projectId: 'sarifle-11095',
    storageBucket: 'sarifle-11095.firebasestorage.app',
    messagingSenderId: '804644282422',
    appId: '1:804644282422:web:613434f718ec6b44cbb897',
    measurementId: 'G-V218X3GHVB',
  );
}