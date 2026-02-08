import 'package:flutter/material.dart';
// 1. Waxaan saxnay halka uu faylku ku yaal (Login Screen -> login_screen)
import 'package:sarifle/views/login_screen.dart'; 

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    
    // 3 ilbiriqsi ka dib u gudbi LoginScreen
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          // 2. Halkan ereyga 'const' waa laga saaray haddii LoginScreen uusan ahayn constant
          MaterialPageRoute(builder: (context) => LoginScreen()), 
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, 
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Hubi in sawirku uu ugu jiro assets/products/logo.jpg
            Image.asset(
              'assets/products/logo.jpg', 
              width: 280, 
              height: 250, 
              fit: BoxFit.contain, 
            ),
            
            const SizedBox(height: 30),
            
            const CircularProgressIndicator(
              color: Colors.indigo,
              strokeWidth: 3, 
            ),
          ],
        ),
      ),
    );
  }
}