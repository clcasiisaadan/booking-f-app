import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sarifle/constants/themes.dart';
import 'package:sarifle/views/adminProvider.dart';
import 'package:sarifle/model/product_model.dart';
import 'package:sarifle/controllers/product_controller.dart';
import 'package:sarifle/views/Login Screen.dart';
import 'package:sarifle/views/detail_page.dart';
import 'package:sarifle/views/contact_page.dart';
import 'package:sarifle/views/EcommerceProfile.dart';
import 'package:sarifle/views/Signup Screen.dart';
import '../widgets/ads_banner_widget.dart';
import '../widgets/card_widget.dart';

// --- WhatsApp OTP Helpers ---
const String kWaCloudPhoneNumberId = "";
const String kWaCloudToken = "";

String generateWhatsAppOtpCode() {
  final rng = Random.secure();
  return (100000 + rng.nextInt(900000)).toString();
}

String normalizeWhatsAppPhoneNumber(String rawPhone) {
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

Future<bool> sendWhatsAppOtpCode(
  BuildContext context, {
  required String rawPhone,
  required String otpCode,
}) async {
  final normalizedPhone = normalizeWhatsAppPhoneNumber(rawPhone);
  if (normalizedPhone.length < 9) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Fadlan geli number WhatsApp ah oo sax ah (t.o. +25263xxxxxxx)."),
        backgroundColor: Colors.redAccent,
      ),
    );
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
              content: Text("WhatsApp OTP waxaa loogu diray +$normalizedPhone"),
              backgroundColor: const Color(0xFF2E7D32),
            ),
          );
        }
        return true;
      }
    } catch (_) {}
  }

  final waUrl = Uri.parse(
    "https://wa.me/$normalizedPhone?text=${Uri.encodeComponent(message)}",
  );

  try {
    if (await canLaunchUrl(waUrl)) {
      await launchUrl(waUrl, mode: LaunchMode.externalApplication);
      return true;
    }
  } catch (_) {}

  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("WhatsApp OTP Code: $otpCode (+$normalizedPhone)"),
        backgroundColor: const Color(0xFF2E7D32),
      ),
    );
  }
  return true;
}

Future<bool> verifyWhatsAppOtpModal(
  BuildContext context, {
  required String rawPhone,
  required String expectedOtp,
}) async {
  final normalizedPhone = normalizeWhatsAppPhoneNumber(rawPhone);
  final controllers = List.generate(6, (_) => TextEditingController());
  final nodes = List.generate(6, (_) => FocusNode());
  String currentOtp = expectedOtp;
  bool isResending = false;

  final verified = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          String readCode() => controllers.map((c) => c.text.trim()).join();

          return Scaffold(
            backgroundColor: const Color(0xFF2E7D32),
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
                        "WhatsApp Security Verification",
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
                      children: List.generate(6, (idx) {
                        return SizedBox(
                          width: 46,
                          height: 54,
                          child: TextField(
                            controller: controllers[idx],
                            focusNode: nodes[idx],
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
                            onChanged: (val) {
                              if (val.isNotEmpty && idx < 5) {
                                nodes[idx + 1].requestFocus();
                              } else if (val.isEmpty && idx > 0) {
                                nodes[idx - 1].requestFocus();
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
                          foregroundColor: const Color(0xFF2E7D32),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(26),
                          ),
                        ),
                        onPressed: () async {
                          final code = readCode();
                          if (code.length < 6) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Fadlan dhammaystir 6-da digit."),
                                backgroundColor: Colors.redAccent,
                              ),
                            );
                            return;
                          }
                          if (code == currentOtp) {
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
                          "VERIFY OTP",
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
                                final fresh = generateWhatsAppOtpCode();
                                currentOtp = fresh;
                                await sendWhatsAppOtpCode(
                                  context,
                                  rawPhone: '+$normalizedPhone',
                                  otpCode: fresh,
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

  for (final c in controllers) {
    c.dispose();
  }
  for (final n in nodes) {
    n.dispose();
  }

  return verified ?? false;
}

// Helper si qiimaha looga saaro $ loona raaciyo SLSH
String formatPriceSlsh(dynamic priceValue) {
  if (priceValue == null) return "0 SLSH";
  final cleaned = priceValue
      .toString()
      .replaceAll('\$', '')
      .replaceAll('SLSH', '')
      .replaceAll('SL SH', '')
      .trim();
  if (cleaned.isEmpty) return "0 SLSH";
  return "$cleaned SL SH";
}

// --- Booking Model ---
class BookingModel {
  final String id;
  final String stadiumName;
  final String userName;
  final String userEmail;
  final String userId;
  final String phone;
  final String date;
  final String slot;
  final String price;
  final String status;
  final Timestamp? createdAt;

  BookingModel({
    required this.id,
    required this.stadiumName,
    required this.userName,
    required this.userEmail,
    required this.userId,
    required this.phone,
    required this.date,
    required this.slot,
    required this.price,
    required this.status,
    this.createdAt,
  });

  factory BookingModel.fromMap(Map<String, dynamic> map, String documentId) {
    return BookingModel(
      id: documentId,
      stadiumName: map['stadiumName'] ?? map['productName'] ?? 'Garoonka',
      userName: map['userName'] ?? map['name'] ?? 'Macmiil',
      userEmail: map['userEmail'] ?? map['email'] ?? '',
      userId: map['userId'] ?? map['uid'] ?? '',
      phone: map['phone'] ?? '',
      date: map['date'] ?? map['bookingDate'] ?? map['taariikhda'] ?? '',
      slot: map['slot'] ??
          map['timeSlot'] ??
          map['time'] ??
          map['bookingTime'] ??
          '',
      price: map['price']
              ?.toString()
              .replaceAll('\$', '')
              .replaceAll('SLSH', '')
              .replaceAll('SL SH', '')
              .trim() ??
          map['totalPrice']
              ?.toString()
              .replaceAll('\$', '')
              .replaceAll('SLSH', '')
              .replaceAll('SL SH', '')
              .trim() ??
          '0',
      status: map['status'] ?? 'Confirmed / Booked',
      createdAt: map['createdAt'] as Timestamp?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'stadiumName': stadiumName,
      'userName': userName,
      'userEmail': userEmail,
      'userId': userId,
      'phone': phone,
      'date': date,
      'slot': slot,
      'price': price
          .replaceAll('\$', '')
          .replaceAll('SLSH', '')
          .replaceAll('SL SH', '')
          .trim(),
      'currency': 'SL SH',
      'status': status,
      'createdAt': createdAt ?? FieldValue.serverTimestamp(),
    };
  }
}

// --- Booking Controller ---
class BookingController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> createBooking({
    required String stadiumName,
    required String userName,
    required String userEmail,
    required String userId,
    required String phone,
    required String date,
    required String slot,
    required String price,
    required String status,
  }) async {
    await _firestore.collection('bookings').add({
      'stadiumName': stadiumName,
      'userName': userName,
      'userEmail': userEmail,
      'userId': userId,
      'phone': phone,
      'date': date,
      'slot': slot,
      'price': price
          .replaceAll('\$', '')
          .replaceAll('SLSH', '')
          .replaceAll('SL SH', '')
          .trim(),
      'currency': 'SL SH',
      'status': status,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteBooking(String docId) async {
    await _firestore.collection('bookings').doc(docId).delete();
  }

  Stream<QuerySnapshot> streamUserBookings() {
    return _firestore
        .collection('bookings')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Stream<QuerySnapshot> streamAllBookings() {
    return _firestore
        .collection('bookings')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }
}

final bookingControllerProvider =
    Provider<BookingController>((ref) => BookingController());

// --- Providers ---
final currentIndexProvider = StateProvider<int>((ref) => 0);
final isAdminProvider = StateProvider<bool>((ref) => false);
final selectedCategoryProvider = StateProvider<String>((ref) => 'All');
final isExpandedProvider = StateProvider<bool>((ref) => false);
final sliderCurrentIndexProvider = StateProvider<int>((ref) => 0);
final selectedCityProvider = StateProvider<String?>((ref) => 'All');
final selectedNeighborhoodProvider = StateProvider<String?>((ref) => 'All');
final currentAdminStadiumProvider = StateProvider<String?>((ref) => null);

final themeModeProvider = StateProvider<bool>((ref) => false);
final languageProvider = StateProvider<bool>((ref) => false);

// --- Local Notification Plugin Instance ---
final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

const Color kPrimaryColor = Color(0xFF2E7D32);
const Color kPrimaryLight = Color(0xFF4CAF50);
const Color kAccentColor = Color(0xFF81C784);
const Color kBackgroundColor = Color(0xFFF8F9FA);

const Color kAdminPrimaryColor = Color(0xFF2E7D32);
const Color kAdminSecondaryColor = Color(0xFF1B5E20);

class CategoryItem {
  final String title;
  final String imageUrl;
  CategoryItem({required this.title, required this.imageUrl});
}

final List<CategoryItem> categoryList = [
  CategoryItem(title: "All", imageUrl: "assets/products/all.jpg"),
  CategoryItem(title: "Football", imageUrl: "assets/products/leg.jpg"),
  CategoryItem(title: "basketball", imageUrl: "assets/products/hand.jpg"),
];

class HomePage2 extends ConsumerStatefulWidget {
  const HomePage2({super.key});

  @override
  ConsumerState<HomePage2> createState() => _HomePage2State();
}

class _HomePage2State extends ConsumerState<HomePage2> {
  final PageController _pageController = PageController();
  Timer? _timer;
  StreamSubscription<QuerySnapshot>? _notificationSubscription;
  int _lastSliderLength = 0;

  @override
  void initState() {
    super.initState();
    _initializeLocalNotifications();
    _setupNotificationsListener();
  }

  void _initializeLocalNotifications() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);

    await flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        debugPrint("Notification payload clicked: ${response.payload}");
        if (mounted) {
          _showNotificationsBottomSheet(context);
        }
      },
    );
  }

  void _setupNotificationsListener() {
    bool isFirstCheck = true;

    _notificationSubscription = FirebaseFirestore.instance
        .collection('notifications')
        .orderBy('createdAt', descending: true)
        .limit(1)
        .snapshots()
        .listen((snapshot) {
      if (snapshot.docs.isNotEmpty) {
        final docData = snapshot.docs.first.data() as Map<String, dynamic>;

        if (isFirstCheck) {
          isFirstCheck = false;
          return;
        }

        final title = docData['title'] ?? 'Ogeysiis Cusub!';
        final message =
            docData['message'] ?? 'Waxaa jira ogeysiis cusub oo app-ka ah.';

        _showLocalNotification(title, message);
      }
    });
  }

  Future<void> _showLocalNotification(String title, String body) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'garoon_plus_channel_id',
      'Garoon Plus Notifications',
      channelDescription: 'Ogeysiisyada app-ka iyo bookings-ka',
      importance: Importance.max,
      priority: Priority.high,
      ticker: 'ticker',
    );

    const NotificationDetails platformChannelSpecifics =
        NotificationDetails(android: androidPlatformChannelSpecifics);

    await flutterLocalNotificationsPlugin.show(
      DateTime.now().millisecond,
      title,
      body,
      platformChannelSpecifics,
      payload: 'general_notification',
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    _notificationSubscription?.cancel();
    super.dispose();
  }

  void _startTimer(int length) {
    if (_timer != null && _timer!.isActive && _lastSliderLength == length) {
      return;
    }
    _lastSliderLength = length;
    _timer?.cancel();
    if (length <= 1) return;

    _timer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (!mounted) return;
      if (_pageController.hasClients) {
        final currentIndex = ref.read(sliderCurrentIndexProvider);
        int nextIndex = currentIndex + 1;
        if (nextIndex >= length) {
          nextIndex = 0;
        }
        _pageController.animateToPage(
          nextIndex,
          duration: const Duration(milliseconds: 600),
          curve: Curves.fastOutSlowIn,
        );
      }
    });
  }

  ImageProvider? _resolveBannerImage(String imageUrl) {
    final trimmed = imageUrl.trim();
    if (trimmed.isEmpty) return null;

    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return NetworkImage(trimmed);
    }

    final file = File(trimmed);
    if (file.existsSync()) {
      return FileImage(file);
    }

    return null;
  }

  Future<void> _launchWhatsApp(BuildContext context) async {
    const String phoneNumber = "252636229379";
    final String url = "https://wa.me/$phoneNumber";
    final Uri uri = Uri.parse(url);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint("WhatsApp Error: $e");
    }
  }

  Future<void> _clearAllNotifications(BuildContext context) async {
    try {
      final collection = FirebaseFirestore.instance.collection('notifications');
      final snapshots = await collection.get();
      for (var doc in snapshots.docs) {
        await doc.reference.delete();
      }
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Ogeysiisyada waa la tirtiray")),
      );
    } catch (e) {
      debugPrint("Error clearing notifications: $e");
    }
  }

  void _showNotificationsBottomSheet(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final userEmail = currentUser?.email?.trim().toLowerCase() ?? '';
    final userId = currentUser?.uid ?? '';
    final bookingController = ref.read(bookingControllerProvider);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.75,
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const Gap(15),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Ogeysiisyadaada",
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: kPrimaryColor),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.delete_sweep_rounded,
                            color: Colors.redAccent),
                        tooltip: "Clear Notifications",
                        onPressed: () {
                          _clearAllNotifications(context);
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ],
              ),
              const Divider(height: 20),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('notifications')
                      .orderBy('createdAt', descending: true)
                      .snapshots(),
                  builder: (context, generalSnapshot) {
                    return StreamBuilder<QuerySnapshot>(
                      stream: bookingController.streamAllBookings(),
                      builder: (context, bookingSnapshot) {
                        if (generalSnapshot.connectionState ==
                                ConnectionState.waiting &&
                            bookingSnapshot.connectionState ==
                                ConnectionState.waiting) {
                          return const Center(
                              child: CircularProgressIndicator(
                                  color: kPrimaryColor));
                        }

                        final combinedList = [];

                        if (generalSnapshot.hasData) {
                          for (var doc in generalSnapshot.data!.docs) {
                            final data = doc.data() as Map<String, dynamic>;
                            combinedList.add({
                              'title': data['title'] ?? 'Ogeysiis Cusub',
                              'message': data['message'] ?? '',
                              'createdAt': data['createdAt'],
                              'type': 'general',
                            });
                          }
                        }

                        if (bookingSnapshot.hasData && currentUser != null) {
                          for (var doc in bookingSnapshot.data!.docs) {
                            final booking = BookingModel.fromMap(
                                doc.data() as Map<String, dynamic>, doc.id);

                            bool isMyBooking = (userId.isNotEmpty &&
                                    booking.userId == userId) ||
                                (userEmail.isNotEmpty &&
                                    booking.userEmail.toLowerCase() ==
                                        userEmail);

                            if (isMyBooking) {
                              combinedList.add({
                                'title': 'Booking ${booking.status}',
                                'message':
                                    'Garoonka "${booking.stadiumName}" ee taariikhdu aheyd ${booking.date} (${booking.slot}) waa la xaqiijiyay!',
                                'createdAt': booking.createdAt,
                                'type': 'booking',
                              });
                            }
                          }
                        }

                        combinedList.sort((a, b) {
                          Timestamp? tA = a['createdAt'] as Timestamp?;
                          Timestamp? tB = b['createdAt'] as Timestamp?;
                          if (tA == null && tB == null) return 0;
                          if (tA == null) return 1;
                          if (tB == null) return -1;
                          return tB.compareTo(tA);
                        });

                        if (combinedList.isEmpty) {
                          return const Center(
                            child: Text("Weli ogeysiis lama helin.",
                                style: TextStyle(
                                    color: Colors.grey, fontSize: 15)),
                          );
                        }

                        return ListView.builder(
                          physics: const BouncingScrollPhysics(),
                          itemCount: combinedList.length,
                          itemBuilder: (context, index) {
                            final item = combinedList[index];
                            final title = item['title'];
                            final message = item['message'];
                            final type = item['type'];

                            String timeStr = '';
                            if (item['createdAt'] != null &&
                                item['createdAt'] is Timestamp) {
                              final dt =
                                  (item['createdAt'] as Timestamp).toDate();
                              timeStr =
                                  "${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}";
                            }

                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: type == 'booking'
                                    ? const Color(0xFFE8F5E9).withOpacity(0.5)
                                    : const Color(0xFFF8F9FA),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.grey.shade200),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: kPrimaryColor.withOpacity(0.1),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          type == 'booking'
                                              ? Icons.bookmark_added_rounded
                                              : Icons
                                                  .notifications_active_rounded,
                                          size: 18,
                                          color: kPrimaryColor,
                                        ),
                                      ),
                                      const Gap(10),
                                      Expanded(
                                        child: Text(
                                          title,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 15,
                                              color: kPrimaryColor),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Gap(8),
                                  Text(message,
                                      style: const TextStyle(
                                          color: Colors.black87,
                                          fontSize: 13,
                                          height: 1.3)),
                                  if (timeStr.isNotEmpty) ...[
                                    const Gap(8),
                                    Text(timeStr,
                                        style: const TextStyle(
                                            color: Colors.grey, fontSize: 11)),
                                  ],
                                ],
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<ProductModel> allProducts = ref.watch(productNotifierProvider);
    final currentIndex = ref.watch(currentIndexProvider);
    final isAdmin = ref.watch(isAdminProvider);
    final selectedCategory = ref.watch(selectedCategoryProvider);
    final isExpanded = ref.watch(isExpandedProvider);

    final List<String> cities = [
      'All',
      'Hargeisa',
      'Burco',
      'Bosaso',
      'Mogadishu'
    ];
    final List<String> neighborhoods = [
      'All',
      'Jigjiga Yar',
      'Badda Asaasiga',
      'Masalaha',
      'Goljano',
      'Jemecada'
    ];

    String? selectedCity = ref.watch(selectedCityProvider);
    if (selectedCity == null || !cities.contains(selectedCity)) {
      selectedCity = 'All';
    }

    String? selectedNeighborhood = ref.watch(selectedNeighborhoodProvider);
    if (selectedNeighborhood == null ||
        !neighborhoods.contains(selectedNeighborhood)) {
      selectedNeighborhood = 'All';
    }

    final List<ProductModel> filteredProducts = allProducts.where((product) {
      final String prodCategory = product.category;
      final String prodCity = product.city;
      final String prodNeighborhood = product.neighborhood;
      final String prodLongDesc = product.longDescription;

      final matchesCategory = selectedCategory.trim().toLowerCase() == 'all' ||
          prodCategory.trim().toLowerCase() ==
              selectedCategory.trim().toLowerCase();

      final matchesCity = selectedCity == 'All' ||
          prodCity.trim().toLowerCase() == selectedCity!.trim().toLowerCase();

      final matchesNeighborhood = selectedNeighborhood == 'All' ||
          prodNeighborhood.trim().toLowerCase() ==
              selectedNeighborhood!.trim().toLowerCase() ||
          prodLongDesc
              .toLowerCase()
              .contains(selectedNeighborhood!.trim().toLowerCase());

      return matchesCategory && matchesCity && matchesNeighborhood;
    }).toList();

    final List<Widget> screens = [
      _buildHomeContent(context, ref, filteredProducts, isAdmin, allProducts,
          cities, neighborhoods, selectedCity, selectedNeighborhood),
      const UserBookingHistoryPageContent(),
      const OurStoreLottieApp(),
      const SettingsScreen(),
    ];

    return Scaffold(
      backgroundColor: kBackgroundColor,
      appBar: _buildAppBar(context, ref, isAdmin),
      drawer: _buildDrawer(context, ref, isAdmin),
      body: screens[currentIndex < screens.length ? currentIndex : 0],
      floatingActionButton: (currentIndex == 0)
          ? GestureDetector(
              onTap: () {
                if (!isExpanded) {
                  ref.read(isExpandedProvider.notifier).state = true;
                  Future.delayed(const Duration(seconds: 5), () {
                    ref.read(isExpandedProvider.notifier).state = false;
                  });
                } else {
                  _launchWhatsApp(context);
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeInOut,
                height: 56,
                width: isExpanded ? 180 : 56,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [Color(0xFF2E7D32), Color(0xFF1B5E20)]),
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF2E7D32).withOpacity(0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.chat_bubble_rounded,
                        color: Colors.white, size: 26),
                    if (isExpanded) ...[
                      const Gap(8),
                      const Flexible(
                        child: Text(
                          "Cabasho",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            )
          : null,
      bottomNavigationBar: _buildBottomNavBar(ref, currentIndex),
    );
  }

  Widget _buildHomeContent(
    BuildContext context,
    WidgetRef ref,
    List<ProductModel> products,
    bool isAdmin,
    List<ProductModel> allProducts,
    List<String> cities,
    List<String> neighborhoods,
    String? selectedCity,
    String? selectedNeighborhood,
  ) {
    final selectedCategory = ref.watch(selectedCategoryProvider);
    final sliderIndex = ref.watch(sliderCurrentIndexProvider);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Gap(15),
          StreamBuilder<QuerySnapshot>(
            stream:
                FirebaseFirestore.instance.collection('banners').snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const AdsBannerWidget();
              }

              final docs = snapshot.data!.docs;
              final sliderItems = <Map<String, dynamic>>[];

              for (var doc in docs) {
                final data = doc.data() as Map<String, dynamic>;
                final bannerTitle = data['title'] ?? data['name'] ?? '';
                final message = data['message'] ?? data['description'] ?? '';

                List<dynamic> imageUrlsDyn = data['imageUrls'] ?? [];
                List<dynamic> titlesDyn = data['titles'] ?? [];

                if (imageUrlsDyn.isEmpty) {
                  if (data['imageUrl'] != null &&
                      data['imageUrl'].toString().isNotEmpty) {
                    imageUrlsDyn = [data['imageUrl']];
                  } else if (data['image'] != null &&
                      data['image'].toString().isNotEmpty) {
                    imageUrlsDyn = [data['image']];
                  }
                }

                for (int i = 0; i < imageUrlsDyn.length; i++) {
                  final imgUrl = imageUrlsDyn[i];
                  if (imgUrl != null && imgUrl.toString().trim().isNotEmpty) {
                    String slideTitle = bannerTitle.toString();
                    if (titlesDyn.isNotEmpty &&
                        i < titlesDyn.length &&
                        titlesDyn[i] != null &&
                        titlesDyn[i].toString().trim().isNotEmpty) {
                      slideTitle = titlesDyn[i].toString();
                    } else if (imageUrlsDyn.length > 1) {
                      slideTitle = "$bannerTitle - Slide ${i + 1}";
                    }

                    sliderItems.add({
                      'title': slideTitle,
                      'message': message.toString(),
                      'image': imgUrl.toString().trim(),
                    });
                  }
                }
              }

              if (sliderItems.isEmpty) {
                return const AdsBannerWidget();
              }

              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) {
                  _startTimer(sliderItems.length);
                }
              });

              final safeSliderIndex =
                  sliderIndex < sliderItems.length ? sliderIndex : 0;

              return Column(
                children: [
                  SizedBox(
                    height: 190,
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: sliderItems.length,
                      onPageChanged: (index) {
                        ref.read(sliderCurrentIndexProvider.notifier).state =
                            index;
                      },
                      itemBuilder: (context, index) {
                        final item = sliderItems[index];
                        final title = item['title']!;
                        final message = item['message']!;
                        final imageUrl = item['image']!;
                        final ImageProvider? resolvedImage =
                            _resolveBannerImage(imageUrl);

                        return Container(
                          margin: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            gradient: resolvedImage == null
                                ? const LinearGradient(
                                    colors: [kPrimaryColor, kPrimaryLight],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  )
                                : null,
                            image: resolvedImage != null
                                ? DecorationImage(
                                    image: resolvedImage,
                                    fit: BoxFit.cover,
                                    onError: (_, __) {},
                                  )
                                : null,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.12),
                                blurRadius: 10,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Stack(
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(24),
                                  gradient: LinearGradient(
                                    colors: [
                                      Colors.black.withOpacity(0.7),
                                      Colors.transparent
                                    ],
                                    begin: Alignment.bottomCenter,
                                    end: Alignment.topCenter,
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    if (title.isNotEmpty)
                                      Text(
                                        title,
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    if (message.isNotEmpty) ...[
                                      const Gap(4),
                                      Text(
                                        message,
                                        style: const TextStyle(
                                            color: Colors.white70,
                                            fontSize: 13),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const Gap(12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(sliderItems.length, (index) {
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: safeSliderIndex == index ? 24 : 8,
                        height: 8,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          color: safeSliderIndex == index
                              ? kPrimaryColor
                              : kPrimaryColor.withOpacity(0.3),
                        ),
                      );
                    }),
                  ),
                ],
              );
            },
          ),
          const Gap(20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Dooro Magaalada',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey,
                        ),
                      ),
                      const Gap(6),
                      Container(
                        height: 52,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(
                              color: kPrimaryColor.withOpacity(0.3),
                              width: 1.5),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                                color: Colors.black.withOpacity(0.02),
                                blurRadius: 4,
                                offset: const Offset(0, 2)),
                          ],
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: selectedCity,
                            isExpanded: true,
                            icon: const Icon(Icons.keyboard_arrow_down_rounded,
                                color: kPrimaryColor),
                            items: cities.map((city) {
                              return DropdownMenuItem(
                                  value: city,
                                  child: Text(city,
                                      style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600)));
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                ref.read(selectedCityProvider.notifier).state =
                                    val;
                              }
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Gap(12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Dooro Xaafadda',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey,
                        ),
                      ),
                      const Gap(6),
                      Container(
                        height: 52,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(
                              color: kPrimaryColor.withOpacity(0.3),
                              width: 1.5),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                                color: Colors.black.withOpacity(0.02),
                                blurRadius: 4,
                                offset: const Offset(0, 2)),
                          ],
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: selectedNeighborhood,
                            isExpanded: true,
                            icon: const Icon(Icons.keyboard_arrow_down_rounded,
                                color: kPrimaryColor),
                            items: neighborhoods.map((nh) {
                              return DropdownMenuItem(
                                  value: nh,
                                  child: Text(nh,
                                      style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600)));
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                ref
                                    .read(selectedNeighborhoodProvider.notifier)
                                    .state = val;
                              }
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Gap(24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              height: 95,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: categoryList.length,
                itemBuilder: (context, index) {
                  final item = categoryList[index];
                  final isSelected = selectedCategory == item.title;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: 80,
                    margin: const EdgeInsets.only(right: 10),
                    child: GestureDetector(
                      onTap: () => ref
                          .read(selectedCategoryProvider.notifier)
                          .state = item.title,
                      child: Column(
                        children: [
                          Container(
                            height: 56,
                            width: 56,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: isSelected
                                  ? const LinearGradient(
                                      colors: [kPrimaryColor, kPrimaryLight])
                                  : null,
                              color: isSelected ? null : Colors.white,
                              boxShadow: [
                                BoxShadow(
                                  color: isSelected
                                      ? kPrimaryColor.withOpacity(0.3)
                                      : Colors.black.withOpacity(0.05),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: Image.asset(
                                item.imageUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    Icon(Icons.category,
                                        color: isSelected
                                            ? Colors.white
                                            : Colors.grey),
                              ),
                            ),
                          ),
                          const Gap(6),
                          Text(item.title,
                              style: TextStyle(
                                  fontSize: 12,
                                  color: isSelected
                                      ? kPrimaryColor
                                      : Colors.black87,
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.w500),
                              textAlign: TextAlign.center,
                              overflow: TextOverflow.ellipsis),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const Gap(15),
          _sectionHeader('$selectedCategory Hot Deals'),
          const Gap(12),
          products.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                  child: Text("Hadda alaab ma taalo filter-kan",
                      style: TextStyle(color: Colors.grey, fontSize: 14)),
                )
              : SizedBox(
                  height: 285,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: products.length,
                    itemBuilder: (_, index) {
                      final product = products[index];
                      final globalIndex = allProducts.indexOf(product);
                      return Container(
                          width: 200,
                          margin: const EdgeInsets.only(right: 15),
                          child: ProductCardWidget(productIndex: globalIndex));
                    },
                  ),
                ),
          const Gap(25),
          _sectionHeader('All Products'),
          const Gap(15),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: products.isEmpty
                ? const SizedBox()
                : MasonryGridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: products.length,
                    gridDelegate:
                        const SliverSimpleGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2),
                    mainAxisSpacing: 15,
                    crossAxisSpacing: 15,
                    itemBuilder: (_, index) {
                      final product = products[index];
                      final globalIndex = allProducts.indexOf(product);
                      return GestureDetector(
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) =>
                                    DetailsPage(getIndex: globalIndex))),
                        child: ProductCardWidget(productIndex: globalIndex),
                      );
                    },
                  ),
          ),
          const Gap(30),
        ],
      ),
    );
  }

  Widget _buildDrawer(BuildContext context, WidgetRef ref, bool isAdmin) {
    final user = FirebaseAuth.instance.currentUser;

    String displayName = "Guest User";
    if (user != null) {
      if (user.displayName != null && user.displayName!.trim().isNotEmpty) {
        displayName = user.displayName!;
      } else if (user.email != null && user.email!.contains('@')) {
        displayName = user.email!.split('@').first;
      }
    }

    return Drawer(
      backgroundColor: Colors.white,
      child: Column(
        children: [
          Container(
            padding:
                const EdgeInsets.only(top: 60, left: 20, right: 20, bottom: 30),
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [kPrimaryColor, kPrimaryLight]),
              borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(30),
                  bottomRight: Radius.circular(30)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CircleAvatar(
                  radius: 38,
                  backgroundColor: Colors.white,
                  child: CircleAvatar(
                    radius: 36,
                    backgroundColor: kPrimaryColor,
                    child: Icon(Icons.person_rounded,
                        size: 45, color: Colors.white),
                  ),
                ),
                const Gap(15),
                Text(displayName,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold)),
                const Gap(4),
                Text(user?.email ?? "Fadlan soo gal si aad akoon u yeelato",
                    style:
                        const TextStyle(color: Colors.white70, fontSize: 13)),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              children: [
                _customDrawerItem(context, ref, Icons.home_rounded, "Home", 0),
                _customDrawerItem(context, ref, Icons.history_rounded,
                    "Booking Historyga", 1),
                _customDrawerItem(
                    context, ref, Icons.support_agent_rounded, "Support", 2),
                if (isAdmin) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Text("MAAMULKA",
                        style: TextStyle(
                            color: Colors.grey,
                            fontSize: 11,
                            fontWeight: FontWeight.bold)),
                  ),
                  _customDrawerItem(context, ref, Icons.view_carousel_rounded,
                      "Maamul Xayeysiisyada", 99,
                      isSpecial: true, page: const AdminBannersPage()),
                  _customDrawerItem(context, ref, Icons.sports_soccer_rounded,
                      "Maamul Garoomada", 99,
                      isSpecial: true, page: const AdminStadiumsPage()),
                  _customDrawerItem(context, ref, Icons.bookmark_added_rounded,
                      "Maamul Bookings", 99,
                      isSpecial: true, page: const AdminAllBookingsPage()),
                ],
                const Divider(height: 20),
                _customDrawerItem(
                    context, ref, Icons.settings_rounded, "Settings", 3),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: ListTile(
              onTap: () async {
                if (user != null) {
                  await FirebaseAuth.instance.signOut();
                }
                if (!context.mounted) return;
                Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const LoginScreen()),
                    (route) => false);
              },
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              tileColor: Colors.red.withOpacity(0.05),
              leading:
                  const Icon(Icons.logout_rounded, color: Colors.redAccent),
              title: Text(user != null ? "Logout" : "Login / Sign Up",
                  style: const TextStyle(
                      color: Colors.redAccent, fontWeight: FontWeight.bold)),
            ),
          ),
          const Gap(10),
        ],
      ),
    );
  }

  Widget _customDrawerItem(BuildContext context, WidgetRef ref, IconData icon,
      String title, int index,
      {bool isSpecial = false, Widget? page}) {
    final currentIndex = ref.watch(currentIndexProvider);
    final isSelected = !isSpecial && currentIndex == index;
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      child: ListTile(
        onTap: () {
          if (isSpecial && page != null) {
            Navigator.push(
                context, MaterialPageRoute(builder: (context) => page));
          } else {
            ref.read(currentIndexProvider.notifier).state = index;
            if (index == 0)
              ref.read(selectedCategoryProvider.notifier).state = 'All';
            Navigator.pop(context);
          }
        },
        tileColor:
            isSelected ? kPrimaryColor.withOpacity(0.1) : Colors.transparent,
        leading: Icon(icon, color: isSelected ? kPrimaryColor : Colors.black87),
        title: Text(title,
            style: TextStyle(
                color: isSelected ? kPrimaryColor : Colors.black87,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(
      BuildContext context, WidgetRef ref, bool isAdmin) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final userEmail = currentUser?.email?.trim().toLowerCase() ?? '';
    final userId = currentUser?.uid ?? '';
    final bookingController = ref.read(bookingControllerProvider);

    return AppBar(
      backgroundColor: kPrimaryColor,
      elevation: 0,
      centerTitle: false,
      title: const Text("Garoon Plus",
          style: TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20)),
      iconTheme: const IconThemeData(color: Colors.white),
      actions: [
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('notifications')
              .snapshots(),
          builder: (context, generalSnapshot) {
            return StreamBuilder<QuerySnapshot>(
              stream: bookingController.streamAllBookings(),
              builder: (context, bookingSnapshot) {
                int totalCount = 0;

                if (generalSnapshot.hasData) {
                  totalCount += generalSnapshot.data!.docs.length;
                }

                if (bookingSnapshot.hasData && currentUser != null) {
                  for (var doc in bookingSnapshot.data!.docs) {
                    final booking = BookingModel.fromMap(
                        doc.data() as Map<String, dynamic>, doc.id);

                    bool isMyBooking =
                        (userId.isNotEmpty && booking.userId == userId) ||
                            (userEmail.isNotEmpty &&
                                booking.userEmail.toLowerCase() == userEmail);

                    if (isMyBooking) {
                      totalCount++;
                    }
                  }
                }

                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: IconButton(
                    icon: Badge(
                      isLabelVisible: totalCount > 0,
                      label: Text('$totalCount'),
                      backgroundColor: Colors.redAccent,
                      child: const Icon(Icons.notifications_outlined, size: 24),
                    ),
                    onPressed: () => _showNotificationsBottomSheet(context),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildBottomNavBar(WidgetRef ref, int currentIndex) {
    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, -5)),
        ],
      ),
      child: BottomNavigationBar(
        currentIndex: currentIndex < 4 ? currentIndex : 0,
        onTap: (index) {
          ref.read(currentIndexProvider.notifier).state = index;
          if (index == 0) {
            ref.read(selectedCategoryProvider.notifier).state = 'All';
          }
        },
        backgroundColor: Colors.white,
        selectedItemColor: kPrimaryColor,
        unselectedItemColor: Colors.grey,
        showSelectedLabels: true,
        showUnselectedLabels: true,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Home'),
          BottomNavigationBarItem(
              icon: Icon(Icons.history_rounded),
              activeIcon: Icon(Icons.bookmark_added_rounded),
              label: 'Bookings'),
          BottomNavigationBarItem(
              icon: Icon(Icons.support_agent_outlined),
              activeIcon: Icon(Icons.support_agent_rounded),
              label: 'Support'),
          BottomNavigationBarItem(
              icon: Icon(Icons.settings_outlined),
              activeIcon: Icon(Icons.settings_rounded),
              label: 'Settings'),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Text(
        title,
        style: const TextStyle(
            fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
      ),
    );
  }
}

class UserBookingHistoryPageContent extends ConsumerWidget {
  const UserBookingHistoryPageContent({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookingController = ref.read(bookingControllerProvider);

    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        final currentUser =
            authSnapshot.data ?? FirebaseAuth.instance.currentUser;

        if (currentUser == null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.lock_outline_rounded,
                      size: 56, color: Colors.grey),
                  const Gap(12),
                  const Text(
                    "Fadlan akoon sameyso ama soo gal si aad kaligaa u aragto booking-yadaada.",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey, fontSize: 15),
                  ),
                  const Gap(18),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kPrimaryColor,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12),
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                      );
                    },
                    child: const Text(
                      "Soo Gal (Login)",
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                  const Gap(8),
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const SignupScreen()),
                      );
                    },
                    child: const Text(
                      "Sameyso Akoon Cusub (Sign Up)",
                      style: TextStyle(
                          color: kPrimaryColor, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final userEmail = currentUser.email?.trim().toLowerCase() ?? '';
        final userId = currentUser.uid.trim();
        final userPhone = currentUser.phoneNumber?.trim() ?? '';

        return StreamBuilder<QuerySnapshot>(
          stream: bookingController.streamUserBookings(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                  child: CircularProgressIndicator(color: kPrimaryColor));
            }
            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return const Center(
                child: Text("Weli maadan sameyn wax booking ah.",
                    style: TextStyle(color: Colors.grey, fontSize: 15)),
              );
            }

            final bookings = snapshot.data!.docs.map((doc) {
              return BookingModel.fromMap(
                  doc.data() as Map<String, dynamic>, doc.id);
            }).where((booking) {
              if (booking.userId.trim().isNotEmpty) {
                return booking.userId.trim() == userId;
              }
              if (userEmail.isNotEmpty &&
                  booking.userEmail.trim().toLowerCase() == userEmail) {
                return true;
              }
              if (userPhone.isNotEmpty &&
                  booking.phone.trim().isNotEmpty &&
                  booking.phone.trim() == userPhone) {
                return true;
              }
              return false;
            }).toList();

            if (bookings.isEmpty) {
              return const Center(
                child: Text("Weli maadan sameyn wax booking ah.",
                    style: TextStyle(color: Colors.grey, fontSize: 15)),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              physics: const BouncingScrollPhysics(),
              itemCount: bookings.length,
              itemBuilder: (context, index) {
                final booking = bookings[index];

                String createdTimeString = '';
                if (booking.createdAt != null) {
                  final dt = booking.createdAt!.toDate();
                  createdTimeString =
                      "${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}";
                }

                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 4)),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                booking.stadiumName,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: kPrimaryColor),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.green.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                formatPriceSlsh(booking.price),
                                style: const TextStyle(
                                    color: Colors.green,
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 20),
                        Row(
                          children: [
                            const Icon(Icons.bookmark_added_rounded,
                                size: 16, color: kPrimaryColor),
                            const Gap(8),
                            Text("Xaaladda: ${booking.status}",
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                    color: kPrimaryColor)),
                          ],
                        ),
                        const Gap(10),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F5E9).withOpacity(0.6),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: kPrimaryColor.withOpacity(0.15)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.access_time_filled_rounded,
                                  size: 18, color: kPrimaryColor),
                              const Gap(10),
                              Expanded(
                                child: Text(
                                  "Waqtiga Ciyaarta: ${booking.date} | ${booking.slot}",
                                  style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: kPrimaryColor),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (createdTimeString.isNotEmpty) ...[
                          const Gap(8),
                          Row(
                            children: [
                              const Icon(Icons.access_time_outlined,
                                  size: 15, color: Colors.grey),
                              const Gap(8),
                              Text("Waqtiga la book-gareeyay: $createdTimeString",
                                  style: const TextStyle(
                                      fontSize: 11, color: Colors.grey)),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

class AdminAllBookingsPage extends ConsumerWidget {
  const AdminAllBookingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookingController = ref.read(bookingControllerProvider);

    return Scaffold(
      backgroundColor: kBackgroundColor,
      appBar: AppBar(
        title: const Text("Maamulka Bookings-ka Users-ka",
            style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold)),
        backgroundColor: kPrimaryColor,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: bookingController.streamAllBookings(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
                child: CircularProgressIndicator(color: kPrimaryColor));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text(
                  "Weli ma jiraan wax bookings ah oo ay users-ku sameeyeen.",
                  style: TextStyle(color: Colors.grey)),
            );
          }

          final docs = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            physics: const BouncingScrollPhysics(),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final booking = BookingModel.fromMap(
                  doc.data() as Map<String, dynamic>, doc.id);

              String createdTimeString = '';
              if (booking.createdAt != null) {
                final dt = booking.createdAt!.toDate();
                createdTimeString =
                    "${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}";
              }

              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 4)),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              booking.stadiumName,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: kPrimaryColor),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.green.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              formatPriceSlsh(booking.price),
                              style: const TextStyle(
                                  color: Colors.green,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 20),
                      Row(
                        children: [
                          const Icon(Icons.person_outline_rounded,
                              size: 16, color: Colors.grey),
                          const Gap(8),
                          Text("Magaca: ${booking.userName}",
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 13)),
                        ],
                      ),
                      const Gap(6),
                      Row(
                        children: [
                          const Icon(Icons.email_outlined,
                              size: 16, color: Colors.grey),
                          const Gap(8),
                          Text(
                              "Email/Tel: ${booking.userEmail.isNotEmpty ? booking.userEmail : booking.phone}",
                              style: const TextStyle(
                                  color: Colors.grey, fontSize: 13)),
                        ],
                      ),
                      const Gap(10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F5E9).withOpacity(0.6),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: kPrimaryColor.withOpacity(0.15)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.access_time_filled_rounded,
                                size: 18, color: kPrimaryColor),
                            const Gap(10),
                            Expanded(
                              child: Text(
                                "Waqtiga Ciyaarta: ${booking.date} | ${booking.slot}",
                                style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: kPrimaryColor),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (createdTimeString.isNotEmpty) ...[
                        const Gap(8),
                        Row(
                          children: [
                            const Icon(Icons.access_time_outlined,
                                size: 15, color: Colors.grey),
                            const Gap(8),
                            Text("Waqtiga la book-gareeyay: $createdTimeString",
                                style: const TextStyle(
                                    fontSize: 11, color: Colors.grey)),
                          ],
                        ),
                      ],
                      const Gap(10),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          style: TextButton.styleFrom(
                              foregroundColor: Colors.redAccent),
                          icon: const Icon(Icons.delete_outline_rounded,
                              size: 18),
                          label: const Text("Tirtir Booking-kan"),
                          onPressed: () async {
                            await bookingController.deleteBooking(booking.id);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class AdminBannersPage extends StatefulWidget {
  const AdminBannersPage({super.key});

  @override
  State<AdminBannersPage> createState() => _AdminBannersPageState();
}

class _AdminBannersPageState extends State<AdminBannersPage> {
  final _titleController = TextEditingController();
  final _messageController = TextEditingController();

  final List<TextEditingController> _slideTitleControllers = [
    TextEditingController(),
    TextEditingController(),
    TextEditingController(),
  ];

  final List<String> _imagePaths = ['', '', ''];

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    for (var c in _slideTitleControllers) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickImageFromGallery(
      int index, StateSetter setDialogState) async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      setDialogState(() {
        _imagePaths[index] = image.path;
      });
    }
  }

  void _showBannerDialog({DocumentSnapshot? doc}) {
    if (doc != null) {
      final data = doc.data() as Map<String, dynamic>;
      _titleController.text = data['title'] ?? '';
      _messageController.text = data['message'] ?? '';

      var imageUrls = data['imageUrls'] as List<dynamic>?;
      var slideTitles = data['titles'] as List<dynamic>?;

      for (int i = 0; i < 3; i++) {
        _imagePaths[i] = '';
        _slideTitleControllers[i].clear();
      }

      if (imageUrls != null && imageUrls.isNotEmpty) {
        for (int i = 0; i < 3; i++) {
          if (i < imageUrls.length) {
            _imagePaths[i] = imageUrls[i]?.toString() ?? '';
          }
          if (slideTitles != null && i < slideTitles.length) {
            _slideTitleControllers[i].text = slideTitles[i]?.toString() ?? '';
          }
        }
      } else {
        _imagePaths[0] = data['imageUrl'] ?? data['image'] ?? '';
        _slideTitleControllers[0].text = _titleController.text;
      }
    } else {
      _titleController.clear();
      _messageController.clear();
      for (int i = 0; i < 3; i++) {
        _imagePaths[i] = '';
        _slideTitleControllers[i].clear();
      }
    }

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(doc == null
                ? "Ku Dar Xayeysiis Cusub"
                : "Wax ka bedel Xayeysiiska"),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: _titleController,
                    decoration: InputDecoration(
                      labelText: "Cinwaanka Guud (Main Title)",
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const Gap(12),
                  ...List.generate(3, (index) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(12),
                        color: Colors.grey.shade50,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Slide ${index + 1}",
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: kPrimaryColor)),
                          const Gap(8),
                          TextField(
                            controller: _slideTitleControllers[index],
                            decoration: InputDecoration(
                              labelText: "Cinwaanka Slide-kan ${index + 1}",
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10)),
                              isDense: true,
                            ),
                          ),
                          const Gap(8),
                          InkWell(
                            onTap: () =>
                                _pickImageFromGallery(index, setDialogState),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 12),
                              decoration: BoxDecoration(
                                border: Border.all(
                                    color: Colors.grey.shade400, width: 1.5),
                                borderRadius: BorderRadius.circular(10),
                                color: Colors.white,
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.photo_library_rounded,
                                      color: kPrimaryColor, size: 22),
                                  const Gap(10),
                                  Expanded(
                                    child: Text(
                                      _imagePaths[index].isEmpty
                                          ? "Dooro Sawirka Slide ${index + 1}"
                                          : "Sawirka ${index + 1} waa la doortay (Bedel)",
                                      style: TextStyle(
                                        color: _imagePaths[index].isEmpty
                                            ? Colors.grey[700]
                                            : kPrimaryColor,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                  if (_imagePaths[index].isNotEmpty)
                                    const Icon(Icons.check_circle_rounded,
                                        color: Colors.green, size: 18),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  TextField(
                    controller: _messageController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: "Farriinta / Faahfaahinta",
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child:
                    const Text("Jooji", style: TextStyle(color: Colors.grey)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: kPrimaryColor),
                onPressed: () async {
                  final title = _titleController.text.trim();
                  final message = _messageController.text.trim();

                  final validImagePaths = <String>[];
                  final validTitles = <String>[];

                  for (int i = 0; i < 3; i++) {
                    if (_imagePaths[i].isNotEmpty) {
                      validImagePaths.add(_imagePaths[i]);
                      validTitles.add(
                          _slideTitleControllers[i].text.trim().isNotEmpty
                              ? _slideTitleControllers[i].text.trim()
                              : title);
                    }
                  }

                  if (title.isNotEmpty) {
                    if (doc == null) {
                      await FirebaseFirestore.instance
                          .collection('banners')
                          .add({
                        'title': title,
                        'titles': validTitles,
                        'imageUrls': validImagePaths,
                        'imageUrl': validImagePaths.isNotEmpty
                            ? validImagePaths.first
                            : '',
                        'message': message,
                        'createdAt': FieldValue.serverTimestamp(),
                      });
                    } else {
                      await FirebaseFirestore.instance
                          .collection('banners')
                          .doc(doc.id)
                          .update({
                        'title': title,
                        'titles': validTitles,
                        'imageUrls': validImagePaths,
                        'imageUrl': validImagePaths.isNotEmpty
                            ? validImagePaths.first
                            : '',
                        'message': message,
                      });
                    }
                    if (!context.mounted) return;
                    Navigator.pop(context);
                  }
                },
                child: Text(doc == null ? "Kaydi" : "Cusbooneysii",
                    style: const TextStyle(color: Colors.white)),
              ),
            ],
          );
        },
      ),
    );
  }

  void _deleteBanner(String id) async {
    await FirebaseFirestore.instance.collection('banners').doc(id).delete();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackgroundColor,
      appBar: AppBar(
        title: const Text("Maamulka Xayeysiisyada (Banners)",
            style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold)),
        backgroundColor: kPrimaryColor,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: kPrimaryColor,
        onPressed: () => _showBannerDialog(),
        child: const Icon(Icons.add_rounded, color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('banners')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
                child: CircularProgressIndicator(color: kPrimaryColor));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("Weli xayeysiis lama gelin."));
          }

          final docs = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            physics: const BouncingScrollPhysics(),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;
              final title = data['title'] ?? 'No Title';
              final message = data['message'] ?? '';

              List<dynamic> imageUrlsDyn = data['imageUrls'] ?? [];
              if (imageUrlsDyn.isEmpty &&
                  data['imageUrl'] != null &&
                  data['imageUrl'].toString().isNotEmpty) {
                imageUrlsDyn = [data['imageUrl']];
              }

              return Container(
                margin: const EdgeInsets.only(bottom: 15),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 4)),
                  ],
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(12),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: imageUrlsDyn.isNotEmpty
                        ? (imageUrlsDyn.first.toString().startsWith('http')
                            ? Image.network(imageUrlsDyn.first.toString(),
                                width: 60,
                                height: 60,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    const Icon(Icons.broken_image, size: 40))
                            : Image.file(File(imageUrlsDyn.first.toString()),
                                width: 60,
                                height: 60,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    const Icon(Icons.broken_image, size: 40)))
                        : Container(
                            width: 60,
                            height: 60,
                            color: Colors.grey[200],
                            child: const Icon(Icons.image)),
                  ),
                  title: Text(title,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15)),
                  subtitle: Text(message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style:
                          const TextStyle(fontSize: 13, color: Colors.black54)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_rounded,
                            color: Colors.blueAccent),
                        onPressed: () => _showBannerDialog(doc: doc),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded,
                            color: Colors.redAccent),
                        onPressed: () => _deleteBanner(doc.id),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class AdminStadiumsPage extends StatefulWidget {
  const AdminStadiumsPage({super.key});

  @override
  State<AdminStadiumsPage> createState() => _AdminStadiumsPageState();
}

class _AdminStadiumsPageState extends State<AdminStadiumsPage> {
  final _stadiumNameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();
  final _whatsappController = TextEditingController();
  String _stadiumImagePath = '';

  final List<String> _cities = ['Hargeisa', 'Burco', 'Bosaso', 'Mogadishu'];
  final List<String> _neighborhoods = [
    'Jigjiga Yar',
    'Badda Asaasiga',
    'Masalaha',
    'Goljano',
    'Jemecada'
  ];
  final List<String> _categories = ['Football', 'basketball'];

  String? _selectedCity;
  String? _selectedNeighborhood;
  String? _selectedCategory;

  @override
  void dispose() {
    _stadiumNameController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    _whatsappController.dispose();
    super.dispose();
  }

  Future<void> _pickStadiumImage(StateSetter setDialogState) async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setDialogState(() {
        _stadiumImagePath = image.path;
      });
    }
  }

  void _showStadiumDialog({DocumentSnapshot? doc}) {
    if (doc != null) {
      final data = doc.data() as Map<String, dynamic>;
      _stadiumNameController.text = data['stadiumName'] ?? '';
      _usernameController.text = data['username'] ?? '';
      _passwordController.text = data['password'] ?? '';
      _phoneController.text = data['phone'] ?? '';
      _whatsappController.text = data['whatsapp'] ?? '';
      _stadiumImagePath = data['imageUrl'] ?? '';
      _selectedCity =
          _cities.contains(data['city']) ? data['city'] : _cities.first;
      _selectedNeighborhood = _neighborhoods.contains(data['neighborhood'])
          ? data['neighborhood']
          : _neighborhoods.first;
      _selectedCategory = _categories.contains(data['category'])
          ? data['category']
          : _categories.first;
    } else {
      _stadiumNameController.clear();
      _usernameController.clear();
      _passwordController.clear();
      _phoneController.clear();
      _whatsappController.clear();
      _stadiumImagePath = '';
      _selectedCity = _cities.first;
      _selectedNeighborhood = _neighborhoods.first;
      _selectedCategory = _categories.first;
    }

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(
                doc == null ? "Ku Dar Garoon Cusub" : "Wax ka bedel Garoonka"),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: _stadiumNameController,
                    decoration: InputDecoration(
                      labelText: "Magaca Garoonka",
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const Gap(12),
                  TextField(
                    controller: _usernameController,
                    decoration: InputDecoration(
                      labelText: "Username-ka Loginka",
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const Gap(12),
                  TextField(
                    controller: _passwordController,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: "Password-ka Loginka",
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const Gap(12),
                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: "Numberka Garoonka",
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const Gap(12),
                  TextField(
                    controller: _whatsappController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: "Numberka WhatsApp-ka",
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const Gap(12),
                  DropdownButtonFormField<String>(
                    value: _selectedCity,
                    decoration: InputDecoration(
                      labelText: "Magaalada Garoonku Ku Yaalo",
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    items: _cities.map((city) {
                      return DropdownMenuItem(value: city, child: Text(city));
                    }).toList(),
                    onChanged: (val) {
                      setDialogState(() {
                        _selectedCity = val;
                      });
                    },
                  ),
                  const Gap(12),
                  DropdownButtonFormField<String>(
                    value: _selectedNeighborhood,
                    decoration: InputDecoration(
                      labelText: "Xaafadda Garoonku Ku Yaalo",
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    items: _neighborhoods.map((nh) {
                      return DropdownMenuItem(value: nh, child: Text(nh));
                    }).toList(),
                    onChanged: (val) {
                      setDialogState(() {
                        _selectedNeighborhood = val;
                      });
                    },
                  ),
                  const Gap(12),
                  DropdownButtonFormField<String>(
                    value: _selectedCategory,
                    decoration: InputDecoration(
                      labelText: "Category-ga (Sida Football / Basketball)",
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    items: _categories.map((cat) {
                      return DropdownMenuItem(value: cat, child: Text(cat));
                    }).toList(),
                    onChanged: (val) {
                      setDialogState(() {
                        _selectedCategory = val;
                      });
                    },
                  ),
                  const Gap(12),
                  InkWell(
                    onTap: () => _pickStadiumImage(setDialogState),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 15),
                      decoration: BoxDecoration(
                        border:
                            Border.all(color: Colors.grey.shade400, width: 1.5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.photo_library_rounded,
                              color: kPrimaryColor, size: 24),
                          const Gap(12),
                          Expanded(
                            child: Text(
                              _stadiumImagePath.isEmpty
                                  ? "Ka soo qaad sawirka Gallery-ga"
                                  : "Sawirka waa la doortay (Bedel)",
                              style: TextStyle(
                                color: _stadiumImagePath.isEmpty
                                    ? Colors.grey[700]
                                    : kPrimaryColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          if (_stadiumImagePath.isNotEmpty)
                            const Icon(Icons.check_circle_rounded,
                                color: Colors.green, size: 20),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child:
                    const Text("Jooji", style: TextStyle(color: Colors.grey)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: kPrimaryColor),
                onPressed: () async {
                  final stadiumName = _stadiumNameController.text.trim();
                  final username = _usernameController.text.trim();
                  final password = _passwordController.text.trim();
                  final phone = _phoneController.text.trim();
                  final whatsapp = _whatsappController.text.trim();
                  final imageUrl = _stadiumImagePath;
                  final cityVal = _selectedCity ?? 'Hargeisa';
                  final neighborhoodVal =
                      _selectedNeighborhood ?? 'Jigjiga Yar';
                  final categoryVal = _selectedCategory ?? 'Football';

                  if (stadiumName.isNotEmpty) {
                    if (doc == null) {
                      await FirebaseFirestore.instance
                          .collection('stadium_admins')
                          .add({
                        'stadiumName': stadiumName,
                        'username': username,
                        'password': password,
                        'phone': phone,
                        'whatsapp': whatsapp,
                        'city': cityVal,
                        'neighborhood': neighborhoodVal,
                        'category': categoryVal,
                        'imageUrl': imageUrl,
                        'currency': 'SL SH',
                        'createdAt': FieldValue.serverTimestamp(),
                      });

                      await FirebaseFirestore.instance
                          .collection('notifications')
                          .add({
                        'title': 'Garoon Cusub oo La Helay!',
                        'message':
                            'Garoon cusub oo la yiraahdo "$stadiumName" oo ku yaala $cityVal ($neighborhoodVal) ayaa hadda lagu daray app-ka.',
                        'stadiumName': stadiumName,
                        'createdAt': FieldValue.serverTimestamp(),
                      });
                    } else {
                      final oldData = doc.data() as Map<String, dynamic>;
                      final oldStadiumName = oldData['stadiumName'] ?? '';

                      await FirebaseFirestore.instance
                          .collection('stadium_admins')
                          .doc(doc.id)
                          .update({
                        'stadiumName': stadiumName,
                        'username': username,
                        'password': password,
                        'phone': phone,
                        'whatsapp': whatsapp,
                        'city': cityVal,
                        'neighborhood': neighborhoodVal,
                        'category': categoryVal,
                        'imageUrl': imageUrl,
                        'currency': 'SL SH',
                      });

                      final productQuery = await FirebaseFirestore.instance
                          .collection('products')
                          .where('name', isEqualTo: oldStadiumName)
                          .get();

                      for (var productDoc in productQuery.docs) {
                        final prodData = productDoc.data();
                        final existingPrice = prodData['price'] ?? 15000.0;
                        await FirebaseFirestore.instance
                            .collection('products')
                            .doc(productDoc.id)
                            .update({
                          'name': stadiumName,
                          'title': stadiumName,
                          'city': cityVal,
                          'neighborhood': neighborhoodVal,
                          'longDescription': '$neighborhoodVal, $cityVal',
                          'category': categoryVal,
                          'price': existingPrice,
                          'currency': 'SL SH',
                          'phone': phone,
                          'whatsapp': whatsapp,
                          'imageUrl': imageUrl,
                          'imgUrl': imageUrl,
                        });
                      }

                      final bookingQuery = await FirebaseFirestore.instance
                          .collection('bookings')
                          .where('stadiumName', isEqualTo: oldStadiumName)
                          .get();

                      for (var bookingDoc in bookingQuery.docs) {
                        await FirebaseFirestore.instance
                            .collection('bookings')
                            .doc(bookingDoc.id)
                            .update({
                          'stadiumName': stadiumName,
                          'currency': 'SL SH',
                        });
                      }
                    }
                    if (!context.mounted) return;
                    Navigator.pop(context);
                  }
                },
                child: Text(doc == null ? "Kaydi" : "Cusbooneysii",
                    style: const TextStyle(color: Colors.white)),
              ),
            ],
          );
        },
      ),
    );
  }

  void _deleteStadium(BuildContext context, DocumentSnapshot doc) async {
    final data = doc.data() as Map<String, dynamic>;
    final stadiumName = data['stadiumName'] ?? '';

    await FirebaseFirestore.instance
        .collection('stadium_admins')
        .doc(doc.id)
        .delete();

    final productQuery = await FirebaseFirestore.instance
        .collection('products')
        .where('name', isEqualTo: stadiumName)
        .get();

    for (var prodDoc in productQuery.docs) {
      await FirebaseFirestore.instance
          .collection('products')
          .doc(prodDoc.id)
          .delete();
    }

    final bookingQuery = await FirebaseFirestore.instance
        .collection('bookings')
        .where('stadiumName', isEqualTo: stadiumName)
        .get();

    for (var bookingDoc in bookingQuery.docs) {
      await FirebaseFirestore.instance
          .collection('bookings')
          .doc(bookingDoc.id)
          .delete();
    }

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(
              'Garoonka "$stadiumName" iyo xogtiisa oo dhan waa la tirtiray.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackgroundColor,
      appBar: AppBar(
        title: const Text("Maamulka Garoomada",
            style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold)),
        backgroundColor: kPrimaryColor,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: kPrimaryColor,
        onPressed: () => _showStadiumDialog(),
        child: const Icon(Icons.add_rounded, color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('stadium_admins')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
                child: CircularProgressIndicator(color: kPrimaryColor));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("Weli garoon lama darin."));
          }

          final docs = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            physics: const BouncingScrollPhysics(),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;
              final stadiumName = data['stadiumName'] ?? 'Garoon';
              final city = data['city'] ?? 'Hargeisa';
              final neighborhood = data['neighborhood'] ?? 'Jigjiga Yar';
              final phone = data['phone'] ?? '';
              final whatsapp = data['whatsapp'] ?? '';

              return Container(
                margin: const EdgeInsets.only(bottom: 15),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 4)),
                  ],
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(14),
                  leading: const CircleAvatar(
                    backgroundColor: kPrimaryColor,
                    child:
                        Icon(Icons.sports_soccer_rounded, color: Colors.white),
                  ),
                  title: Text(stadiumName,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                  subtitle: Text(
                      "$neighborhood, $city\nTel: $phone | WA: $whatsapp",
                      style:
                          const TextStyle(fontSize: 12, color: Colors.black54)),
                  isThreeLine: true,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.dashboard_rounded,
                            color: Colors.green),
                        tooltip: "Arag Bookings-ka",
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => StadiumAdminDashboard(
                                  stadiumName: stadiumName),
                            ),
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit_rounded,
                            color: Colors.blueAccent),
                        onPressed: () => _showStadiumDialog(doc: doc),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded,
                            color: Colors.redAccent),
                        onPressed: () => _deleteStadium(context, doc),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class StadiumAdminDashboard extends ConsumerStatefulWidget {
  final String stadiumName;
  const StadiumAdminDashboard({super.key, required this.stadiumName});

  @override
  ConsumerState<StadiumAdminDashboard> createState() =>
      _StadiumAdminDashboardState();
}

class _StadiumAdminDashboardState extends ConsumerState<StadiumAdminDashboard> {
  int _currentTabIndex = 0;

  final _newStadiumNameController = TextEditingController();
  final _newUsernameController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _newPhoneController = TextEditingController();
  final _newWhatsappController = TextEditingController();
  final _newPriceSlshController = TextEditingController(text: "15000");
  String _newStadiumImagePath = '';

  final List<String> _dashCities = ['Hargeisa', 'Burco', 'Bosaso', 'Mogadishu'];
  final List<String> _dashNeighborhoods = [
    'Jigjiga Yar',
    'Badda Asaasiga',
    'Masalaha',
    'Goljano',
    'Jemecada'
  ];
  final List<String> _dashCategories = ['Football', 'basketball'];

  String? _dashSelectedCity;
  String? _dashSelectedNeighborhood;
  String? _dashSelectedCategory;

  @override
  void dispose() {
    _newStadiumNameController.dispose();
    _newUsernameController.dispose();
    _newPasswordController.dispose();
    _newPhoneController.dispose();
    _newWhatsappController.dispose();
    _newPriceSlshController.dispose();
    super.dispose();
  }

  Future<void> _pickNewStadiumImage(StateSetter setDialogState) async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setDialogState(() {
        _newStadiumImagePath = image.path;
      });
    }
  }

  void _showAddStadiumDialog() {
    _newStadiumNameController.text = widget.stadiumName;
    _newUsernameController.clear();
    _newPasswordController.clear();
    _newPhoneController.clear();
    _newWhatsappController.clear();
    _newPriceSlshController.text = "15000";
    _newStadiumImagePath = '';
    _dashSelectedCity = _dashCities.first;
    _dashSelectedNeighborhood = _dashNeighborhoods.first;
    _dashSelectedCategory = _dashCategories.first;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text("Soo Post-garee Garoonkaaga (SL SH)"),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: _newStadiumNameController,
                    decoration: InputDecoration(
                      labelText: "Magaca Garoonka",
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const Gap(12),
                  TextField(
                    controller: _newPriceSlshController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: "Qiimaha (SL SH)",
                      suffixText: "SL SH",
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const Gap(12),
                  TextField(
                    controller: _newUsernameController,
                    decoration: InputDecoration(
                      labelText: "Username-ka Loginka",
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const Gap(12),
                  TextField(
                    controller: _newPasswordController,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: "Password-ka Loginka",
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const Gap(12),
                  TextField(
                    controller: _newPhoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: "Numberka Garoonka",
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const Gap(12),
                  TextField(
                    controller: _newWhatsappController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: "Numberka WhatsApp-ka",
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const Gap(12),
                  DropdownButtonFormField<String>(
                    value: _dashSelectedCity,
                    decoration: InputDecoration(
                      labelText: "Magaalada (City)",
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    items: _dashCities.map((city) {
                      return DropdownMenuItem(value: city, child: Text(city));
                    }).toList(),
                    onChanged: (val) {
                      setDialogState(() {
                        _dashSelectedCity = val;
                      });
                    },
                  ),
                  const Gap(12),
                  DropdownButtonFormField<String>(
                    value: _dashSelectedNeighborhood,
                    decoration: InputDecoration(
                      labelText: "Xaafada (Neighborhood)",
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    items: _dashNeighborhoods.map((nh) {
                      return DropdownMenuItem(value: nh, child: Text(nh));
                    }).toList(),
                    onChanged: (val) {
                      setDialogState(() {
                        _dashSelectedNeighborhood = val;
                      });
                    },
                  ),
                  const Gap(12),
                  DropdownButtonFormField<String>(
                    value: _dashSelectedCategory,
                    decoration: InputDecoration(
                      labelText: "Category-ga",
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    items: _dashCategories.map((cat) {
                      return DropdownMenuItem(value: cat, child: Text(cat));
                    }).toList(),
                    onChanged: (val) {
                      setDialogState(() {
                        _dashSelectedCategory = val;
                      });
                    },
                  ),
                  const Gap(12),
                  InkWell(
                    onTap: () => _pickNewStadiumImage(setDialogState),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 15),
                      decoration: BoxDecoration(
                        border:
                            Border.all(color: Colors.grey.shade400, width: 1.5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.photo_library_rounded,
                              color: kPrimaryColor, size: 24),
                          const Gap(12),
                          Expanded(
                            child: Text(
                              _newStadiumImagePath.isEmpty
                                  ? "Ka soo qaad sawirka Gallery-ga"
                                  : "Sawirka waa la doortay (Bedel)",
                              style: TextStyle(
                                color: _newStadiumImagePath.isEmpty
                                    ? Colors.grey[700]
                                    : kPrimaryColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          if (_newStadiumImagePath.isNotEmpty)
                            const Icon(Icons.check_circle_rounded,
                                color: Colors.green, size: 20),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child:
                    const Text("Jooji", style: TextStyle(color: Colors.grey)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: kPrimaryColor),
                onPressed: () async {
                  final sName = _newStadiumNameController.text.trim();
                  final imgUrl = _newStadiumImagePath;
                  final cVal = _dashSelectedCity ?? 'Hargeisa';
                  final nVal = _dashSelectedNeighborhood ?? 'Jigjiga Yar';
                  final catVal = _dashSelectedCategory ?? 'Football';
                  final parsedPrice = double.tryParse(
                        _newPriceSlshController.text
                            .replaceAll('\$', '')
                            .replaceAll('SLSH', '')
                            .replaceAll('SL SH', '')
                            .trim(),
                      ) ??
                      15000.0;

                  if (sName.isNotEmpty) {
                    await FirebaseFirestore.instance
                        .collection('products')
                        .add({
                      'name': sName,
                      'title': sName,
                      'city': cVal,
                      'neighborhood': nVal,
                      'longDescription': '$nVal, $cVal',
                      'category': catVal,
                      'price': parsedPrice,
                      'currency': 'SL SH',
                      'individualPrice': parsedPrice,
                      'team6v6Price': parsedPrice * 6,
                      'team7v7Price': parsedPrice * 7,
                      'imageUrl': imgUrl,
                      'imgUrl': imgUrl,
                      'phone': _newPhoneController.text.trim(),
                      'whatsapp': _newWhatsappController.text.trim(),
                      'shortDescription': '08:00 AM - 10:00 PM',
                      'isDeleted': false,
                      'createdAt': FieldValue.serverTimestamp(),
                    });

                    if (!context.mounted) return;
                    Navigator.pop(context);
                  }
                },
                child: const Text("Post-garee",
                    style: TextStyle(color: Colors.white)),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showOfflineBookingDialog() {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final timeController = TextEditingController(text: "08:00 AM - 10:00 PM");
    final dateController =
        TextEditingController(text: DateTime.now().toString().split(' ')[0]);
    final bookingController = ref.read(bookingControllerProvider);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Diwaangeli Booking Offline ah"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: "Magaca Macmiilka (Offline)",
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const Gap(12),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: "Telefoonka Macmiilka",
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const Gap(12),
              TextField(
                controller: dateController,
                decoration: InputDecoration(
                  labelText: "Taariikhda (YYYY-MM-DD)",
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const Gap(12),
              TextField(
                controller: timeController,
                decoration: InputDecoration(
                  labelText:
                      "Waqtiga la qabsaday (Tusaale: 08:00 AM - 10:00 PM)",
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Jooji", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: kPrimaryColor),
            onPressed: () async {
              if (nameController.text.isNotEmpty) {
                await bookingController.createBooking(
                  stadiumName: widget.stadiumName,
                  userName: nameController.text.trim(),
                  userEmail: phoneController.text.trim().isNotEmpty
                      ? phoneController.text.trim()
                      : 'Offline Phone',
                  userId: '',
                  phone: phoneController.text.trim(),
                  date: dateController.text.trim(),
                  slot: timeController.text.trim(),
                  price: '0',
                  status: 'Booked Offline',
                );
                if (!context.mounted) return;
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text(
                          "Waqtiga si guul leh loogu calaamadiyay Booked!")),
                );
              }
            },
            child: const Text("Kaydi", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showRecycleBinDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.delete_sweep_rounded, color: Colors.redAccent),
            Gap(10),
            Text("Recycle Bin (Trash)"),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('products')
                .where('isDeleted', isEqualTo: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                    child: CircularProgressIndicator(color: kPrimaryColor));
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(
                    child: Text("Recycle Bin-ka waa madhan yahay."));
              }

              final docs = snapshot.data!.docs.where((doc) {
                final data = doc.data() as Map<String, dynamic>;
                final name =
                    data['name']?.toString().trim().toLowerCase() ?? '';
                final target = widget.stadiumName.trim().toLowerCase();
                return name == target ||
                    name.contains(target) ||
                    target.contains(name);
              }).toList();

              if (docs.isEmpty) {
                return const Center(
                    child:
                        Text("Ma jiraan post-iyo tirtiran oo garoonkan ah."));
              }

              return ListView.builder(
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  final data = doc.data() as Map<String, dynamic>;
                  final title = data['name'] ?? widget.stadiumName;
                  final city = data['city'] ?? '';

                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      title: Text(title,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text("Magaalada: $city"),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.restore_rounded,
                                color: Colors.green),
                            tooltip: "Dib u soo celi (Restore)",
                            onPressed: () async {
                              await FirebaseFirestore.instance
                                  .collection('products')
                                  .doc(doc.id)
                                  .update({
                                'isDeleted': false,
                              });
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content:
                                        Text("Post-kii waa la soo celiyay!")),
                              );
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_forever_rounded,
                                color: Colors.redAccent),
                            tooltip: "Tirtir si joogto ah",
                            onPressed: () async {
                              await FirebaseFirestore.instance
                                  .collection('products')
                                  .doc(doc.id)
                                  .delete();
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content:
                                        Text("Waa la tirtiray si buuxda.")),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Xidh", style: TextStyle(color: Colors.grey)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackgroundColor,
      appBar: AppBar(
        title: Text("Maamulka: ${widget.stadiumName}",
            style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold)),
        backgroundColor: kPrimaryColor,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        actions: [
          if (_currentTabIndex == 0)
            IconButton(
              icon: const Icon(Icons.delete_sweep_rounded),
              tooltip: "Recycle Bin",
              onPressed: _showRecycleBinDialog,
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(55),
          child: Container(
            color: kPrimaryColor,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton.icon(
                  onPressed: () => setState(() => _currentTabIndex = 0),
                  icon: Icon(Icons.post_add_rounded,
                      color: _currentTabIndex == 0
                          ? Colors.white
                          : Colors.white60),
                  label: Text("Post",
                      style: TextStyle(
                          color: _currentTabIndex == 0
                              ? Colors.white
                              : Colors.white60,
                          fontWeight: FontWeight.bold)),
                ),
                const Gap(20),
                TextButton.icon(
                  onPressed: () => setState(() => _currentTabIndex = 1),
                  icon: Icon(Icons.bookmark_added_rounded,
                      color: _currentTabIndex == 1
                          ? Colors.white
                          : Colors.white60),
                  label: Text("Booked",
                      style: TextStyle(
                          color: _currentTabIndex == 1
                              ? Colors.white
                              : Colors.white60,
                          fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: kPrimaryColor,
        onPressed: _currentTabIndex == 0
            ? _showAddStadiumDialog
            : _showOfflineBookingDialog,
        tooltip: _currentTabIndex == 0
            ? "Soo Post-garee Garoonka"
            : "Ku dar Waqti Offline ah",
        child: const Icon(Icons.add_rounded, color: Colors.white),
      ),
      body: _currentTabIndex == 0
          ? _buildStadiumPostsList()
          : _buildStadiumBookingsList(),
    );
  }

  Widget _buildStadiumPostsList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('products').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: kPrimaryColor));
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
              child: Text("Weli garoon lagama diwaangelin qeybtan."));
        }

        final docs = snapshot.data!.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final isDel = data['isDeleted'] ?? false;
          if (isDel) return false;

          final name = data['name']?.toString().trim().toLowerCase() ?? '';
          final target = widget.stadiumName.trim().toLowerCase();
          return name == target ||
              name.contains(target) ||
              target.contains(name);
        }).toList();

        if (docs.isEmpty) {
          return const Center(
              child: Text(
                  "Weli garoonkan la ma soo post-gareyn ama waa la tirtiray. Guji badhanka (+) hoose si aad u soo post-gareyso."));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          physics: const BouncingScrollPhysics(),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data() as Map<String, dynamic>;
            final title = data['name'] ?? widget.stadiumName;
            final city = data['city'] ?? 'Hargeisa';
            final neighborhood = data['neighborhood'] ?? 'Jigjiga Yar';
            final price = data['price'] ?? '15000';
            final imageUrl = data['imageUrl'] ?? '';
            final phone = data['phone'] ?? '';
            final whatsapp = data['whatsapp'] ?? '';

            return Container(
              margin: const EdgeInsets.only(bottom: 15),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 4))
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: Colors.grey[200],
                      image: imageUrl.isNotEmpty
                          ? (imageUrl.startsWith('http')
                              ? DecorationImage(
                                  image: NetworkImage(imageUrl),
                                  fit: BoxFit.cover)
                              : DecorationImage(
                                  image: FileImage(File(imageUrl)),
                                  fit: BoxFit.cover))
                          : null,
                    ),
                    child: imageUrl.isEmpty
                        ? const Icon(Icons.sports_soccer_rounded,
                            color: Colors.grey)
                        : null,
                  ),
                  const Gap(12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 15)),
                        const Gap(4),
                        Text("$neighborhood, $city",
                            style: const TextStyle(
                                color: Colors.grey, fontSize: 12)),
                        const Gap(4),
                        Text("Tel: $phone | WA: $whatsapp",
                            style: const TextStyle(
                                color: Colors.black54, fontSize: 11)),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(formatPriceSlsh(price),
                          style: const TextStyle(
                              color: Colors.green,
                              fontWeight: FontWeight.bold,
                              fontSize: 14)),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded,
                            color: Colors.redAccent, size: 20),
                        onPressed: () async {
                          await FirebaseFirestore.instance
                              .collection('products')
                              .doc(doc.id)
                              .update({
                            'isDeleted': true,
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text(
                                    "Post-kii waxaa loo raray Recycle Bin.")),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildStadiumBookingsList() {
    final bookingController = ref.read(bookingControllerProvider);

    return StreamBuilder<QuerySnapshot>(
      stream: bookingController.streamAllBookings(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: kPrimaryColor));
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
              child: Text(
                  "Weli wakti la qabsaday ama offline lagu daray ma jiraan."));
        }

        final targetName = widget.stadiumName.trim().toLowerCase();

        final bookings = snapshot.data!.docs.map((doc) {
          return BookingModel.fromMap(
              doc.data() as Map<String, dynamic>, doc.id);
        }).where((booking) {
          final sName = booking.stadiumName.trim().toLowerCase();
          return sName == targetName ||
              sName.contains(targetName) ||
              targetName.contains(sName);
        }).toList();

        if (bookings.isEmpty) {
          return const Center(
              child: Text(
                  "Weli wakti la qabsaday ama offline lagu daray ma jiraan garoonkan."));
        }

        final totalBookings = bookings.length;
        final totalPeople = bookings.map((b) => b.userName).toSet().length;

        return Column(
          children: [
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [kPrimaryColor, kPrimaryLight]),
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 5))
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      const Text("Tirada Bookings",
                          style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              fontWeight: FontWeight.w500)),
                      const Gap(4),
                      Text("$totalBookings",
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                  Container(height: 35, width: 1, color: Colors.white30),
                  Column(
                    children: [
                      const Text("Tirada Dadka",
                          style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              fontWeight: FontWeight.w500)),
                      const Gap(4),
                      Text("$totalPeople",
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                physics: const BouncingScrollPhysics(),
                itemCount: bookings.length,
                itemBuilder: (context, index) {
                  final booking = bookings[index];
                  final displayContact = booking.phone.isNotEmpty
                      ? booking.phone
                      : (booking.userEmail.isNotEmpty
                          ? booking.userEmail
                          : 'Telefoon ma jiro');

                  String createdTimeString = '';
                  if (booking.createdAt != null) {
                    final dt = booking.createdAt!.toDate();
                    createdTimeString =
                        "${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}";
                  }

                  return Container(
                    margin: const EdgeInsets.only(bottom: 15),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 10,
                            offset: const Offset(0, 4))
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            Expanded(
                                child: Text(booking.userName,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                        color: kPrimaryColor))),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: booking.status.contains('Offline')
                                    ? Colors.orange.withOpacity(0.1)
                                    : Colors.green.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(booking.status,
                                  style: TextStyle(
                                      color: booking.status.contains('Offline')
                                          ? Colors.orange
                                          : Colors.green,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                        const Divider(height: 15),
                        Text("Garoonka: ${booking.stadiumName}",
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.black54)),
                        const Gap(4),
                        Text("Xiriirka/Tel: $displayContact",
                            style: const TextStyle(
                                fontSize: 13, color: Colors.black87)),
                        const Gap(8),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F5E9).withOpacity(0.6),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: kPrimaryColor.withOpacity(0.15)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.access_time_filled_rounded,
                                  size: 18, color: kPrimaryColor),
                              const Gap(10),
                              Expanded(
                                child: Text(
                                  "Waqtiga Ciyaarta: ${booking.date} | ${booking.slot}",
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: kPrimaryColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (createdTimeString.isNotEmpty) ...[
                          const Gap(6),
                          Text("Waqtiga la book-gareeyay: $createdTimeString",
                              style: const TextStyle(
                                  fontSize: 11, color: Colors.grey)),
                        ],
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            style: TextButton.styleFrom(
                                foregroundColor: Colors.redAccent),
                            icon: const Icon(Icons.delete_outline_rounded,
                                size: 18),
                            label: const Text("Tirtir"),
                            onPressed: () async {
                              await bookingController.deleteBooking(booking.id);
                            },
                          ),
                        )
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class BookingHistoryScreen extends StatelessWidget {
  const BookingHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        final user = authSnapshot.data ?? FirebaseAuth.instance.currentUser;

        if (user == null) {
          return Scaffold(
            backgroundColor: const Color(0xFFF9F9F9),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.lock_outline, size: 60, color: Colors.grey),
                    const Gap(15),
                    const Text(
                      "Fadlan akoon sameyso ama soo gal si aad kaligaa u aragto booking-yadaada.",
                      textAlign: TextAlign.center,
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
                          MaterialPageRoute(
                              builder: (context) => const LoginScreen()),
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
            ),
          );
        }

        final currentUid = user.uid.trim();
        final currentEmail = user.email?.trim().toLowerCase() ?? '';

        return Scaffold(
          appBar: AppBar(
            title: const Text("Taariikhda Bookings-ka",
                style: TextStyle(color: Colors.white)),
            backgroundColor: kAdminPrimaryColor,
            iconTheme: const IconThemeData(color: Colors.white),
          ),
          backgroundColor: const Color(0xFFF9F9F9),
          body: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('bookings')
                .orderBy('createdAt', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                    child: CircularProgressIndicator(color: kAdminPrimaryColor));
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(
                  child: Text("Weli maadan sameyn wax booking ah.",
                      style: TextStyle(color: Colors.grey)),
                );
              }

              final bookings = snapshot.data!.docs
                  .map((doc) => BookingModel.fromMap(
                      doc.data() as Map<String, dynamic>, doc.id))
                  .where((b) {
                if (b.userId.trim().isNotEmpty) {
                  return b.userId.trim() == currentUid;
                }
                if (currentEmail.isNotEmpty &&
                    b.userEmail.trim().toLowerCase() == currentEmail) {
                  return true;
                }
                return false;
              }).toList();

              if (bookings.isEmpty) {
                return const Center(
                  child: Text("Weli maadan sameyn wax booking ah.",
                      style: TextStyle(color: Colors.grey)),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: bookings.length,
                itemBuilder: (context, index) {
                  final booking = bookings[index];

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      title: Text(booking.stadiumName,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(
                          "Taariikhda: ${booking.date}\nWaqtiga: ${booking.slot}\nXaaladda: ${booking.status}"),
                      trailing: Text(formatPriceSlsh(booking.price),
                          style: const TextStyle(
                              color: Colors.green,
                              fontWeight: FontWeight.bold,
                              fontSize: 15)),
                    ),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}