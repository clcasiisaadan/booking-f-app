import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:gap/gap.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';

import '../controllers/product_controller.dart';
import '../controllers/itembag_controller.dart';
import '../controllers/booking_controller.dart';
import '../model/product_model.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

class DetailsPage extends ConsumerStatefulWidget {
  final int getIndex;
  const DetailsPage({
    super.key,
    required this.getIndex,
  });

  @override
  ConsumerState<DetailsPage> createState() => _DetailsPageState();
}

class _DetailsPageState extends ConsumerState<DetailsPage> {
  String? selectedTimeSlot;
  DateTime selectedDate = DateTime.now();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _zaadPhoneController = TextEditingController();

  final String selectedCurrency = 'SLSH';
  String selectedPitchType = '6 vs 6';
  bool _isSubmitting = false;
  final bool _isTelesomApiConnected = true;

  @override
  void initState() {
    super.initState();
    _initializeNotifications();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      String inferredName = user.displayName ?? '';
      if (inferredName.isEmpty && user.email != null) {
        inferredName = user.email!.split('@')[0];
      }
      if (inferredName.isEmpty) {
        inferredName = "User ${user.uid.substring(0, 5)}";
      }
      _nameController.text = inferredName;

      String userPhone = "+252636229379";
      try {
        DocumentSnapshot userDoc =
            await FirebaseFirestore.instance.collection('users').doc(user.uid).get();

        if (userDoc.exists && userDoc.data() != null) {
          final data = userDoc.data() as Map<String, dynamic>;
          if (data.containsKey('phone') && data['phone'] != null) {
            userPhone = data['phone'].toString();
          }
        }
      } catch (e) {
        debugPrint("Error loading phone: $e");
      }

      if (!mounted) return;
      setState(() {
        _phoneController.text = userPhone;
        _zaadPhoneController.text = userPhone;
      });
    } else {
      _nameController.text = "Guest User";
      _phoneController.text = "";
      _zaadPhoneController.text = "+25263";
    }
  }

  void _initializeNotifications() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'garoon_plus_channel_id',
      'Garoon Bookings',
      description: 'Ogeysiisyada xaqiijinta ballamaha garoonka',
      importance: Importance.max,
    );

    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
    );

    await flutterLocalNotificationsPlugin.initialize(initializationSettings);
  }

  Future<void> _showSystemNotification(String productName, String date, String slot) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'garoon_plus_channel_id',
      'Garoon Bookings',
      channelDescription: 'Ogeysiisyada xaqiijinta ballamaha garoonka',
      importance: Importance.max,
      priority: Priority.high,
      ticker: 'ticker',
    );

    const NotificationDetails platformChannelSpecifics =
        NotificationDetails(android: androidPlatformChannelSpecifics);

    await flutterLocalNotificationsPlugin.show(
      DateTime.now().millisecond,
      'Garoon Plus: Booking Confirmed!',
      'Ballankii $productName ee taariikhda $date, wakhtiga $slot waa la xaqiijiyay.',
      platformChannelSpecifics,
    );
  }

  Future<void> _makePhoneCall(String phoneNumber) async {
    final Uri launchUri = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    }
  }

  Future<void> _openWhatsApp(String phoneNumber) async {
    final cleanPhone = phoneNumber.replaceAll(RegExp(r'[^0-9]'), '');
    final Uri whatsappUri = Uri.parse("https://wa.me/$cleanPhone");
    if (await canLaunchUrl(whatsappUri)) {
      await launchUrl(whatsappUri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _zaadPhoneController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 60)),
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(
              primary: Colors.indigo,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != selectedDate) {
      setState(() {
        selectedDate = picked;
        selectedTimeSlot = null;
      });
    }
  }

  void _showBookingForm(
      BuildContext context, ProductModel product, String formattedDate, double baseIndividualPrice) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setStateSheet) {
            final int multiplier = selectedPitchType == '6 vs 6' ? 6 : 7;
            final double calculatedSlshPrice = multiplier * baseIndividualPrice;

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Xogta Ballanta (Booking Details)",
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black),
                    ),
                    const Gap(15),
                    TextField(
                      controller: _nameController,
                      readOnly: true,
                      decoration: InputDecoration(
                        labelText: "Magacaaga",
                        prefixIcon: const Icon(Icons.person, color: Colors.indigo),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                        filled: true,
                        fillColor: Colors.grey.shade100,
                      ),
                    ),
                    const Gap(15),
                    TextField(
                      controller: _phoneController,
                      readOnly: true,
                      decoration: InputDecoration(
                        labelText: "Lambarka Taleefanka",
                        prefixIcon: const Icon(Icons.phone, color: Colors.indigo),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                        filled: true,
                        fillColor: Colors.grey.shade100,
                      ),
                    ),
                    const Gap(20),
                    const Text(
                      "Dooro Inta Ciyartoy Garonka Kugalaysan:",
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87),
                    ),
                    const Gap(10),
                    Row(
                      children: [
                        Expanded(
                          child: RadioListTile<String>(
                            title: Text(
                                "6 vs 6 (${(6 * baseIndividualPrice).toStringAsFixed(0)} SLSH)",
                                style:
                                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            value: '6 vs 6',
                            groupValue: selectedPitchType,
                            activeColor: Colors.indigo,
                            contentPadding: EdgeInsets.zero,
                            onChanged: (value) {
                              setStateSheet(() {
                                setState(() {
                                  selectedPitchType = value!;
                                });
                              });
                            },
                          ),
                        ),
                        Expanded(
                          child: RadioListTile<String>(
                            title: Text(
                                "7 vs 7 (${(7 * baseIndividualPrice).toStringAsFixed(0)} SLSH)",
                                style:
                                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            value: '7 vs 7',
                            groupValue: selectedPitchType,
                            activeColor: Colors.indigo,
                            contentPadding: EdgeInsets.zero,
                            onChanged: (value) {
                              setStateSheet(() {
                                setState(() {
                                  selectedPitchType = value!;
                                });
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                    const Gap(15),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Wadarta Guud (Automatic):",
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey)),
                        Text(
                          "${calculatedSlshPrice.toStringAsFixed(0)} SLSH",
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold, color: Colors.indigo),
                        ),
                      ],
                    ),
                    const Gap(20),
                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.indigo,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                        ),
                        onPressed: _isSubmitting
                            ? null
                            : () async {
                                if (_nameController.text.trim().isEmpty ||
                                    _phoneController.text.trim().isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text("Fadlan buuxi xogtaada!")),
                                  );
                                  return;
                                }

                                if (_isTelesomApiConnected &&
                                    _zaadPhoneController.text.trim().isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text("Fadlan geli lambarka Telesom ZAAD!")),
                                  );
                                  return;
                                }

                                if (selectedTimeSlot == null) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text("Fadlan dooro wakhtiga (slot) garoonka!")),
                                  );
                                  return;
                                }

                                setStateSheet(() {
                                  _isSubmitting = true;
                                });
                                setState(() {
                                  _isSubmitting = true;
                                });

                                if (_isTelesomApiConnected) {
                                  await Future.delayed(const Duration(seconds: 1));
                                }

                                if (context.mounted) Navigator.pop(context);

                                bool success = await ref
                                    .read(bookedSlotsProvider(product.id).notifier)
                                    .bookSlot(
                                      date: formattedDate,
                                      slot: "$selectedTimeSlot ($selectedPitchType)",
                                      productName: product.title,
                                      productId: product.id,
                                      userName: _nameController.text.trim(),
                                      phone: _phoneController.text.trim(),
                                      price: calculatedSlshPrice,
                                      currency: selectedCurrency,
                                    );

                                if (!success) {
                                  if (mounted) {
                                    setState(() {
                                      _isSubmitting = false;
                                    });
                                  }
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content:
                                              Text("Cillad ayaa dhacday, fadlan dib isku day!")),
                                    );
                                  }
                                  return;
                                }

                                ref.read(itemBagProvider.notifier).addNewItemBag(product);

                                await _showSystemNotification(
                                    product.title, formattedDate, selectedTimeSlot!);

                                final currentUser = FirebaseAuth.instance.currentUser;
                                if (currentUser != null) {
                                  FirebaseFirestore.instance.collection('notifications').add({
                                    'userId': currentUser.uid,
                                    'title': 'Booking Successful! 🎉',
                                    'message':
                                        'Ballankii ${product.title} ($selectedPitchType) ee taariikhda $formattedDate, wakhtiga $selectedTimeSlot waa la xaqiijiyay lacagtiina ZAAD laga jaray.',
                                    'createdAt': FieldValue.serverTimestamp(),
                                  });
                                }

                                if (mounted) {
                                  setState(() {
                                    selectedTimeSlot = null;
                                    _isSubmitting = false;
                                  });
                                }
                              },
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                    color: Colors.white, strokeWidth: 2),
                              )
                            : const Text("Xaqiiji Ballanta (CONFIRM)",
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      ),
                    ),
                    const Gap(20),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(productNotifierProvider);

    if (widget.getIndex < 0 || widget.getIndex >= products.length) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: Text("Alaabta lama helin")),
      );
    }

    final ProductModel product = products[widget.getIndex];
    final bookedSlotsAsync = ref.watch(bookedSlotsProvider(product.id));

    final String adminPhone = product.phone.isNotEmpty ? product.phone : "0636229379";
    final String adminWhatsApp = product.whatsapp.isNotEmpty ? product.whatsapp : "0636229379";

    List<String> timeSlots = [];
    if (product.shortDescription.isNotEmpty) {
      if (product.shortDescription.contains(',') || product.shortDescription.contains('|')) {
        timeSlots = product.shortDescription
            .replaceAll('[', '')
            .replaceAll(']', '')
            .split(product.shortDescription.contains('|') ? '|' : ',')
            .map((e) => e.trim().replaceAll('"', ''))
            .where((e) => e.isNotEmpty)
            .toList();
      } else {
        timeSlots = [product.shortDescription.replaceAll('"', '').trim()];
      }
    }

    String formattedDate = DateFormat('yyyy-MM-dd').format(selectedDate);
    final cleanedPriceStr = product.price
        .toString()
        .replaceAll('\$', '')
        .replaceAll('SLSH', '')
        .replaceAll('Sh.So', '')
        .replaceAll('Shiling', '')
        .trim();
    final double parsedProductPrice = double.tryParse(cleanedPriceStr) ?? 15000.0;
    final double mainDisplayPrice = parsedProductPrice > 0 ? parsedProductPrice : 15000.0;
    String displayImage = product.imgUrl.isNotEmpty ? product.imgUrl : product.imageUrl;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black),
        ),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.favorite_border, color: Colors.black),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 250,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(25),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(25),
                  child: displayImage.startsWith('http')
                      ? CachedNetworkImage(
                          imageUrl: displayImage.split(',')[0],
                          fit: BoxFit.cover,
                          placeholder: (context, url) =>
                              const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                          errorWidget: (context, url, error) =>
                              const Icon(Icons.broken_image, color: Colors.grey, size: 50),
                        )
                      : Container(
                          color: Colors.grey.shade200,
                          child: const Center(
                            child: Icon(Icons.sports_soccer, color: Colors.grey, size: 50),
                          ),
                        ),
                ),
              ),
              const Gap(20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      product.title,
                      style: const TextStyle(
                          fontSize: 24, fontWeight: FontWeight.w900, color: Colors.black),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        "${mainDisplayPrice.toStringAsFixed(0)} SLSH",
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold, color: Colors.indigo),
                      ),
                      const Gap(2),
                      const Text(
                        "Individual",
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const Gap(10),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined, color: Colors.grey, size: 20),
                  const Gap(6),
                  Text(
                    product.neighborhood.isNotEmpty
                        ? "${product.neighborhood}, ${product.city}"
                        : (product.longDescription.isNotEmpty
                            ? product.longDescription
                            : "Hargeisa, Jigjiga Yar"),
                    style: const TextStyle(
                        fontSize: 16, color: Colors.grey, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
              const Gap(15),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.indigo.shade50.withOpacity(0.4),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.indigo.shade100),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    InkWell(
                      onTap: () => _makePhoneCall(adminPhone),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            radius: 18,
                            backgroundColor: Colors.indigo,
                            child: Icon(Icons.phone, color: Colors.white, size: 18),
                          ),
                          const Gap(8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text("Wac (Call)",
                                  style: TextStyle(fontSize: 12, color: Colors.grey)),
                              Text(adminPhone,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: Colors.black87)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Container(height: 30, width: 1, color: Colors.indigo.shade200),
                    InkWell(
                      onTap: () => _openWhatsApp(adminWhatsApp),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            radius: 18,
                            backgroundColor: Colors.green,
                            child: Icon(Icons.chat, color: Colors.white, size: 18),
                          ),
                          const Gap(8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text("WhatsApp",
                                  style: TextStyle(fontSize: 12, color: Colors.grey)),
                              Text(adminWhatsApp,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: Colors.black87)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Gap(20),
              const Text(
                'Dooro Taariikhda (Date):',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black),
              ),
              const Gap(10),
              InkWell(
                onTap: () => _selectDate(context),
                borderRadius: BorderRadius.circular(15),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.indigo.shade200, width: 1.5),
                    borderRadius: BorderRadius.circular(15),
                    color: Colors.indigo.shade50.withOpacity(0.5),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.calendar_month, color: Colors.indigo),
                          const Gap(12),
                          Text(
                            formattedDate,
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
                          ),
                        ],
                      ),
                      const Text(
                        "Badel Taariikhda",
                        style: TextStyle(color: Colors.indigo, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
              const Gap(20),
              const Text(
                'Dooro Wakhtiga (Slot):',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black),
              ),
              const Gap(10),
              bookedSlotsAsync.when(
                data: (bookedSlots) {
                  return timeSlots.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 10),
                          child: Text(
                            "Weli lama soo gelin wax waktiyo (slots) ah garoonkan.",
                            style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic),
                          ),
                        )
                      : Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: timeSlots.map((slot) {
                            final isSelected = selectedTimeSlot == slot;

                            final bool isBooked = bookedSlots.any((booked) {
                              final cleanBooked =
                                  booked.replaceAll(RegExp(r'\s+'), '').toLowerCase();
                              final cleanDate =
                                  formattedDate.replaceAll(RegExp(r'\s+'), '').toLowerCase();
                              final cleanSlot = slot.replaceAll(RegExp(r'\s+'), '').toLowerCase();
                              return cleanBooked.contains(cleanDate) &&
                                  cleanBooked.contains(cleanSlot);
                            });

                            return ChoiceChip(
                              label: Text(
                                slot,
                                style: TextStyle(
                                  decoration:
                                      isBooked ? TextDecoration.lineThrough : TextDecoration.none,
                                  decorationColor: Colors.white,
                                  decorationThickness: 2,
                                  color: isSelected || isBooked ? Colors.white : Colors.black,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              selected: isSelected || isBooked,
                              selectedColor: isBooked ? Colors.red : Colors.indigo,
                              backgroundColor: Colors.grey.shade100,
                              onSelected: isBooked
                                  ? null
                                  : (selected) {
                                      setState(() {
                                        selectedTimeSlot = selected ? slot : null;
                                      });
                                    },
                            );
                          }).toList(),
                        );
                },
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
                error: (err, stack) => Text("Cillad ayaa dhacday: $err"),
              ),
              const Gap(15),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: const BoxDecoration(
                            color: Colors.indigo,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const Gap(8),
                        const Text(
                          "Available (Banaan)",
                          style: TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const Gap(8),
                        const Text(
                          "Booked (La qabsaday)",
                          style: TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Gap(140),
            ],
          ),
        ),
      ),
      bottomSheet: Container(
        height: 95,
        padding: const EdgeInsets.only(left: 20, right: 20, top: 10, bottom: 25),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.indigo,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            minimumSize: const Size(double.infinity, 55),
            elevation: 0,
          ),
          onPressed: _isSubmitting
              ? null
              : () {
                  if (timeSlots.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text("Garoonkani ma laha wax waktiyo (slots) ah oo la qabsado.")),
                    );
                    return;
                  }

                  if (selectedTimeSlot == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Fadlan dooro wakhtiga (slot) aad rabto!")),
                    );
                    return;
                  }

                  _showBookingForm(context, product, formattedDate, mainDisplayPrice);
                },
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.bookmark_added),
              Gap(10),
              Text("BOOK NOW", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ],
          ),
        ),
      ),
    );
  }
}