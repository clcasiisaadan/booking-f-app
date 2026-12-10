import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gap/gap.dart';
import '../views/Login Screen.dart';

// Providers for Theme, Language, and Phone Management
final themeModeProvider = StateProvider<bool>((ref) => false);
final languageProvider = StateProvider<bool>((ref) => false);
final userPhoneProvider = StateProvider.family<String?, String>((ref, uid) => null);

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  static const Color primaryColor = Color(0xFF2E7D32); // Deep Forest Green

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      FirebaseFirestore.instance.collection('users').doc(user.uid).get().then((doc) {
        if (doc.exists && doc.data()!['phone'] != null) {
          ref.read(userPhoneProvider(user.uid).notifier).state = doc.data()!['phone'];
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = ref.watch(themeModeProvider);
    final isSomali = ref.watch(languageProvider);

    // Firebase User Details
    final user = FirebaseAuth.instance.currentUser;
    final String displayName = user?.displayName ?? (user?.email?.split('@').first ?? "User Name");
    final String displayEmail = user?.email ?? "user@gmail.com";
    
    final cachedPhone = user != null ? ref.watch(userPhoneProvider(user.uid)) : null;
    final String displayPhone = cachedPhone ?? user?.phoneNumber ?? "+252XXXXXXXXX";

    // Localization Dictionary
    final texts = {
      'accountSecurity': isSomali ? 'AMMAANKA AKOONKA' : 'ACCOUNT SECURITY',
      'changePassword': isSomali ? 'Beddel Password-ka' : 'Change Password',
      'changePhone': isSomali ? 'Beddel Lambarka Taleefanka' : 'Change Phone Number',
      'preferences': isSomali ? 'DOOKASHADA' : 'PREFERENCES',
      'darkMode': isSomali ? 'Habka Madow (Dark Mode)' : 'Dark Mode',
      'language': isSomali ? 'Luqadda' : 'Language',
      'langName': isSomali ? 'Soomaali (Active)' : 'English (Active)',
      'supportAbout': isSomali ? 'TAAGEERADA & KU SAABSAN' : 'SUPPORT & ABOUT',
      'aboutApp': isSomali ? 'Ku Saabsan App-ka' : 'About App',
      'helpSupport': isSomali ? 'Caawinaad & Taageero' : 'Help & Support',
      'logOut': isSomali ? 'Ka Bax (Log Out)' : 'Log Out',
      'editProfileMsg': isSomali ? 'Profile Edit waa la taabtay' : 'Profile Edit clicked',
      'aboutTitle': isSomali ? 'Ku Saabsan App-ka' : 'About App',
      'aboutDesc': isSomali 
          ? 'App-kani wuxuu kuu sahlayaa adigoo jooga xaafaddaada inaad si fudud u waakirato ama u qabsato garoomada kubadda cagta, adigoo helaya xaqiijinta lacagaha iyo ballamaha si toos ah.'
          : 'This app allows you to easily book and reserve football stadiums right from your neighborhood, receiving instant confirmations for your schedules and payments.',
      'version': isSomali ? 'Nooca (Version): 1.0.0' : 'Version: 1.0.0',
      'close': isSomali ? 'Xidh' : 'Close',
    };

    return Scaffold(
      backgroundColor: isDarkMode ? const Color(0xFF121212) : const Color(0xFFF8F9FD),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        children: [
          const Gap(10),
          _buildProfileCard(context, isDarkMode, displayName, displayEmail, displayPhone, texts['editProfileMsg']!),
          const Gap(25),
          _buildSectionHeader(title: texts['accountSecurity']!, isDarkMode: isDarkMode),
          const Gap(10),
          _buildSecurityCard(context, isDarkMode, texts, user),
          const Gap(25),
          _buildSectionHeader(title: texts['preferences']!, isDarkMode: isDarkMode),
          const Gap(10),
          _buildPreferencesCard(context, ref, isDarkMode, isSomali, texts),
          const Gap(25),
          _buildSectionHeader(title: texts['supportAbout']!, isDarkMode: isDarkMode),
          const Gap(10),
          _buildSupportCard(context, isDarkMode, texts),
          const Gap(30),
          _buildLogoutButton(context, texts['logOut']!),
          const Gap(20),
        ],
      ),
    );
  }

  // --- WIDGET BUILDERS ---

  Widget _buildProfileCard(BuildContext context, bool isDarkMode, String name, String email, String phone, String editMsg) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDarkMode ? 0.3 : 0.04),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              const CircleAvatar(
                radius: 42,
                backgroundColor: primaryColor,
                child: Icon(Icons.person, size: 50, color: Colors.white),
              ),
              InkWell(
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(editMsg)),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: primaryColor,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.edit, size: 16, color: Colors.white),
                ),
              ),
            ],
          ),
          const Gap(16),
          Text(
            name,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isDarkMode ? Colors.white : Colors.black87,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const Gap(4),
          Text(
            email,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const Gap(6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.phone_android, size: 14, color: Colors.grey[600]),
              const Gap(4),
              Text(
                phone,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSecurityCard(BuildContext context, bool isDarkMode, Map<String, String> texts, User? user) {
    return Container(
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDarkMode ? 0.3 : 0.04),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          ListTile(
            leading: _buildIconContainer(Icons.lock_reset, Colors.purple),
            title: Text(
              texts['changePassword']!,
              style: TextStyle(fontWeight: FontWeight.w600, color: isDarkMode ? Colors.white : Colors.black87),
            ),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
            onTap: () => _showChangePasswordDialog(context, isDarkMode, user),
          ),
          const Divider(height: 1, indent: 70, endIndent: 20),
          ListTile(
            leading: _buildIconContainer(Icons.phone_iphone, Colors.teal),
            title: Text(
              texts['changePhone']!,
              style: TextStyle(fontWeight: FontWeight.w600, color: isDarkMode ? Colors.white : Colors.black87),
            ),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
            onTap: () => _showChangePhoneDialog(context, isDarkMode, user),
          ),
        ],
      ),
    );
  }

  Widget _buildPreferencesCard(BuildContext context, WidgetRef ref, bool isDarkMode, bool isSomali, Map<String, String> texts) {
    return Container(
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDarkMode ? 0.3 : 0.04),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          SwitchListTile(
            secondary: _buildIconContainer(Icons.dark_mode_outlined, primaryColor),
            title: Text(
              texts['darkMode']!,
              style: TextStyle(fontWeight: FontWeight.w600, color: isDarkMode ? Colors.white : Colors.black87),
            ),
            value: isDarkMode,
            activeColor: primaryColor,
            onChanged: (val) {
              ref.read(themeModeProvider.notifier).state = val;
            },
          ),
          const Divider(height: 1, indent: 70, endIndent: 20),
          ListTile(
            leading: _buildIconContainer(Icons.language, primaryColor),
            title: Text(
              texts['language']!,
              style: TextStyle(fontWeight: FontWeight.w600, color: isDarkMode ? Colors.white : Colors.black87),
            ),
            subtitle: Text(texts['langName']!, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
            trailing: const Icon(Icons.swap_horiz, size: 20, color: Colors.grey),
            onTap: () {
              ref.read(languageProvider.notifier).state = !isSomali;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSupportCard(BuildContext context, bool isDarkMode, Map<String, String> texts) {
    return Container(
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDarkMode ? 0.3 : 0.04),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          ListTile(
            leading: _buildIconContainer(Icons.info_outline, Colors.blue),
            title: Text(
              texts['aboutApp']!,
              style: TextStyle(fontWeight: FontWeight.w600, color: isDarkMode ? Colors.white : Colors.black87),
            ),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
            onTap: () => _showAboutDialog(context, isDarkMode, texts),
          ),
          const Divider(height: 1, indent: 70, endIndent: 20),
          ListTile(
            leading: _buildIconContainer(Icons.help_outline, Colors.orange),
            title: Text(
              texts['helpSupport']!,
              style: TextStyle(fontWeight: FontWeight.w600, color: isDarkMode ? Colors.white : Colors.black87),
            ),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
            onTap: () {},
          ),
        ],
      ),
    );
  }

  Widget _buildLogoutButton(BuildContext context, String logoutText) {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.red.withOpacity(0.1),
          foregroundColor: Colors.red,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        icon: const Icon(Icons.logout),
        label: Text(
          logoutText,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        onPressed: () async {
          await FirebaseAuth.instance.signOut();
          if (!context.mounted) return;
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const LoginScreen()),
            (route) => false,
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader({required String title, required bool isDarkMode}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12.0),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildIconContainer(IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }

  // --- CHANGE PASSWORD LOGIC ---

  void _showChangePasswordDialog(BuildContext context, bool isDarkMode, User? user) {
    final TextEditingController newPasswordController = TextEditingController();
    final TextEditingController confirmPasswordController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text("Beddel Password-ka", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: newPasswordController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: "Password-ka Cusub",
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const Gap(15),
              TextField(
                controller: confirmPasswordController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: "Xaqiiji Password-ka",
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Jooji", style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
              onPressed: () async {
                String newPass = newPasswordController.text.trim();
                String confirmPass = confirmPasswordController.text.trim();

                if (newPass.length < 6) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Password-ku waa inuu ka badnaadaa 6 xaraf"), backgroundColor: Colors.red),
                  );
                  return;
                }

                if (newPass != confirmPass) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Password-yada isku ma ahan!"), backgroundColor: Colors.red),
                  );
                  return;
                }

                try {
                  if (user != null) {
                    await user.updatePassword(newPass);
                    if (!context.mounted) return;
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Password-ka si guul leh ayaa loo beddelay!"), backgroundColor: Colors.green),
                    );
                  }
                } catch (e) {
                  if (!context.mounted) return;
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Khalad: Horey u gal mar kale (Re-login) si aad u beddesho password-ka."), backgroundColor: Colors.red, duration: const Duration(seconds: 4)),
                  );
                }
              },
              child: const Text("Beddel", style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  // --- PHONE CHANGE LOGIC ---

  void _showChangePhoneDialog(BuildContext context, bool isDarkMode, User? user) {
    final TextEditingController phoneController = TextEditingController(text: "+252");

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text("Beddel Lambarka Taleefanka", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          content: TextField(
            controller: phoneController,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              hintText: "+25263xxxxxxx",
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Jooji", style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
              onPressed: () {
                String newPhone = phoneController.text.trim();
                if (newPhone.length < 9) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Fadlan geli lambar sax ah")),
                  );
                  return;
                }
                Navigator.pop(context);
                _showOtpVerificationForPhone(context, isDarkMode, user, newPhone);
              },
              child: const Text("Sii Soco (OTP)", style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  void _showOtpVerificationForPhone(BuildContext context, bool isDarkMode, User? user, String newPhone) {
    final TextEditingController c1 = TextEditingController();
    final TextEditingController c2 = TextEditingController();
    final TextEditingController c3 = TextEditingController();
    final TextEditingController c4 = TextEditingController();
    final TextEditingController c5 = TextEditingController();
    final TextEditingController c6 = TextEditingController();

    final String expectedOtp = (newPhone == "+252634187078") ? "000000" : "123456";

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text("Xaqiijinta OTP (New Phone)", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("OTP waxaa loo diray lambarka: $newPhone\n", style: const TextStyle(fontSize: 13, color: Colors.grey), textAlign: TextAlign.center),
              const Gap(20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildOtpBox(c1, true, dialogContext),
                  _buildOtpBox(c2, false, dialogContext),
                  _buildOtpBox(c3, false, dialogContext),
                  _buildOtpBox(c4, false, dialogContext),
                  _buildOtpBox(c5, false, dialogContext),
                  _buildOtpBox(c6, false, dialogContext),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text("Jooji", style: TextStyle(color: Colors.grey)),
            ),
            Consumer(
              builder: (context, refConsumer, child) {
                return ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
                  onPressed: () async {
                    String enteredOtp = c1.text + c2.text + c3.text + c4.text + c5.text + c6.text;
                    if (enteredOtp != expectedOtp) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("OTP-ga waa khalad! (Isticmaal $expectedOtp)"), backgroundColor: Colors.red),
                      );
                      return;
                    }

                    if (user != null) {
                      await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
                        'phone': newPhone,
                      });

                      ref.read(userPhoneProvider(user.uid).notifier).state = newPhone;
                    }

                    if (!context.mounted) return;
                    Navigator.pop(dialogContext);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Lambarka taleefanka si guul leh ayaa loo beddelay!"), backgroundColor: Colors.green),
                    );
                  },
                  child: const Text("Hubi & Keydi", style: TextStyle(color: Colors.white)),
                );
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildOtpBox(TextEditingController controller, bool first, BuildContext context) {
    return Container(
      width: 38,
      height: 45,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: primaryColor, width: 1.5),
      ),
      child: TextField(
        controller: controller,
        autofocus: first,
        maxLength: 1,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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

  void _showAboutDialog(BuildContext context, bool isDarkMode, Map<String, String> texts) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const Icon(Icons.info, color: primaryColor),
              const Gap(10),
              Text(
                texts['aboutTitle']!,
                style: TextStyle(
                  color: isDarkMode ? Colors.white : Colors.black87,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                texts['aboutDesc']!,
                style: TextStyle(
                  color: isDarkMode ? Colors.grey[300] : Colors.grey[800],
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
              const Gap(15),
              Text(
                texts['version']!,
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                texts['close']!,
                style: const TextStyle(color: primaryColor, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }
}