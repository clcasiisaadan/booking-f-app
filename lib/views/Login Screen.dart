import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lottie/lottie.dart';
import 'package:sarifle/views/home_page.dart' hide isAdminProvider; 
import 'package:sarifle/constants/themes.dart'; 
import 'package:sarifle/views/adminProvider.dart';
import 'package:sarifle/views/Signup Screen.dart'; 

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final TextEditingController email = TextEditingController();
  final TextEditingController password = TextEditingController();
  bool loading = false;
  bool obscurePassword = true; // Kani wuxuu maamulaa isha password-ka
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<void> _handleLogin() async {
    if (email.text.isEmpty || password.text.isEmpty) {
      _showError("Fadlan geli Email-ka iyo Password-ka");
      return;
    }
    setState(() => loading = true);
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text.trim(),
      );
      if (email.text.trim().toLowerCase() == "clcassiis@gmail.com") {
        ref.read(isAdminProvider.notifier).state = true;
        Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const HomePage2()), (r) => false);
      } else {
        ref.read(isAdminProvider.notifier).state = false;
        Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const HomePage1()), (r) => false);
      }
    } on FirebaseAuthException catch (e) {
      _showError(e.message ?? "Khalad ayaa dhacday");
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.redAccent));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              Lottie.asset("assets/products/Delivery guy.json", height: 200),
              const Text("Easy Tech", style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.black)),
              const SizedBox(height: 30),
              
              // Email Field
              _buildTextField(email, "Email", Icons.email_outlined),
              const SizedBox(height: 15),
              
              // Password Field leh Ishii (Visibility Icon)
              TextField(
                controller: password,
                obscureText: obscurePassword,
                style: const TextStyle(color: Colors.black, fontWeight: FontWeight.normal), // Farta waa laga dhigay normal
                decoration: InputDecoration(
                  hintText: "Password",
                  hintStyle: const TextStyle(color: Colors.black38),
                  prefixIcon: Icon(Icons.lock_outline, color: kPrimaryColor),
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscurePassword ? Icons.visibility_off : Icons.visibility,
                      color: Colors.grey,
                    ),
                    onPressed: () {
                      setState(() {
                        obscurePassword = !obscurePassword;
                      });
                    },
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide(color: Colors.grey.shade300)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide(color: Colors.grey.shade300)),
                ),
              ),
              
              const SizedBox(height: 25),
              
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: kPrimaryColor, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                  onPressed: loading ? null : _handleLogin,
                  child: loading ? const CircularProgressIndicator(color: Colors.white) : const Text("LOGIN", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 20),
              
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("Account ma haysatid? ", style: TextStyle(color: Colors.black54)),
                  GestureDetector(
                    onTap: () {
                      Navigator.push(context, MaterialPageRoute(builder: (context) => const SignupScreen()));
                    },
                    child: const Text("Sign Up", style: TextStyle(color: kPrimaryColor, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Helper widget loogu talagalay Email-ka (Farta waa normal)
  Widget _buildTextField(TextEditingController controller, String hint, IconData icon) {
    return TextField(
      controller: controller,
      style: const TextStyle(color: Colors.black, fontWeight: FontWeight.normal), // Farta waa laga dhigay normal
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.black38),
        prefixIcon: Icon(icon, color: kPrimaryColor),
        filled: true,
        fillColor: Colors.grey.shade50,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide(color: Colors.grey.shade300)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide(color: Colors.grey.shade300)),
      ),
    );
  }
}