import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sarifle/views/theme_provider.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);
    final isDark = themeMode == ThemeMode.dark;

    return Scaffold(
      appBar: AppBar(
        backgroundColor:
            const Color.fromARGB(255, 105, 28, 84), // 💜 Violet AppBar
        title: const Text(
          "Settings",
          style: TextStyle(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Appearance",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color.fromARGB(255, 151, 36, 118), // 💜 Violet title
              ),
            ),

            const SizedBox(height: 12),

            // ************ DARK MODE CARD ************
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 3,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: ListTile(
                  leading: const Icon(Icons.dark_mode,
                      color: Color.fromARGB(255, 138, 25, 121), size: 30),
                  title: const Text(
                    "Dark Mode",
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500),
                  ),
                  trailing: Switch(
                    activeThumbColor: const Color(0xFF6A0DAD),
                    value: isDark,
                    onChanged: (value) {
                      ref.read(themeProvider.notifier).toggleTheme(value);
                    },
                  ),
                ),
              ),
            ),

            const SizedBox(height: 25),

            // ************ ANOTHER SECTION ************
            const Text(
              "Account",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color.fromARGB(255, 127, 35, 114),
              ),
            ),

            const SizedBox(height: 12),

            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: const ListTile(
                leading: Icon(Icons.person,
                    color: Color.fromARGB(255, 165, 31, 152), size: 30),
                title: Text(
                  "Profile",
                  style: TextStyle(fontSize: 17),
                ),
                trailing: Icon(Icons.arrow_forward_ios, size: 18),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
