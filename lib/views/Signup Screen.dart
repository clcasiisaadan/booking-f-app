import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:lottie/lottie.dart';
import 'package:sarifle/views/adminProvider.dart' hide kPrimaryColor;
import 'package:url_launcher/url_launcher.dart';

// Ikhtiyaari: Haddii aad leedahay WhatsApp Cloud API, buuxi labadan si OTP-gu
// toos ugu soo dhaco WhatsApp-ka user-ka iyadoo aan app-ka laga bixin.
// Haddii ay madhan yihiin, wuxuu furayaa WhatsApp-ka farriinta OTP-ga oo diyaarsan.
const String kWaCloudPhoneNumberId = "";
const String kWaCloudToken = "";

String _generateSixDigitOtp() {
  final rng = Random.secure();
  return (100000 + rng.nextInt(900000)).toString();
}

String _formatSomaliWhatsAppPhone(String rawPhone) {
  final digits = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return '';
  if (digits.startsWith('2520')) {
    return '252${digits.substring(4)}';
  }
  if (digits.startsWith('252')) {
    return digits;
  }
  if (digits.startsWith('0')) {
    return '252${digits.substring(1)}';
  }
  return '252$digits';
}

Future<bool> _sendOtpToWhatsApp(
  BuildContext context, {
  required String rawPhone,
  required String otpCode,
}) async {
  final normalizedPhone = _formatSomaliWhatsAppPhone(rawPhone);
  if (normalizedPhone.length < 9) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              "Fadlan geli number WhatsApp ah oo sax ah (t.o. +25263xxxxxxx)."),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
    return false;
  }

  final message =
      "Garoon Plus: Koodkaaga xaqiijinta WhatsApp OTP waa: $otpCode";

  try {
    await FirebaseFirestore.instance.collection('whatsapp_otps').add({
      'phone': '+$normalizedPhone',
      'otp': otpCode,
      'verified': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  } catch (_) {}

  // 1) Haddii WhatsApp Cloud API uu jiro, toos ayuu ugu dhacayaa WhatsApp-ka user-ka
  if (kWaCloudPhoneNumberId.isNotEmpty && kWaCloudToken.isNotEmpty) {
    try {
      final uri = Uri.parse(
        "https://graph.facebook.com/v20.0/$kWaCloudPhoneNumberId/messages",
      );
      final res = await http.post(
        uri,
        headers: {
          'Authorization': 'Bearer $kWaCloudToken',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'messaging_product': 'whatsapp',
          'to': normalizedPhone,
          'type': 'text',
          'text': {'body': message},
        }),
      );
      if (res.statusCode >= 200 && res.statusCode < 300) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  "OTP-ga waxaa loogu diray WhatsApp-kaaga: +$normalizedPhone"),
              backgroundColor: const Color(0xFF2E7D32),
            ),
          );
        }
        return true;
      }
    } catch (_) {}
  }

  // 2) Fur WhatsApp-ka user-ka farriinta OTP-ga oo diyaarsan
  final waAppUri = Uri.parse(
    "whatsapp://send?phone=$normalizedPhone&text=${Uri.encodeComponent(message)}",
  );
  final waWebUri = Uri.parse(
    "https://wa.me/$normalizedPhone?text=${Uri.encodeComponent(message)}",
  );

  try {
    if (await canLaunchUrl(waAppUri)) {
      await launchUrl(waAppUri, mode: LaunchMode.externalApplication);
      return true;
    }
  } catch (_) {}

  try {
    if (await canLaunchUrl(waWebUri)) {
      await launchUrl(waWebUri, mode: LaunchMode.externalApplication);
      return true;
    }
  } catch (_) {}

  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("WhatsApp OTP: $otpCode (+$normalizedPhone)"),
        backgroundColor: const Color(0xFF2E7D32),
      ),
    );
  }
  return true;
}

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final phone = TextEditingController();

  bool loading = false;
  bool obscurePassword = true;

  @override
  void initState() {
    super.initState();
    phone.text = "+252";
  }

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    phone.dispose();
    super.dispose();
  }

  Future<void> _sendWhatsAppOtpAndContinue() async {
    final fullName = name.text.trim();
    final userEmail = email.text.trim();
    final userPassword = password.text.trim();
    final rawPhone = phone.text.trim();

    if (fullName.isEmpty ||
        userEmail.isEmpty ||
        userPassword.isEmpty ||
        rawPhone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              "Fadlan buuxi xogta oo dhan oo ay ku jirto lambarka WhatsApp-ka"),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    if (userPassword.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Password-ku waa inuu ka koobnaadaa ugu yaraan 6 xaraf"),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final formattedPhone = _formatSomaliWhatsAppPhone(rawPhone);
    if (formattedPhone.length < 9) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Fadlan geli number WhatsApp ah oo sax ah"),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => loading = true);

    final otpCode = _generateSixDigitOtp();
    final sent = await _sendOtpToWhatsApp(
      context,
      rawPhone: formattedPhone,
      otpCode: otpCode,
    );

    if (!mounted) return;
    setState(() => loading = false);

    if (sent) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => OtpVerificationScreen(
            name: fullName,
            email: userEmail,
            password: userPassword,
            phone: "+$formattedPhone",
            expectedOtp: otpCode,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1B5E20),
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 200,
              width: double.infinity,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ClipPath(
                      clipper: _WaveHeaderClipper(),
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFF2E7D32), Color(0xFF43A047)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new,
                          color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  const Center(
                    child: Text(
                      "Create New Account",
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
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
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1B5E20),
                          letterSpacing: 1.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        "Geli lambarkaaga WhatsApp-ka kadibna taabo SEND si OTP lagugu soo diro",
                        style: TextStyle(
                          color: Colors.black54,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      _buildLightField(
                        controller: name,
                        label: "Enter your name",
                        hint: "Username ama Magacaaga",
                        icon: Icons.person_outline,
                      ),
                      const SizedBox(height: 14),
                      _buildLightField(
                        controller: email,
                        label: "Enter your email",
                        hint: "Emailkaaga cusub",
                        icon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                      ),
                      const SizedBox(height: 14),
                      _buildLightField(
                        controller: phone,
                        label: "WhatsApp Phone Number",
                        hint: "+25263xxxxxxx",
                        icon: Icons.chat_bubble_outline,
                        keyboardType: TextInputType.phone,
                      ),
                      const SizedBox(height: 14),
                      _buildLightField(
                        controller: password,
                        label: "Enter your password",
                        hint: "Password-ka",
                        icon: Icons.lock_outline,
                        isPassword: true,
                      ),
                      const SizedBox(height: 25),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(25)),
                            backgroundColor: const Color(0xFF2E7D32),
                            foregroundColor: Colors.white,
                          ),
                          onPressed: loading ? null : _sendWhatsAppOtpAndContinue,
                          icon: loading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.send_rounded, size: 18),
                          label: Text(
                            loading ? "SENDING OTP..." : "SEND",
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.2,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 15),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text("Already have an account? ",
                              style:
                                  TextStyle(color: Colors.grey, fontSize: 13)),
                          GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: const Text(
                              "Login",
                              style: TextStyle(
                                color: Color(0xFF1B5E20),
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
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
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 12, bottom: 4),
          child: Text(
            label,
            style: const TextStyle(
              color: Color(0xFF1B5E20),
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
        TextField(
          controller: controller,
          obscureText: isPassword ? obscurePassword : false,
          keyboardType: keyboardType,
          cursorColor: const Color(0xFF1B5E20),
          style: const TextStyle(color: Colors.black87, fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Colors.black38, fontSize: 13),
            prefixIcon:
                Icon(icon, color: const Color(0xFF1B5E20), size: 20),
            filled: true,
            fillColor: const Color(0xFFF7F8FA),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(25),
              borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(25),
              borderSide:
                  const BorderSide(color: Color(0xFF1B5E20), width: 1.5),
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
                const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          ),
        ),
      ],
    );
  }
}

class _WaveHeaderClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 50);
    path.quadraticBezierTo(
        size.width * 0.25, size.height, size.width * 0.5, size.height - 30);
    path.quadraticBezierTo(
        size.width * 0.75, size.height - 60, size.width, size.height - 15);
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

class OtpVerificationScreen extends StatefulWidget {
  final String name;
  final String email;
  final String password;
  final String phone;
  final String expectedOtp;

  const OtpVerificationScreen({
    super.key,
    required this.name,
    required this.email,
    required this.password,
    required this.phone,
    required this.expectedOtp,
  });

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final TextEditingController c1 = TextEditingController();
  final TextEditingController c2 = TextEditingController();
  final TextEditingController c3 = TextEditingController();
  final TextEditingController c4 = TextEditingController();
  final TextEditingController c5 = TextEditingController();
  final TextEditingController c6 = TextEditingController();

  late String currentExpectedOtp;
  bool loading = false;
  bool resending = false;

  @override
  void initState() {
    super.initState();
    currentExpectedOtp = widget.expectedOtp;
  }

  @override
  void dispose() {
    c1.dispose();
    c2.dispose();
    c3.dispose();
    c4.dispose();
    c5.dispose();
    c6.dispose();
    super.dispose();
  }

  Future<void> _resendWhatsAppOtp() async {
    setState(() => resending = true);
    final newOtp = _generateSixDigitOtp();
    currentExpectedOtp = newOtp;
    await _sendOtpToWhatsApp(
      context,
      rawPhone: widget.phone,
      otpCode: newOtp,
    );
    if (mounted) {
      setState(() => resending = false);
    }
  }

  Future<void> _verifyAndRegister() async {
    final enteredOtp = c1.text.trim() +
        c2.text.trim() +
        c3.text.trim() +
        c4.text.trim() +
        c5.text.trim() +
        c6.text.trim();

    if (enteredOtp.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Fadlan geli 6-ta digit ee WhatsApp OTP-ga"),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (enteredOtp != currentExpectedOtp) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("WhatsApp OTP code-ka aad gelisay waa khalad!"),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => loading = true);

    try {
      final userCredential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: widget.email,
        password: widget.password,
      );

      final user = userCredential.user;
      if (user != null) {
        await user.updateDisplayName(widget.name);

        await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
          'uid': user.uid,
          'name': widget.name,
          'email': widget.email,
          'phone': widget.phone,
          'whatsappVerified': true,
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        try {
          final snap = await FirebaseFirestore.instance
              .collection('whatsapp_otps')
              .where('phone', isEqualTo: widget.phone)
              .where('otp', isEqualTo: enteredOtp)
              .get();
          for (final d in snap.docs) {
            await d.reference.update({'verified': true});
          }
        } catch (_) {}
      }

      if (!mounted) return;
      setState(() => loading = false);
      _showSuccessDialog();
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message ?? "Akoon samayntii waa fashilantay"),
          backgroundColor: Colors.redAccent,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Cilad ayaa dhacday: $e"),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Lottie.asset(
                  'assets/products/success.json',
                  width: 130,
                  height: 130,
                  repeat: false,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.check_circle,
                    color: Color(0xFF2E7D32),
                    size: 80,
                  ),
                ),
                const SizedBox(height: 15),
                const Text(
                  "Guul! Akoonka waa la sameeyay",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    Future.delayed(const Duration(milliseconds: 2000), () {
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const HomePage2()),
          (route) => false,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1B5E20),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 10),
            const Text(
              "WhatsApp Security Verification",
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white),
            ),
            const SizedBox(height: 8),
            Text(
              "Fadlan geli 6-ta digit ee WhatsApp OTP-ga ee loo diray ${widget.phone}",
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 30),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildOtpBox(c1, true),
                _buildOtpBox(c2, false),
                _buildOtpBox(c3, false),
                _buildOtpBox(c4, false),
                _buildOtpBox(c5, false),
                _buildOtpBox(c6, false),
              ],
            ),
            const SizedBox(height: 35),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25)),
                ),
                onPressed: loading ? null : _verifyAndRegister,
                child: loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Color(0xFF1B5E20)))
                    : const Text(
                        "VERIFY & SIGN UP",
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1B5E20)),
                      ),
              ),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: resending ? null : _resendWhatsAppOtp,
              child: Text(
                resending ? "Waa la dirayaa..." : "Dib u dir WhatsApp OTP",
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOtpBox(TextEditingController controller, bool first) {
    return Container(
      width: 48,
      height: 55,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white70, width: 1.5),
      ),
      child: TextField(
        controller: controller,
        autofocus: first,
        maxLength: 1,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        style: const TextStyle(
            fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
        decoration: const InputDecoration(
          counterText: "",
          border: InputBorder.none,
        ),
        onChanged: (value) {
          if (value.isNotEmpty) {
            FocusScope.of(context).nextFocus();
          } else {
            FocusScope.of(context).previousFocus();
          }
        },
      ),
    );
  }
}