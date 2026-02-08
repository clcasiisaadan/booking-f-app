import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// 1. Provider-kan wuxuu soo celinayaa true haddii qofku yahay admin
final isAdminProvider = StreamProvider<bool>((ref) {
  // Waxaan helnaa UID-ga qofka hadda login-ka ah
  final user = FirebaseAuth.instance.currentUser;

  // Haddii uusan qofna login ahayn, waa false
  if (user == null) {
    return Stream.value(false);
  }

  // Waxaan ka aqrinaynaa collection-ka 'users' meesha uu UID-gu ku jiro
  return FirebaseFirestore.instance
      .collection('users')
      .doc(user.uid)
      .snapshots()
      .map((snapshot) {
    // Waxaan hubinaa haddii field-ka 'role' uu yahay 'admin'
    final data = snapshot.data();
    return data != null && data['role'] == 'admin';
  });
});
