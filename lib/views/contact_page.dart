import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_phone_direct_caller/flutter_phone_direct_caller.dart';

void main() => runApp(const OurStoreLottieApp());

class OurStoreLottieApp extends StatelessWidget {
  const OurStoreLottieApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Poppins',
      ),
      home: LottieContactPage(),
    );
  }
}

class LottieContactPage extends StatelessWidget {
  LottieContactPage({super.key});

  // Midabada Cagaarka ah ee la jaanqaadaya app-kaaga
  final Color primaryGreen = const Color(0xFF1B5E20);
  final Color lightGreen = const Color(0xFF2E7D32);
  
  // Lambarkaada oo leh code-ka dalka (+252)
  final String myPhoneNumber = "+252636229379";

  // Function-ka Wicitaanka Tooska ah (Direct Call)
  Future<void> _makeDirectCall(String phoneNumber) async {
    await FlutterPhoneDirectCaller.callNumber(phoneNumber);
  }

  // Function-ka WhatsApp-ka
  Future<void> _openWhatsApp(String phoneNumber) async {
    String cleanNumber = phoneNumber.replaceAll('+', '');
    final String url = "https://wa.me/$cleanNumber";
    final Uri uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      debugPrint("Ma furi karo WhatsApp-ka");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8F4),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            stretch: true,
            backgroundColor: primaryGreen,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(40)),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [primaryGreen, lightGreen],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 40),
                    child: Lottie.asset(
                      'assets/products/Call Center Support Lottie Animation.json',
                      height: 180,
                      fit: BoxFit.contain,
                      repeat: true,
                    ),
                  ),
                ),
              ),
              title: const Text(
                "Contact Us",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 0.5,
                ),
              ),
              centerTitle: true,
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(20),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _buildModernCard(
                  "Hargeisa Center",
                  "Xarunta weyn ee caasimadda",
                  Icons.location_on,
                  myPhoneNumber,
                ),
                _buildModernCard(
                  "Burco Branch",
                  "Gobolka Togdheer",
                  Icons.storefront,
                  myPhoneNumber,
                ),
                _buildModernCard(
                  "Boorama Office",
                  "Gobolka Awdal",
                  Icons.business_rounded,
                  myPhoneNumber,
                ),
                const SizedBox(height: 50),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModernCard(
      String title, String desc, IconData icon, String phone) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: primaryGreen.withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          ListTile(
            contentPadding: const EdgeInsets.all(20),
            leading: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: primaryGreen.withOpacity(0.1),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(icon, color: primaryGreen),
            ),
            title: Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: Colors.black87,
              ),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                desc,
                style: TextStyle(color: Colors.grey[600], fontSize: 13),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 20, right: 20, bottom: 20),
            child: Row( // Note: keep standard Row child property syntax
              children: [
                _actionBtn(
                  Icons.call,
                  "Wac",
                  primaryGreen,
                  () => _makeDirectCall(phone),
                ),
                const SizedBox(width: 12),
                _actionBtn(
                  Icons.chat_bubble,
                  "WhatsApp",
                  const Color(0xFF25D366),
                  () => _openWhatsApp(phone),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionBtn(
      IconData icon, String label, Color color, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.25),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}