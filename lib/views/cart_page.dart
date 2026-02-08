import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:sarifle/controllers/itembag_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:sarifle/controllers/product_controller.dart';
import 'package:flutter_phone_direct_caller/flutter_phone_direct_caller.dart';
import '../constants/themes.dart';

// State-yada lagu kaydinayo xogta isticmaalaha
final selectedCityProvider = StateProvider<String?>((ref) => null);
final addressControllerProvider = Provider((ref) => TextEditingController());
final phoneControllerProvider = Provider((ref) => TextEditingController());
final userNameControllerProvider = Provider((ref) => TextEditingController());

class SupportPage extends ConsumerWidget {
  const SupportPage({super.key});

  static const double exchangeRate = 10100.0;
  static const List<String> cities = [
    "Hargeisa", "Burco", "Berbera", "Borama", "Erigavo", "Las Anod", "Gabiley"
  ];

  Future<void> _callDirect(String ussdCode) async {
    await FlutterPhoneDirectCaller.callNumber(ussdCode);
  }

  Future<void> _sendOrderToFirebase({
    required String name,
    required double total,
    required String city,
    required String address,
    required String phoneNumber,
    required List items,
    required String currency,
  }) async {
    try {
      await FirebaseFirestore.instance.collection('orders').add({
        'userName': name,
        'totalPrice': total,
        'city': city,
        'address': address,
        'phoneNumber': phoneNumber,
        'paymentType': currency,
        'createdAt': FieldValue.serverTimestamp(),
        'items': items.map((product) => {
          'title': product.title,
          'price': product.price,
          'costPrice': product.costPrice, 
          'quantity': 1,
        }).toList(),
      });
    } catch (e) {
      debugPrint("Error dirista xogta: $e");
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemBag = ref.watch(itemBagProvider);
    final itemBagNotifier = ref.read(itemBagProvider.notifier);
    final totalPrice = ref.watch(priceCalcProvider);
    
    final selectedCity = ref.watch(selectedCityProvider);
    final addressController = ref.watch(addressControllerProvider);
    final phoneController = ref.watch(phoneControllerProvider);
    final nameController = ref.watch(userNameControllerProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F6), // Background khafiif ah oo xarrago leh
      appBar: AppBar(
        backgroundColor: kSecondaryColor,
        elevation: 2,
        title: const Text(
          'My Cart', 
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 22)
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: itemBag.isEmpty
                ? const Center(child: Text("Cart-igaagu waa madhan yahay", style: TextStyle(fontWeight: FontWeight.bold)))
                : ListView.builder(
                    padding: const EdgeInsets.all(15),
                    itemCount: itemBag.length,
                    itemBuilder: (context, index) {
                      final product = itemBag[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(15),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 5))],
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(10),
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.network(
                              product.imgUrl,
                              width: 65, height: 65, fit: BoxFit.cover,
                              errorBuilder: (c, e, s) => const Icon(Icons.image_not_supported),
                            ),
                          ),
                          title: Text(
                            product.title, 
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.black87),
                            maxLines: 1, overflow: TextOverflow.ellipsis
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 5),
                            child: Text(
                              '\$${product.price}', 
                              style: const TextStyle(color: kPrimaryColor, fontWeight: FontWeight.w900, fontSize: 17)
                            ),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_sweep_rounded, color: Colors.redAccent, size: 28),
                            onPressed: () => itemBagNotifier.removeItem(product.pid),
                          ),
                        ),
                      );
                    },
                  ),
          ),

          // --- SECTION-KA MACLUUMAADKA (FORM) ---
          Container(
            padding: const EdgeInsets.all(25),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(topLeft: Radius.circular(35), topRight: Radius.circular(35)),
              boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 20)],
            ),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Macluumaadka soo gaadhsiinta", 
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.black87)
                  ),
                  const Gap(20),

                  _buildStyledField(nameController, "Magacaaga oo buuxa", Icons.person_rounded),
                  const Gap(12),
                  
                  // DROPDOWN STYLED
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 15),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: Colors.grey.shade300, width: 1.5),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        hint: const Text("Dooro magaalada", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black54)),
                        value: selectedCity,
                        items: cities.map((city) => DropdownMenuItem(
                          value: city,
                          child: Text(city, style: const TextStyle(fontWeight: FontWeight.bold)),
                        )).toList(),
                        onChanged: (val) => ref.read(selectedCityProvider.notifier).state = val,
                      ),
                    ),
                  ),
                  const Gap(12),
                  
                  _buildStyledField(addressController, "Xaafadda aad ka joogto", Icons.location_on_rounded),
                  const Gap(12),

                  _buildStyledField(phoneController, "Lambarka talifoonka (063...)", Icons.phone_android_rounded, isPhone: true),
                  const Gap(25),

                  // TOTAL PRICE SECTION
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total Price:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.black54)),
                      Text(
                        '\$${totalPrice.toStringAsFixed(2)}',
                        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: kPrimaryColor)
                      ),
                    ],
                  ),
                  const Gap(20),

                  // CHECKOUT BUTTON
                  SizedBox(
                    width: double.infinity,
                    height: 60,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: kPrimaryColor,
                          elevation: 5,
                          shadowColor: kPrimaryColor.withOpacity(0.4),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
                      onPressed: () {
                        if (itemBag.isEmpty) {
                          _showSnackBar(context, "Cart-igaagu waa madhan yahay");
                        } else if (nameController.text.trim().isEmpty) {
                          _showSnackBar(context, "Fadlan qor magacaaga");
                        } else if (selectedCity == null) {
                          _showSnackBar(context, "Fadlan dooro magaalada");
                        } else if (addressController.text.trim().isEmpty) {
                          _showSnackBar(context, "Fadlan qor xaafadda");
                        } else if (phoneController.text.trim().isEmpty) {
                          _showSnackBar(context, "Fadlan qor lambarkaaga");
                        } else {
                          _showPaymentSelection(context, nameController.text, totalPrice, selectedCity, addressController.text, phoneController.text, itemBag, ref);
                        }
                      },
                      child: const Text(
                        'CHECKOUT NOW',
                        style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 1.1)
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- UI HELPER: TEXTFIELD STYLE ---
  Widget _buildStyledField(TextEditingController controller, String hint, IconData icon, {bool isPhone = false}) {
    return TextField(
      controller: controller,
      keyboardType: isPhone ? TextInputType.phone : TextInputType.text,
      style: const TextStyle(fontWeight: FontWeight.bold),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black38),
        prefixIcon: Icon(icon, color: kPrimaryColor),
        filled: true,
        fillColor: Colors.grey.shade100,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: Colors.grey.shade300, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: kPrimaryColor, width: 2),
        ),
      ),
    );
  }

  // --- PAYMENT DIALOG (FIXED FONTS) ---
  void _showPaymentSelection(BuildContext context, String name, double totalPrice, String city, String address, String phone, List itemBag, WidgetRef ref) {
    double priceInShilling = totalPrice * exchangeRate;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
        title: const Text("Hubinta Dalabka", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _rowInfo("Magaca:", name),
            _rowInfo("Goobta:", "$city, $address"),
            _rowInfo("Tel:", phone),
            const Divider(height: 30, thickness: 1),
            _buildPriceInfo("Wadarta Dollar:", "\$${totalPrice.toStringAsFixed(2)}", Colors.blue),
            const Gap(10),
            _buildPriceInfo("Wadarta Shilling:", "${priceInShilling.toInt()} SL", Colors.green),
          ],
        ),
        actions: [
          _dialogBtn(context, "Dollar (\$)", Colors.blue, () async {
            Navigator.pop(context);
            await _sendOrderToFirebase(name: name, total: totalPrice, city: city, address: address, phoneNumber: phone, items: itemBag, currency: "USD");
            _callDirect("*880*0636229379*$totalPrice#");
          }),
          _dialogBtn(context, "SL Shilling", Colors.green, () async {
            Navigator.pop(context);
            await _sendOrderToFirebase(name: name, total: totalPrice, city: city, address: address, phoneNumber: phone, items: itemBag, currency: "SLSH");
            _callDirect("*220*0636229379*${priceInShilling.toInt()}#");
          }),
        ],
      ),
    );
  }

  Widget _rowInfo(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: RichText(text: TextSpan(style: const TextStyle(color: Colors.black87, fontSize: 14), children: [
        TextSpan(text: "$label ", style: const TextStyle(fontWeight: FontWeight.bold)),
        TextSpan(text: value),
      ])),
    );
  }

  Widget _dialogBtn(BuildContext context, String label, Color color, VoidCallback onTap) {
    return TextButton(onPressed: onTap, child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 16)));
  }

  Widget _buildPriceInfo(String label, String value, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
        Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: color)),
      ],
    );
  }

  void _showSnackBar(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(backgroundColor: kPrimaryColor, content: Text(msg, style: const TextStyle(fontWeight: FontWeight.bold))));
  }
}