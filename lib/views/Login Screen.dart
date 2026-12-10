import 'dart:convert';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import 'package:sarifle/constants/themes.dart';
import 'package:sarifle/views/adminProvider.dart' hide kPrimaryColor;
import 'package:sarifle/views/Signup Screen.dart';

const Color kAdminPrimaryColor = Color(0xFF2E7D32);
const Color kAdminSecondaryColor = Color(0xFF1B5E20);

const String kWhatsAppCloudPhoneNumberId = "";
const String kWhatsAppCloudAccessToken = "";

final currentAdminStadiumProvider = StateProvider<String?>((ref) => null);

String _generateWhatsAppOtpCode() {
  final random = Random.secure();
  final code = 100000 + random.nextInt(900000);
  return code.toString();
}

String _normalizeWhatsAppPhone(String rawPhone) {
  final digitsOnly = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
  if (digitsOnly.isEmpty) return '';
  if (digitsOnly.startsWith('252')) return digitsOnly;
  if (digitsOnly.startsWith('0')) return '252${digitsOnly.substring(1)}';
  return '252$digitsOnly';
}

Future<bool> _sendWhatsAppOtp(
  BuildContext context, {
  required String phoneNumber,
  required String otpCode,
}) async {
  final normalizedPhone = _normalizeWhatsAppPhone(phoneNumber);
  if (normalizedPhone.length < 9) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Fadlan geli number WhatsApp ah oo sax ah."),
        backgroundColor: Colors.redAccent,
      ),
    );
    return false;
  }

  final messageText =
      "Garoon Plus: Koodkaaga xaqiijinta WhatsApp OTP waa: $otpCode";

  try {
    await FirebaseFirestore.instance.collection('whatsapp_otps').add({
      'phone': '+$normalizedPhone',
      'otp': otpCode,
      'verified': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  } catch (_) {}

  if (kWhatsAppCloudPhoneNumberId.isNotEmpty &&
      kWhatsAppCloudAccessToken.isNotEmpty) {
    try {
      final url = Uri.parse(
        "https://graph.facebook.com/v20.0/$kWhatsAppCloudPhoneNumberId/messages",
      );
      final response = await http.post(
        url,
        headers: {
          'Authorization': 'Bearer $kWhatsAppCloudAccessToken',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'messaging_product': 'whatsapp',
          'to': normalizedPhone,
          'type': 'text',
          'text': {'body': messageText},
        }),
      );
      if (response.statusCode >= 200 && response.statusCode < 300) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("WhatsApp OTP waa loo diray +$normalizedPhone"),
              backgroundColor: kAdminPrimaryColor,
            ),
          );
        }
        return true;
      }
    } catch (_) {}
  }

  final encodedMessage = Uri.encodeComponent(messageText);
  final whatsappUri =
      Uri.parse("https://wa.me/$normalizedPhone?text=$encodedMessage");

  try {
    if (await canLaunchUrl(whatsappUri)) {
      await launchUrl(whatsappUri, mode: LaunchMode.externalApplication);
      return true;
    }
  } catch (_) {}

  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("WhatsApp OTP Code: $otpCode (+$normalizedPhone)"),
        backgroundColor: kAdminPrimaryColor,
      ),
    );
  }
  return true;
}

Future<bool> _verifyWhatsAppOtpDialog(
  BuildContext context, {
  required String phoneNumber,
  required String expectedOtp,
}) async {
  final normalizedPhone = _normalizeWhatsAppPhone(phoneNumber);
  final otpControllers = List.generate(6, (_) => TextEditingController());
  final focusNodes = List.generate(6, (_) => FocusNode());
  String currentExpectedOtp = expectedOtp;
  bool isResending = false;

  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          String enteredOtp() =>
              otpControllers.map((c) => c.text.trim()).join();

          return Scaffold(
            backgroundColor: kAdminPrimaryColor,
            body: SafeArea(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new,
                          color: Colors.white),
                      onPressed: () => Navigator.pop(dialogContext, false),
                    ),
                    const Gap(24),
                    const Center(
                      child: Text(
                        "Security Verification",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const Gap(10),
                    Center(
                      child: Text(
                        "Fadlan geli 6-ta digit ee WhatsApp OTP-ga ee loo diray +$normalizedPhone",
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const Gap(28),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(6, (index) {
                        return SizedBox(
                          width: 46,
                          height: 54,
                          child: TextField(
                            controller: otpControllers[index],
                            focusNode: focusNodes[index],
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.center,
                            maxLength: 1,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                            decoration: InputDecoration(
                              counterText: "",
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                    color: Colors.white54, width: 1.5),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                    color: Colors.white, width: 2),
                              ),
                            ),
                            onChanged: (value) {
                              if (value.isNotEmpty && index < 5) {
                                focusNodes[index + 1].requestFocus();
                              } else if (value.isEmpty && index > 0) {
                                focusNodes[index - 1].requestFocus();
                              }
                            },
                          ),
                        );
                      }),
                    ),
                    const Gap(28),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: kAdminPrimaryColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(26),
                          ),
                        ),
                        onPressed: () async {
                          final code = enteredOtp();
                          if (code.length < 6) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Fadlan dhammaystir 6-da digit."),
                                backgroundColor: Colors.redAccent,
                              ),
                            );
                            return;
                          }
                          if (code == currentExpectedOtp) {
                            try {
                              final snap = await FirebaseFirestore.instance
                                  .collection('whatsapp_otps')
                                  .where('phone', isEqualTo: '+$normalizedPhone')
                                  .where('otp', isEqualTo: code)
                                  .get();
                              for (final d in snap.docs) {
                                await d.reference.update({'verified': true});
                              }
                            } catch (_) {}
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                    "WhatsApp OTP code-ka aad gelisay waa khalad!"),
                                backgroundColor: Colors.redAccent,
                              ),
                            );
                          }
                        },
                        child: const Text(
                          "VERIFY & SIGN UP",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                    const Gap(16),
                    Center(
                      child: TextButton(
                        onPressed: isResending
                            ? null
                            : () async {
                                setDialogState(() => isResending = true);
                                final newCode = _generateWhatsAppOtpCode();
                                currentExpectedOtp = newCode;
                                await _sendWhatsAppOtp(
                                  context,
                                  phoneNumber: '+$normalizedPhone',
                                  otpCode: newCode,
                                );
                                if (context.mounted) {
                                  setDialogState(() => isResending = false);
                                }
                              },
                        child: Text(
                          isResending
                              ? "Waa la dirayaa..."
                              : "Dib u dir WhatsApp OTP",
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );

  for (final c in otpControllers) {
    c.dispose();
  }
  for (final f in focusNodes) {
    f.dispose();
  }

  return result ?? false;
}

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final TextEditingController email = TextEditingController();
  final TextEditingController password = TextEditingController();
  bool loading = false;
  bool obscurePassword = true;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<void> _handleLogin() async {
    String inputVal = email.text.trim();
    String inputPass = password.text.trim();

    if (inputVal.isEmpty || inputPass.isEmpty) {
      _showError("Fadlan geli xogta oo dhan");
      return;
    }
    setState(() => loading = true);

    try {
      if (inputVal.toLowerCase() == "clcassiis@gmail.com") {
        await _auth.signInWithEmailAndPassword(
          email: inputVal,
          password: inputPass,
        );
        ref.read(isAdminProvider.notifier).state = true;

        try {
          await FirebaseMessaging.instance.unsubscribeFromTopic("macaamiisha");
        } catch (_) {}

        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const HomePage2()),
          (r) => false,
        );
        return;
      }

      final querySnapshot = await FirebaseFirestore.instance
          .collection('stadium_admins')
          .get();

      bool foundAdmin = false;
      Map<String, dynamic>? matchedAdminData;

      for (var doc in querySnapshot.docs) {
        final data = doc.data();

        String dbUser = (data['username'] ?? '').toString().trim();
        String dbPass = (data['password'] ?? '').toString().trim();

        bool isUserMatch =
            (dbUser.isNotEmpty && dbUser.toLowerCase() == inputVal.toLowerCase()) ||
                (doc.id.toLowerCase() == inputVal.toLowerCase());

        bool isPassMatch = (dbPass.isNotEmpty && dbPass == inputPass);

        if (isUserMatch && isPassMatch) {
          foundAdmin = true;
          matchedAdminData = data;
          break;
        }
      }

      if (foundAdmin && matchedAdminData != null) {
        ref.read(isAdminProvider.notifier).state = true;

        String stadiumName = matchedAdminData['stadiumName'] ??
            matchedAdminData['username'] ??
            'Admin Garoon';
        ref.read(currentAdminStadiumProvider.notifier).state = stadiumName;

        try {
          await FirebaseMessaging.instance.unsubscribeFromTopic("macaamiisha");

          String sanitizedStadium =
              stadiumName.toLowerCase().replaceAll(RegExp(r'\s+'), '_');
          await FirebaseMessaging.instance
              .subscribeToTopic("stadium_$sanitizedStadium");
          debugPrint(
              "Admin-ku wuxuu ku biiray topic-ga: stadium_$sanitizedStadium");
        } catch (e) {
          debugPrint("Error subscribing to admin topic: $e");
        }

        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const ManageProductsPage2()),
          (r) => false,
        );
        return;
      }

      try {
        await _auth.signInWithEmailAndPassword(
          email: inputVal,
          password: inputPass,
        );
        ref.read(isAdminProvider.notifier).state = false;

        try {
          await FirebaseMessaging.instance.subscribeToTopic("macaamiisha");
        } catch (_) {}

        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const HomePage2()),
          (r) => false,
        );
        return;
      } catch (_) {
        _showError("Username ama Password-ka waa qaldan yihiin!");
      }
    } on FirebaseAuthException catch (e) {
      _showError(e.message ?? "Khalad ayaa dhacday");
    } catch (e) {
      _showError("Khalad ayaa dhacay: $e");
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: Colors.redAccent,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kAdminPrimaryColor,
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 250,
              width: double.infinity,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ClipPath(
                      clipper: _WaveHeaderClipper(),
                      child: Image.asset(
                        "assets/products/players.jpg",
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                kAdminSecondaryColor,
                                kAdminPrimaryColor
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: ClipPath(
                      clipper: _WaveHeaderClipper(),
                      child: Container(
                        color: Colors.black.withOpacity(0.3),
                      ),
                    ),
                  ),
                  const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(height: 6),
                        Text(
                          "WELCOME GAROON PLUS",
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: 2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(30),
                    topRight: Radius.circular(30),
                  ),
                ),
                child: SingleChildScrollView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const Text(
                        "GAROON PLUS!",
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        "Balanso Garoon adiga oo joga xaafadaada ama goobtaada shaqo",
                        style: TextStyle(
                          color: Colors.black54,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w500,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 30),
                      _buildLightField(
                        controller: email,
                        label: "Enter your name",
                        hint: "Username ama Email",
                        icon: Icons.person_outline,
                      ),
                      const SizedBox(height: 16),
                      _buildLightField(
                        controller: password,
                        label: "Enter your password",
                        hint: "Password",
                        icon: Icons.lock_outline,
                        isPassword: true,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              SizedBox(
                                height: 20,
                                width: 20,
                                child: Checkbox(
                                  value: false,
                                  onChanged: (val) {},
                                  shape: const CircleBorder(),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Text("Remember me",
                                  style: TextStyle(
                                      color: Colors.grey, fontSize: 13)),
                            ],
                          ),
                          const Text(
                            "Forget password?",
                            style: TextStyle(
                                color: kAdminPrimaryColor,
                                fontSize: 13,
                                fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                      const SizedBox(height: 25),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(
                                color: kAdminPrimaryColor, width: 1.5),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(25)),
                          ),
                          onPressed: loading ? null : _handleLogin,
                          child: loading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2))
                              : const Text("Login",
                                  style: TextStyle(
                                      color: kAdminPrimaryColor,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16)),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text("New user? ",
                              style:
                                  TextStyle(color: Colors.grey, fontSize: 13)),
                          GestureDetector(
                            onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) =>
                                        const SignupScreen())),
                            child: const Text(
                              "Sign Up",
                              style: TextStyle(
                                  color: kAdminPrimaryColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLightField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    bool isPassword = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 12, bottom: 6),
          child: Text(
            label,
            style: const TextStyle(
              color: kAdminPrimaryColor,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
        TextField(
          controller: controller,
          obscureText: isPassword ? obscurePassword : false,
          cursorColor: kAdminPrimaryColor,
          style: const TextStyle(color: Colors.black87, fontSize: 15),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Colors.black38, fontSize: 14),
            prefixIcon: Icon(icon, color: kAdminPrimaryColor, size: 20),
            filled: true,
            fillColor: const Color(0xFFF7F8FA),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(25),
              borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(25),
              borderSide:
                  const BorderSide(color: kAdminPrimaryColor, width: 1.5),
            ),
            suffixIcon: isPassword
                ? IconButton(
                    icon: Icon(
                      obscurePassword ? Icons.visibility_off : Icons.visibility,
                      color: Colors.grey,
                      size: 20,
                    ),
                    onPressed: () =>
                        setState(() => obscurePassword = !obscurePassword),
                  )
                : null,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          ),
        ),
      ],
    );
  }
}

class _WaveHeaderClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    Path path = Path();
    path.lineTo(0, size.height - 50);
    path.quadraticBezierTo(size.width * 0.25, size.height, size.width * 0.5,
        size.height - 30);
    path.quadraticBezierTo(size.width * 0.75, size.height - 60, size.width,
        size.height - 15);
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

class BookingHistoryScreen extends StatelessWidget {
  const BookingHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return Scaffold(
        backgroundColor: const Color(0xFFF9F9F9),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock_outline, size: 60, color: Colors.grey),
              const Gap(15),
              const Text(
                "Fadlan soo gal (Login) si aad u aragto booking-yadaada.",
                style: TextStyle(color: Colors.grey, fontSize: 15),
              ),
              const Gap(20),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: kAdminPrimaryColor,
                ),
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (context) => const LoginScreen()),
                  );
                },
                child: const Text(
                  "Hada Soo Gal (Login)",
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final userEmail = user.email?.toLowerCase().trim() ?? '';
    final userUid = user.uid.trim();
    final userName = user.displayName?.toLowerCase().trim() ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text("Taariikhda Bookings-ka"),
        backgroundColor: kAdminPrimaryColor,
      ),
      backgroundColor: const Color(0xFFF9F9F9),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('bookings').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.sports_soccer, size: 60, color: Colors.grey),
                  const Gap(10),
                  const Text(
                    "Weli ma aanad qabsanin wax garoon ah.",
                    style: TextStyle(color: Colors.grey, fontSize: 15),
                  ),
                  const Gap(5),
                  Text(
                    "Email-kaaga: $userEmail",
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
            );
          }

          final allDocs = snapshot.data!.docs;

          final docs = allDocs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;

            final docEmail =
                data['userEmail']?.toString().toLowerCase().trim() ??
                    data['email']?.toString().toLowerCase().trim() ??
                    data['customerEmail']?.toString().toLowerCase().trim() ??
                    '';

            final docUserId = data['userId']?.toString().trim() ??
                data['uid']?.toString().trim() ??
                data['user_id']?.toString().trim() ??
                '';

            final docUserName =
                data['userName']?.toString().toLowerCase().trim() ??
                    data['customerName']?.toString().toLowerCase().trim() ??
                    '';

            bool isMatchByEmail = userEmail.isNotEmpty && docEmail == userEmail;
            bool isMatchByUid = userUid.isNotEmpty && docUserId == userUid;
            bool isMatchByName = userName.isNotEmpty &&
                docUserName.isNotEmpty &&
                docUserName == userName;

            return isMatchByEmail || isMatchByUid || isMatchByName;
          }).toList();

          if (docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.sports_soccer, size: 60, color: Colors.grey),
                  const Gap(10),
                  const Text(
                    "Weli ma aanad qabsanin wax garoon ah.",
                    style: TextStyle(color: Colors.grey, fontSize: 15),
                  ),
                  const Gap(5),
                  Text(
                    "Email-kaaga: $userEmail",
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                margin: const EdgeInsets.all(15),
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: kAdminPrimaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: kAdminPrimaryColor.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.bookmark_added, color: kAdminPrimaryColor),
                    const Gap(12),
                    Text(
                      "Tirada Bookings-kaaga: ${docs.length}",
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: kAdminPrimaryColor,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data() as Map<String, dynamic>;

                    final stadiumName = data['stadiumName'] ??
                        data['productName'] ??
                        data['name'] ??
                        'Garoonka la qabsaday';
                    final bookingDate = data['date'] ??
                        data['bookingDate'] ??
                        'Taariikh ma leh';

                    final rawTime =
                        data['timeSlot'] ?? data['slot'] ?? data['time'];
                    final bookingTime = (rawTime != null &&
                            rawTime.toString() != 'null' &&
                            rawTime.toString().isNotEmpty)
                        ? rawTime.toString()
                        : 'Waqti ma leh';

                    final totalPrice = data['price'] ??
                        data['totalPrice'] ??
                        data['amount'] ??
                        '0';
                    final status = data['status'] ?? 'Online Booked';

                    return Container(
                      margin: const EdgeInsets.only(bottom: 15),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(15),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    stadiumName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: kAdminPrimaryColor,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.green.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    "Sh.So $totalPrice",
                                    style: const TextStyle(
                                      color: Colors.green,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 20),
                            Row(
                              children: [
                                const Icon(Icons.calendar_today_outlined,
                                    size: 16, color: Colors.grey),
                                const Gap(8),
                                Text("Taariikhda: $bookingDate",
                                    style: const TextStyle(fontSize: 13)),
                              ],
                            ),
                            const Gap(6),
                            Row(
                              children: [
                                const Icon(Icons.access_time,
                                    size: 16, color: Colors.grey),
                                const Gap(8),
                                Text("Waqtiga: $bookingTime",
                                    style: const TextStyle(fontSize: 13)),
                              ],
                            ),
                            const Gap(10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: status
                                            .toString()
                                            .toLowerCase()
                                            .contains('offline')
                                        ? Colors.orange.withOpacity(0.1)
                                        : Colors.blue.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    status.toString(),
                                    style: TextStyle(
                                      color: status
                                              .toString()
                                              .toLowerCase()
                                              .contains('offline')
                                          ? Colors.orange
                                          : Colors.blue,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                      foregroundColor: Colors.red),
                                  icon: const Icon(Icons.delete_outline,
                                      size: 18),
                                  label: const Text("Tirtir"),
                                  onPressed: () async {
                                    await FirebaseFirestore.instance
                                        .collection('bookings')
                                        .doc(doc.id)
                                        .delete();
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class ManageProductsPage2 extends ConsumerStatefulWidget {
  const ManageProductsPage2({super.key});

  @override
  ConsumerState<ManageProductsPage2> createState() =>
      _ManageProductsPage2State();
}

class _ManageProductsPage2State extends ConsumerState<ManageProductsPage2> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";
  String _selectedFilter = 'Dhamaan (All)';

  DateTime? _customStartDate;
  DateTime? _customEndDate;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _pickDateRange(BuildContext context) async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2023),
      lastDate: DateTime(2030),
      initialDateRange: _customStartDate != null && _customEndDate != null
          ? DateTimeRange(start: _customStartDate!, end: _customEndDate!)
          : DateTimeRange(start: DateTime.now(), end: DateTime.now()),
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            primaryColor: kAdminPrimaryColor,
            colorScheme: const ColorScheme.light(primary: kAdminPrimaryColor),
            buttonTheme:
                const ButtonThemeData(textTheme: ButtonTextTheme.primary),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _customStartDate = picked.start;
        _customEndDate = picked.end;
        _selectedFilter = 'Custom';
      });
    }
  }

  void _showOfflineBookingDialog(BuildContext context, String adminStadium) {
    final TextEditingController nameController = TextEditingController();
    final TextEditingController phoneController = TextEditingController();
    final TextEditingController priceController = TextEditingController();

    String selectedDate = DateTime.now().toString().split(' ')[0];
    String? selectedTimeSlot;
    final availableSlots = [];

    FirebaseFirestore.instance.collection('products').get().then((snapshot) {
      for (var doc in snapshot.docs) {
        final data = doc.data();
        final sName = (data['stadiumName'] ?? data['name'] ?? '')
            .toString()
            .trim()
            .toLowerCase();
        if (sName == adminStadium.toLowerCase()) {
          if (priceController.text.isEmpty) {
            priceController.text = (data['price'] ?? 0).toString();
          }
          if (data['availableTimes'] is List) {
            availableSlots.clear();
            availableSlots.addAll(
                (data['availableTimes'] as List).map((e) => e.toString()));
            if (availableSlots.isNotEmpty && selectedTimeSlot == null) {
              selectedTimeSlot = availableSlots[0];
            }
          }
          break;
        }
      }
    });

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24)),
              title: const Row(
                children: [
                  Icon(Icons.bookmark_add, color: kAdminPrimaryColor),
                  SizedBox(width: 8),
                  Text("Booking Offline ah",
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
              content: SizedBox(
                width: MediaQuery.of(context).size.width * 0.88,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: nameController,
                        decoration: InputDecoration(
                          labelText: "Magaca Macmiilka",
                          prefixIcon: const Icon(Icons.person),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: "Taleefanka",
                          prefixIcon: const Icon(Icons.phone),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: priceController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: "Qiimaha (Sh.So)",
                          prefixIcon: const Icon(Icons.money),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 14),
                      InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: DateTime.now(),
                            firstDate: DateTime(2023),
                            lastDate: DateTime(2030),
                          );
                          if (picked != null) {
                            setStateDialog(() {
                              selectedDate = picked.toString().split(' ')[0];
                            });
                          }
                        },
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: "Taariikhda",
                            prefixIcon: const Icon(Icons.calendar_today),
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          child: Text(selectedDate,
                              style: const TextStyle(fontSize: 15)),
                        ),
                      ),
                      const SizedBox(height: 14),
                      availableSlots.isNotEmpty
                          ? DropdownButtonFormField<String>(
                              value: selectedTimeSlot,
                              decoration: InputDecoration(
                                labelText: "Waqtiga (Time Slot)",
                                prefixIcon: const Icon(Icons.access_time),
                                border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12)),
                              ),
                              items: availableSlots
                                  .map((slot) => DropdownMenuItem<String>(
                                      value: slot.toString(),
                                      child: Text(slot.toString())))
                                  .toList(),
                              onChanged: (val) {
                                setStateDialog(() => selectedTimeSlot = val);
                              },
                            )
                          : TextField(
                              decoration: InputDecoration(
                                labelText:
                                    "Waqtiga (t.o. 08:00 AM - 10:00 PM)",
                                prefixIcon: const Icon(Icons.access_time),
                                border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12)),
                              ),
                              onChanged: (val) => selectedTimeSlot = val,
                            ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child:
                      const Text("Jooji", style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kAdminPrimaryColor,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () async {
                    if (nameController.text.isNotEmpty &&
                        selectedTimeSlot != null) {
                      await FirebaseFirestore.instance
                          .collection('bookings')
                          .add({
                        'userName': nameController.text.trim(),
                        'customerName': nameController.text.trim(),
                        'phone': phoneController.text.trim(),
                        'stadiumName': adminStadium,
                        'productName': adminStadium,
                        'name': adminStadium,
                        'date': selectedDate,
                        'timeSlot': selectedTimeSlot,
                        'slot': selectedTimeSlot,
                        'price': double.tryParse(priceController.text) ?? 0.0,
                        'createdAt': FieldValue.serverTimestamp(),
                        'status': 'offline',
                      });

                      final productSnapshot = await FirebaseFirestore.instance
                          .collection('products')
                          .get();

                      for (var doc in productSnapshot.docs) {
                        final data = doc.data();
                        final sName = (data['stadiumName'] ?? data['name'] ?? '')
                            .toString()
                            .trim()
                            .toLowerCase();
                        if (sName == adminStadium.toLowerCase()) {
                          String slotKey = "$selectedDate-$selectedTimeSlot";
                          await FirebaseFirestore.instance
                              .collection('products')
                              .doc(doc.id)
                              .collection('bookedSlots')
                              .doc(slotKey)
                              .set({
                            'slotKey': slotKey,
                            'date': selectedDate,
                            'slot': selectedTimeSlot,
                            'bookedAt': FieldValue.serverTimestamp(),
                          });
                          break;
                        }
                      }

                      if (context.mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                                "Booking-kii offline-ka ahaa waa la diiwaangeliyey!"),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("Fadlan buuxi magaca iyo waqtiga!"),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                  child: const Text("Keydi Booking",
                      style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showProductDialog(BuildContext context, String defaultStadiumName,
      {DocumentSnapshot? existingDoc}) async {
    final bool isEditing = existingDoc != null;
    final data =
        isEditing ? existingDoc.data() as Map<String, dynamic> : null;

    String fixedStadiumName = defaultStadiumName;
    String fixedCity = "Hargeisa";
    String fixedArea = "Jigjiga Yar";
    String fixedCategory = "Football";
    String fixedPhone = "";
    String fixedWhatsApp = "";

    final adminQuery =
        await FirebaseFirestore.instance.collection('stadium_admins').get();

    for (var doc in adminQuery.docs) {
      final adData = doc.data();
      String sName =
          (adData['stadiumName'] ?? adData['username'] ?? '').toString().trim();
      if (sName.toLowerCase() == defaultStadiumName.toLowerCase()) {
        fixedCity = adData['city'] ?? fixedCity;
        fixedArea = adData['neighborhood'] ?? adData['area'] ?? fixedArea;
        fixedCategory = adData['category'] ?? "Football";
        fixedPhone = adData['phone'] ?? adData['phoneNumber'] ?? "";
        fixedWhatsApp = adData['whatsapp'] ?? adData['whatsApp'] ?? "";
        break;
      }
    }

    if (isEditing && data != null) {
      fixedStadiumName = data['name'] ?? defaultStadiumName;
      fixedCity = data['city'] ?? fixedCity;
      fixedArea = data['area'] ?? fixedArea;
      fixedCategory = data['category'] ?? fixedCategory;
      fixedPhone = data['phone'] ?? data['phoneNumber'] ?? fixedPhone;
      fixedWhatsApp = data['whatsapp'] ?? data['whatsApp'] ?? fixedWhatsApp;
    }

    final TextEditingController priceController = TextEditingController(
        text: isEditing ? (data?['price']?.toString() ?? '') : '');
    final TextEditingController imageController = TextEditingController(
        text: isEditing ? (data?['image'] ?? data?['imageUrl'] ?? '') : '');
    final TextEditingController phoneController =
        TextEditingController(text: fixedPhone);
    final TextEditingController whatsAppController =
        TextEditingController(text: fixedWhatsApp);

    final timeSlotsControllers = [];

    if (isEditing && data?['availableTimes'] != null) {
      var existingTimes = data!['availableTimes'];
      if (existingTimes is List) {
        for (var t in existingTimes) {
          var parts = t.toString().split('-');
          timeSlotsControllers.add(<String, TextEditingController>{
            'start': TextEditingController(
                text: parts.isNotEmpty ? parts[0].trim() : "08:00 AM"),
            'end': TextEditingController(
                text: parts.length > 1 ? parts[1].trim() : "10:00 PM"),
          });
        }
      }
    }

    if (timeSlotsControllers.isEmpty) {
      timeSlotsControllers.add(<String, TextEditingController>{
        'start': TextEditingController(text: "08:00 AM"),
        'end': TextEditingController(text: "10:00 PM"),
      });
    }

    final TextEditingController stadiumNameController =
        TextEditingController(text: fixedStadiumName);
    final TextEditingController cityController =
        TextEditingController(text: fixedCity);
    final TextEditingController areaController =
        TextEditingController(text: fixedArea);
    final TextEditingController categoryController =
        TextEditingController(text: fixedCategory);

    if (!context.mounted) return;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24)),
              title: Row(
                children: [
                  const Icon(Icons.sports_soccer, color: kAdminPrimaryColor),
                  const SizedBox(width: 8),
                  Text(
                      isEditing
                          ? "Wax ka beddel Garoonka"
                          : "Ku dar Garoon Cusub",
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
              content: SizedBox(
                width: MediaQuery.of(context).size.width * 0.88,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: stadiumNameController,
                        enabled: false,
                        decoration: InputDecoration(
                          labelText: "Magaca Garoonka",
                          prefixIcon: const Icon(Icons.stadium),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12)),
                          filled: true,
                          fillColor: Colors.grey.shade100,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: cityController,
                        readOnly: true,
                        enabled: false,
                        decoration: InputDecoration(
                          labelText: "Magaalada (City)",
                          prefixIcon: const Icon(Icons.location_city),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12)),
                          filled: true,
                          fillColor: Colors.grey.shade200,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: areaController,
                        readOnly: true,
                        enabled: false,
                        decoration: InputDecoration(
                          labelText: "Xaafada (Neighborhood)",
                          prefixIcon: const Icon(Icons.map),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12)),
                          filled: true,
                          fillColor: Colors.grey.shade200,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: categoryController,
                        readOnly: true,
                        enabled: false,
                        decoration: InputDecoration(
                          labelText: "Category",
                          prefixIcon: const Icon(Icons.category),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12)),
                          filled: true,
                          fillColor: Colors.grey.shade200,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: "Number-ka Taleefanka",
                          prefixIcon: const Icon(Icons.phone),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: whatsAppController,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: "Number-ka WhatsApp-ka",
                          prefixIcon: const Icon(Icons.chat),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: priceController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: "Qiimaha (Sh.So)",
                          prefixIcon: const Icon(Icons.money),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: imageController,
                        decoration: InputDecoration(
                          labelText: "Sawirka (Image URL)",
                          prefixIcon: const Icon(Icons.image),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text("Waqtiyada Bannaanka (Slots):",
                              style: TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 13)),
                          TextButton.icon(
                            onPressed: () {
                              setStateDialog(() {
                                timeSlotsControllers
                                    .add(<String, TextEditingController>{
                                  'start': TextEditingController(text: "04:00 PM"),
                                  'end': TextEditingController(text: "06:00 PM"),
                                });
                              });
                            },
                            icon: const Icon(Icons.add, size: 16),
                            label: const Text("Ku dar Waqti",
                                style: TextStyle(fontSize: 12)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      for (int index = 0;
                          index < timeSlotsControllers.length;
                          index++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: (timeSlotsControllers[index]
                                          as Map<String,
                                              TextEditingController>)['start'],
                                  style: const TextStyle(fontSize: 13),
                                  decoration: InputDecoration(
                                    labelText: "Start #${index + 1}",
                                    border: OutlineInputBorder(
                                        borderRadius:
                                            BorderRadius.circular(10)),
                                    contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 10),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: TextField(
                                  controller: (timeSlotsControllers[index]
                                          as Map<String,
                                              TextEditingController>)['end'],
                                  style: const TextStyle(fontSize: 13),
                                  decoration: InputDecoration(
                                    labelText: "End #${index + 1}",
                                    border: OutlineInputBorder(
                                        borderRadius:
                                            BorderRadius.circular(10)),
                                    contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 10),
                                  ),
                                ),
                              ),
                              if (timeSlotsControllers.length > 1)
                                IconButton(
                                  constraints: const BoxConstraints(),
                                  padding: const EdgeInsets.only(left: 4),
                                  icon: const Icon(Icons.remove_circle_outline,
                                      color: Colors.red, size: 22),
                                  onPressed: () {
                                    setStateDialog(() {
                                      timeSlotsControllers.removeAt(index);
                                    });
                                  },
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child:
                      const Text("Jooji", style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kAdminPrimaryColor,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () async {
                    final allSlots = timeSlotsControllers.map((slot) {
                      final m = slot as Map<String, TextEditingController>;
                      return "${m['start']!.text.trim()} - ${m['end']!.text.trim()}";
                    }).toList();

                    final productData = {
                      'name': stadiumNameController.text.trim(),
                      'city': cityController.text.trim(),
                      'area': areaController.text.trim(),
                      'category': categoryController.text.trim(),
                      'phone': phoneController.text.trim(),
                      'whatsapp': whatsAppController.text.trim(),
                      'price': double.tryParse(priceController.text) ?? 0.0,
                      'image': imageController.text.trim(),
                      'imageUrl': imageController.text.trim(),
                      'availableTimes': allSlots,
                      'stadiumName': stadiumNameController.text.trim(),
                    };

                    if (isEditing) {
                      await FirebaseFirestore.instance
                          .collection('products')
                          .doc(existingDoc.id)
                          .update(productData);
                    } else {
                      productData['createdAt'] = FieldValue.serverTimestamp();
                      await FirebaseFirestore.instance
                          .collection('products')
                          .add(productData);
                    }

                    if (context.mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(isEditing
                              ? "Isbedelka garoonka waa la keydiyay!"
                              : "Garoonkii iyo Waqtiyadii bannaanaa waa la diiwaangeliyey!"),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  },
                  child: Text(isEditing ? "Keydi Isbedelka" : "Keydi",
                      style: const TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _confirmDeletePost(BuildContext context, String docId) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text("Tirtirid Post"),
          content: const Text("Ma hubtaa inaad rabto inaad tirtirto post-gan?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text("Maya", style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () async {
                Navigator.pop(dialogContext);
                await FirebaseFirestore.instance
                    .collection('products')
                    .doc(docId)
                    .delete();

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Post-kii waa la tirtiray!"),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              child: const Text("Haa, Tirtir",
                  style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final adminStadium = ref.watch(currentAdminStadiumProvider) ?? '';

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
          ),
          title: Text("Maamulka: $adminStadium"),
          backgroundColor: kAdminPrimaryColor,
          bottom: const TabBar(
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: [
              Tab(icon: Icon(Icons.post_add), text: "Post"),
              Tab(icon: Icon(Icons.bookmark_added), text: "Booked"),
              Tab(icon: Icon(Icons.account_balance_wallet), text: "Balance"),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              },
            ),
          ],
        ),
        body: TabBarView(
          children: [
            StreamBuilder<QuerySnapshot>(
              stream:
                  FirebaseFirestore.instance.collection('products').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                              "Weli wax alaab ah lama soo post-gareyn.",
                              style:
                                  TextStyle(fontSize: 15, color: Colors.grey)),
                          const SizedBox(height: 15),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                                backgroundColor: kAdminPrimaryColor),
                            icon: const Icon(Icons.add, color: Colors.white),
                            label: const Text("Ku dar Garoonkaaga Halkan",
                                style: TextStyle(color: Colors.white)),
                            onPressed: () =>
                                _showProductDialog(context, adminStadium),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final docs = snapshot.data!.docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final sName = (data['stadiumName'] ?? data['name'] ?? '')
                      .toString()
                      .trim()
                      .toLowerCase();
                  return sName == adminStadium.trim().toLowerCase() ||
                      adminStadium.isEmpty;
                }).toList();

                if (docs.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "Weli wax garoon ah ugama diwaangelin '$adminStadium' qeybta Post-ka.",
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 15, color: Colors.grey),
                          ),
                          const SizedBox(height: 15),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                                backgroundColor: kAdminPrimaryColor),
                            icon: const Icon(Icons.add, color: Colors.white),
                            label: const Text("Ku dar Garoonkaaga Halkan",
                                style: TextStyle(color: Colors.white)),
                            onPressed: () =>
                                _showProductDialog(context, adminStadium),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data() as Map<String, dynamic>;

                    String stadiumName = data['name'] ?? 'Lama garanayo';
                    String city = data['city'] ?? 'Magaala la\'aan';
                    String area =
                        data['area'] ?? data['neighborhood'] ?? 'Xaafad la\'aan';
                    String category = data['category'] ?? '';
                    String imageUrl = data['image'] ?? data['imageUrl'] ?? '';
                    var times = data['availableTimes'];

                    return Card(
                      elevation: 2,
                      margin: const EdgeInsets.symmetric(
                          vertical: 6, horizontal: 4),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      child: Padding(
                        padding: const EdgeInsets.all(10.0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: imageUrl.isNotEmpty &&
                                      Uri.tryParse(imageUrl)?.hasAbsolutePath ==
                                          true
                                  ? Image.network(
                                      imageUrl,
                                      width: 55,
                                      height: 55,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) =>
                                              Container(
                                        width: 55,
                                        height: 55,
                                        color: Colors.grey[200],
                                        child: const Icon(Icons.sports_soccer,
                                            size: 28, color: Colors.grey),
                                      ),
                                    )
                                  : Container(
                                      width: 55,
                                      height: 55,
                                      color: Colors.grey[200],
                                      child: const Icon(Icons.sports_soccer,
                                          size: 28, color: Colors.grey),
                                    ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    stadiumName,
                                    style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      const Icon(Icons.location_on,
                                          size: 12, color: Colors.grey),
                                      const SizedBox(width: 2),
                                      Expanded(
                                        child: Text(
                                          "$area, $city ${category.isNotEmpty ? '• $category' : ''}",
                                          style: const TextStyle(
                                              color: Colors.grey, fontSize: 12),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    times is List && times.isNotEmpty
                                        ? "Waqtiyada: ${times.join(' | ')}"
                                        : "Waqti lama hayo",
                                    style: const TextStyle(
                                        color: kAdminPrimaryColor,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  "Sh.So ${data['price'] ?? 0}",
                                  style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.green),
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    InkWell(
                                      onTap: () => _showProductDialog(
                                          context, adminStadium,
                                          existingDoc: doc),
                                      child: const Padding(
                                        padding: EdgeInsets.all(4.0),
                                        child: Icon(Icons.edit_outlined,
                                            color: Colors.blueAccent, size: 20),
                                      ),
                                    ),
                                    InkWell(
                                      onTap: () =>
                                          _confirmDeletePost(context, doc.id),
                                      child: const Padding(
                                        padding: EdgeInsets.all(4.0),
                                        child: Icon(Icons.delete_outline,
                                            color: Colors.redAccent, size: 20),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          style: const TextStyle(
                              color: Colors.black87, fontSize: 14),
                          decoration: InputDecoration(
                            hintText: "Ku raadi magaca ama taleefanka...",
                            hintStyle: const TextStyle(
                                color: Colors.black45, fontSize: 14),
                            prefixIcon: const Icon(Icons.search,
                                color: kAdminPrimaryColor),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear,
                                        color: Colors.grey, size: 20),
                                    onPressed: () => _searchController.clear(),
                                  )
                                : null,
                            filled: true,
                            fillColor: Colors.white,
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(25),
                              borderSide: BorderSide(
                                  color: Colors.grey.shade300, width: 1),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(25),
                              borderSide: const BorderSide(
                                  color: kAdminPrimaryColor, width: 1.5),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        style: IconButton.styleFrom(
                          backgroundColor: kAdminPrimaryColor,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15)),
                          padding: const EdgeInsets.all(12),
                        ),
                        icon: const Icon(Icons.bookmark_add,
                            color: Colors.white, size: 22),
                        tooltip: "Samee Offline Booking",
                        onPressed: () =>
                            _showOfflineBookingDialog(context, adminStadium),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('bookings')
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return const Center(
                            child: Text(
                                "Weli ma jiraan dad booking qabsaday garoonkan."));
                      }

                      final bookings = snapshot.data!.docs.where((doc) {
                        final data = doc.data() as Map<String, dynamic>;

                        final bStadium = (data['stadiumName'] ??
                                data['productName'] ??
                                data['name'] ??
                                '')
                            .toString()
                            .trim()
                            .toLowerCase();

                        bool isMyStadium = adminStadium.isEmpty ||
                            bStadium == adminStadium.trim().toLowerCase() ||
                            bStadium.contains(adminStadium.trim().toLowerCase()) ||
                            adminStadium.trim().toLowerCase().contains(bStadium);

                        if (!isMyStadium) return false;

                        if (_searchQuery.isEmpty) return true;

                        final userName =
                            (data['userName'] ?? data['customerName'] ?? '')
                                .toString()
                                .toLowerCase();
                        final phone =
                            (data['phone'] ?? '').toString().toLowerCase();

                        return userName.contains(_searchQuery) ||
                            phone.contains(_searchQuery);
                      }).toList();

                      if (bookings.isEmpty) {
                        return const Center(
                          child: Text(
                            "Weli ma jiraan dad booking qabsaday garoonkan.",
                            style: TextStyle(fontSize: 15, color: Colors.grey),
                          ),
                        );
                      }

                      return ListView.builder(
                        itemCount: bookings.length,
                        itemBuilder: (context, index) {
                          final data =
                              bookings[index].data() as Map<String, dynamic>;
                          final statusStr =
                              (data['status'] ?? '').toString().toLowerCase();
                          bool isOffline = statusStr.contains('offline');

                          return Card(
                            margin: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 6),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        data['userName'] ??
                                            data['customerName'] ??
                                            'Macmiil',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15),
                                      ),
                                      if (isOffline)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color:
                                                Colors.orange.withOpacity(0.2),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: const Text(
                                            "Offline",
                                            style: TextStyle(
                                                fontSize: 10,
                                                color: Colors.orange,
                                                fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                      "Garoonka: ${data['stadiumName'] ?? data['productName'] ?? data['name'] ?? 'Lama garanayo'}"),
                                  Text(
                                      "Taariikhda: ${data['date'] ?? 'Lama hayo'} | Waqtiga: ${data['timeSlot'] ?? data['slot'] ?? ''}"),
                                  Text(
                                      "Taleefanka: ${data['phone'] ?? 'Lama hayo'}"),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('bookings')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData) {
                  return const Center(child: Text("Xog lama helay."));
                }

                final allDocs = snapshot.data!.docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final bStadium = (data['stadiumName'] ??
                          data['productName'] ??
                          data['name'] ??
                          '')
                      .toString()
                      .trim()
                      .toLowerCase();
                  return adminStadium.isEmpty ||
                      bStadium == adminStadium.trim().toLowerCase() ||
                      bStadium.contains(adminStadium.trim().toLowerCase()) ||
                      adminStadium.trim().toLowerCase().contains(bStadium);
                }).toList();

                final filteredDocs = allDocs.where((doc) {
                  if (_selectedFilter == 'Dhamaan (All)') return true;

                  final data = doc.data() as Map<String, dynamic>;
                  final dateStr = data['date'] ?? '';
                  if (dateStr.isEmpty) return false;

                  DateTime? bookingDate = DateTime.tryParse(dateStr);
                  if (bookingDate == null) return false;

                  if (_selectedFilter == 'Custom' &&
                      _customStartDate != null &&
                      _customEndDate != null) {
                    DateTime start = DateTime(_customStartDate!.year,
                        _customStartDate!.month, _customStartDate!.day);
                    DateTime end = DateTime(_customEndDate!.year,
                        _customEndDate!.month, _customEndDate!.day, 23, 59, 59);
                    return bookingDate.isAfter(
                            start.subtract(const Duration(seconds: 1))) &&
                        bookingDate
                            .isBefore(end.add(const Duration(seconds: 1)));
                  }
                  return true;
                }).toList();

                double totalRevenue = 0.0;
                for (var doc in filteredDocs) {
                  final data = doc.data() as Map<String, dynamic>;
                  final priceVal =
                      double.tryParse(data['price']?.toString() ?? '0') ?? 0.0;
                  totalRevenue += priceVal;
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.all(16),
                      padding: const EdgeInsets.symmetric(
                          vertical: 20, horizontal: 16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF388E3C), Color(0xFF1B5E20)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.15),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                "Wadarta Guud (Balance)",
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Row(
                                children: [
                                  IconButton(
                                    constraints: const BoxConstraints(),
                                    padding: EdgeInsets.zero,
                                    icon: const Icon(Icons.calendar_today,
                                        color: Colors.white, size: 20),
                                    onPressed: () => _pickDateRange(context),
                                  ),
                                  const SizedBox(width: 12),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: DropdownButtonHideUnderline(
                                      child: DropdownButton<String>(
                                        value: _selectedFilter == 'Custom'
                                            ? 'Custom'
                                            : 'Dhamaan (All)',
                                        dropdownColor: kAdminPrimaryColor,
                                        icon: const Icon(Icons.arrow_drop_down,
                                            color: Colors.white, size: 20),
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold),
                                        items: const [
                                          DropdownMenuItem(
                                            value: 'Dhamaan (All)',
                                            child: Text('Dhamaan (All)'),
                                          ),
                                          DropdownMenuItem(
                                            value: 'Custom',
                                            child: Text('Taariikh kale'),
                                          ),
                                        ],
                                        onChanged: (val) {
                                          if (val == 'Dhamaan (All)') {
                                            setState(() {
                                              _selectedFilter = 'Dhamaan (All)';
                                              _customStartDate = null;
                                              _customEndDate = null;
                                            });
                                          } else if (val == 'Custom') {
                                            _pickDateRange(context);
                                          }
                                        },
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  children: [
                                    const Text(
                                      "Tirada Bookings",
                                      style: TextStyle(
                                          color: Colors.white60, fontSize: 12),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      "${filteredDocs.length}",
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                height: 35,
                                width: 1,
                                color: Colors.white30,
                              ),
                              Expanded(
                                child: Column(
                                  children: [
                                    const Text(
                                      "Wadarta Lacagta",
                                      style: TextStyle(
                                          color: Colors.white60, fontSize: 12),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      "Shiling $totalRevenue",
                                      style: const TextStyle(
                                        color: Color(0xFF81C784),
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Padding(
                      padding:
                          EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Text(
                        "Faahfaahinta Xisaabaadka",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    Expanded(
                      child: filteredDocs.isEmpty
                          ? const Center(
                              child: Text(
                                "Ma jiraan xog xisaabeed wakhtigan.",
                                style:
                                    TextStyle(color: Colors.grey, fontSize: 14),
                              ),
                            )
                          : ListView.builder(
                              itemCount: filteredDocs.length,
                              itemBuilder: (context, index) {
                                final data = filteredDocs[index].data()
                                    as Map<String, dynamic>;
                                final clientName = data['userName'] ??
                                    data['customerName'] ??
                                    'Macmiil';
                                final date = data['date'] ?? 'Lama hayo';
                                final time =
                                    data['timeSlot'] ?? data['slot'] ?? '';
                                final price = data['price'] ?? 0;

                                return Card(
                                  margin: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 5),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor:
                                          kAdminPrimaryColor.withOpacity(0.1),
                                      child: const Icon(Icons.person,
                                          color: kAdminPrimaryColor),
                                    ),
                                    title: Text(clientName,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold)),
                                    subtitle: Text(
                                        "Taariikhda: $date | Waqtiga: $time"),
                                    trailing: Text(
                                      "Shiling $price",
                                      style: const TextStyle(
                                        color: Colors.green,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          backgroundColor: kAdminPrimaryColor,
          onPressed: () => _showProductDialog(context, adminStadium),
          child: const Icon(Icons.add, color: Colors.white),
        ),
      ),
    );
  }
}

class StadiumDetailsScreen extends StatefulWidget {
  final DocumentSnapshot stadiumDoc;
  final String selectedDate;

  const StadiumDetailsScreen({
    super.key,
    required this.stadiumDoc,
    required this.selectedDate,
  });

  @override
  State<StadiumDetailsScreen> createState() => _StadiumDetailsScreenState();
}

class _StadiumDetailsScreenState extends State<StadiumDetailsScreen> {
  String? selectedSlot;
  final TextEditingController _whatsappPhoneController =
      TextEditingController(text: "+252");
  bool _sendingWhatsAppOtp = false;

  @override
  void dispose() {
    _whatsappPhoneController.dispose();
    super.dispose();
  }

  Future<void> _handleWhatsAppOtpFlow() async {
    if (selectedSlot == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Fadlan marka hore dooro waqtiga (Slot)."),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _sendingWhatsAppOtp = true);
    final otpCode = _generateWhatsAppOtpCode();
    final sent = await _sendWhatsAppOtp(
      context,
      phoneNumber: _whatsappPhoneController.text.trim(),
      otpCode: otpCode,
    );
    if (!mounted) return;
    setState(() => _sendingWhatsAppOtp = false);

    if (sent) {
      final verified = await _verifyWhatsAppOtpDialog(
        context,
        phoneNumber: _whatsappPhoneController.text.trim(),
        expectedOtp: otpCode,
      );
      if (verified && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                "WhatsApp OTP waa la xaqiijiyay! Waqtiga la doortay: $selectedSlot"),
            backgroundColor: kAdminPrimaryColor,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final stadiumData = widget.stadiumDoc.data() as Map<String, dynamic>;
    final availableTimes = (stadiumData['availableTimes'] as List?) ?? [];
    final String stadiumName =
        (stadiumData['stadiumName'] ?? stadiumData['name'] ?? '')
            .toString()
            .trim()
            .toLowerCase();

    return Scaffold(
      appBar: AppBar(
        title: Text(stadiumData['name'] ?? 'Garoonka'),
        backgroundColor: kAdminPrimaryColor,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Dooro Waqtiga (Slot):",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const Gap(12),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: widget.stadiumDoc.reference
                    .collection('bookedSlots')
                    .snapshots(),
                builder: (context, bookedSlotsSnapshot) {
                  final bookedSlotKeys = [];

                  if (bookedSlotsSnapshot.hasData) {
                    for (var doc in bookedSlotsSnapshot.data!.docs) {
                      final data = doc.data() as Map<String, dynamic>;
                      String date = (data['date'] ?? '').toString().trim();
                      String slot =
                          (data['slot'] ?? data['timeSlot'] ?? '').toString().trim();
                      if (date.isNotEmpty && slot.isNotEmpty) {
                        bookedSlotKeys.add("$date-$slot");
                      }
                      if (data['slotKey'] != null) {
                        bookedSlotKeys.add(data['slotKey'].toString().trim());
                      }
                    }
                  }

                  return StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('bookings')
                        .where('date', isEqualTo: widget.selectedDate)
                        .snapshots(),
                    builder: (context, bookingSnapshot) {
                      if (bookingSnapshot.hasData) {
                        for (var doc in bookingSnapshot.data!.docs) {
                          final data = doc.data() as Map<String, dynamic>;
                          final bStadium = (data['stadiumName'] ??
                                  data['productName'] ??
                                  data['name'] ??
                                  '')
                              .toString()
                              .trim()
                              .toLowerCase();

                          if (bStadium == stadiumName ||
                              stadiumName.contains(bStadium) ||
                              bStadium.contains(stadiumName)) {
                            String timeSlot =
                                (data['timeSlot'] ?? data['slot'] ?? '')
                                    .toString()
                                    .trim();
                            String bookingDate =
                                (data['date'] ?? '').toString().trim();

                            if (timeSlot.isNotEmpty && bookingDate.isNotEmpty) {
                              String combinedKey = "$bookingDate-$timeSlot";
                              if (!bookedSlotKeys.contains(combinedKey)) {
                                bookedSlotKeys.add(combinedKey);
                              }
                            }
                          }
                        }
                      }

                      return GridView.builder(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 2.5,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                        ),
                        itemCount: availableTimes.length,
                        itemBuilder: (context, index) {
                          String slot = availableTimes[index].toString().trim();
                          String currentKey = "${widget.selectedDate}-$slot";

                          bool isBooked = bookedSlotKeys.any((key) =>
                              key.toString().toLowerCase() ==
                              currentKey.toLowerCase());
                          bool isSelected = selectedSlot == slot;

                          return GestureDetector(
                            onTap: isBooked
                                ? null
                                : () {
                                    setState(() {
                                      selectedSlot = slot;
                                    });
                                  },
                            child: Container(
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: isBooked
                                    ? Colors.red
                                    : isSelected
                                        ? kAdminPrimaryColor
                                        : Colors.grey.shade200,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isBooked
                                      ? Colors.red.shade700
                                      : kAdminPrimaryColor,
                                ),
                              ),
                              child: Text(
                                slot,
                                style: TextStyle(
                                  color: isBooked || isSelected
                                      ? Colors.white
                                      : Colors.black87,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
            const Gap(12),
            TextField(
              controller: _whatsappPhoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: "WhatsApp Phone Number",
                prefixIcon: const Icon(Icons.chat, color: kAdminPrimaryColor),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const Gap(12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: kAdminPrimaryColor,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _sendingWhatsAppOtp ? null : _handleWhatsAppOtpFlow,
                icon: const Icon(Icons.verified_user, color: Colors.white),
                label: Text(
                  _sendingWhatsAppOtp
                      ? "Diraya WhatsApp OTP..."
                      : "NEXT (VERIFY WHATSAPP OTP)",
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}