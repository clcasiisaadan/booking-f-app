import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Signup - Sameynta isticmaalaha cusub
  Future<String?> signup(String email, String password, String name) async {
    try {
      UserCredential userCred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Kaydinta xogta: Waxaan xaqiijinaynaa in 'role' had iyo goor la keydiyo
      await _db.collection("users").doc(userCred.user!.uid).set({
        "name": name,
        "email": email,
        "role": "user", 
      });

      return null; 
    } catch (e) {
      return e.toString();
    }
  }

  // Login - Maareynta xogta Role-ka si nabad ah
  Future<Map<String, dynamic>?> login(String email, String password) async {
    try {
      UserCredential userCred = await _auth.signInWithEmailAndPassword(
          email: email, password: password);

      DocumentSnapshot userDoc = await _db
          .collection("users")
          .doc(userCred.user!.uid)
          .get();

      if (userDoc.exists) {
        // ✅ Waxaan u akhrinay xogta sidii Map si nabad ah
        final userData = userDoc.data() as Map<String, dynamic>?;

        return {
          "status": "success",
          "uid": userCred.user!.uid,
          // ✅ Hubinta 'role' si nabad ah: Haddii xogtu null tahay ama role la waayo, sii 'user'
          "role": (userData != null && userData.containsKey("role")) 
              ? userData["role"] 
              : "user", 
        };
      }
      return {"status": "Xogta isticmaalaha lagama helo Database-ka"};
    } catch (e) {
      return {"status": e.toString()};
    }
  }

  // Password Reset
  Future<String?> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  // Logout
  Future<void> logout() async {
    await _auth.signOut();
  }
}