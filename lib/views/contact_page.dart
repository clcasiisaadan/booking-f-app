import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:url_launcher/url_launcher.dart';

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
      home: const LottieContactPage(),
    );
  }
}

class LottieContactPage extends StatelessWidget {
  const LottieContactPage({super.key});

  final Color brandPurple = const Color(0xFF813565);
  // Lambarkaaga halkan ayaan ku xidhay
  final String myPhoneNumber = "0636229379";

  // Function-ka Wicitaanka (Call)
  Future<void> _makeCall(String phoneNumber) async {
    final Uri url = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    } else {
      debugPrint("Ma furi karo call-ka");
    }
  }

  // Function-ka WhatsApp-ka
  Future<void> _openWhatsApp(String phoneNumber) async {
    // Waxaan u bedelay qaabka caalamiga ah si uu WhatsApp u aqoonsado
    String cleanNumber = phoneNumber.startsWith('0') 
        ? "252${phoneNumber.substring(1)}" 
        : phoneNumber;
        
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
      backgroundColor: const Color(0xFFF0F2F5),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            stretch: true,
            backgroundColor: brandPurple,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(40)),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [brandPurple, brandPurple.withOpacity(0.8)],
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
              title: const Text("Contact Us", 
                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
              centerTitle: true,
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.all(20),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _buildModernCard("Hargeisa Center", "Xarunta weyn ee caasimadda", Icons.location_on, myPhoneNumber),
                _buildModernCard("Burco Branch", "Gobolka Togdheer", Icons.storefront, myPhoneNumber),
                _buildModernCard("Boorama Office", "Gobolka Awdal", Icons.business_rounded, myPhoneNumber),
                const SizedBox(height: 50),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModernCard(String title, String desc, IconData icon, String phone) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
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
                color: brandPurple.withOpacity(0.1),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(icon, color: brandPurple),
            ),
            title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            subtitle: Text(desc, style: const TextStyle(color: Colors.grey)),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 20, right: 20, bottom: 20),
            child: Row(
              children: [
                _actionBtn(Icons.call, "Wac", brandPurple, () => _makeCall(phone)),
                const SizedBox(width: 12),
                _actionBtn(Icons.chat_bubble, "WhatsApp", const Color(0xFF25D366), () => _openWhatsApp(phone)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionBtn(IconData icon, String label, Color color, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(color: color.withOpacity(0.2), blurRadius: 10, offset: const Offset(0, 5))
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }
}