import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:flutter_phone_direct_caller/flutter_phone_direct_caller.dart';
import '../constants/themes.dart';

class AdminOrdersPage extends StatefulWidget {
  const AdminOrdersPage({super.key});

  @override
  State<AdminOrdersPage> createState() => _AdminOrdersPageState();
}

class _AdminOrdersPageState extends State<AdminOrdersPage> {
  int _lastOrderCount = 0;

  final List<String> orderStatuses = [
    "Starting",
    "Pending",
    "Successfully",
  ];

  /// 🔒 STATUS SAFE FUNCTION (ERROR FIX)
  String safeStatus(dynamic status) {
    if (status == null) return "Pending";
    final s = status.toString().trim();
    return orderStatuses.contains(s) ? s : "Pending";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6F9),
      appBar: AppBar(
        backgroundColor: kSecondaryColor,
        title: const Text(
          "Dalabaadka Live-ka ah",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('orders')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("Weli wax dalab ah ma jiraan."));
          }

          final orders = snapshot.data!.docs;

          if (orders.length > _lastOrderCount && _lastOrderCount != 0) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text("🔔 Dalab Cusub ayaa soo dhacay!"),
                  backgroundColor: Colors.green,
                ),
              );
            });
          }
          _lastOrderCount = orders.length;

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final order = orders[index].data() as Map<String, dynamic>;
              final orderId = orders[index].id;

              final customerPhone = order['phoneNumber'] ?? "";
              final currentStatus = safeStatus(order['status']);

              return Card(
                color: Colors.white,
                elevation: 2,
                margin: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                child: ExpansionTile(
                  iconColor: kSecondaryColor,
                  title: Text(
                    order['userName'] ?? "Macmiil",
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A237E),
                    ),
                  ),
                  subtitle: Text(
                    "Price: \$${order['totalPrice']} | $currentStatus",
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFF3E5F5),
                    child: Icon(Icons.shopping_cart,
                        color: kSecondaryColor),
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(15),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _infoTile(Icons.location_city, "Magaalada:",
                              order['city'] ?? "-"),
                          _infoTile(Icons.streetview, "Xaafadda:",
                              order['address'] ?? "-"),
                          _infoTile(
                            Icons.phone,
                            "Tel Macmiilka:",
                            customerPhone.isEmpty
                                ? "Lama hayo"
                                : customerPhone,
                          ),
                          const Gap(12),
                          const Text(
                            "Alaabta la dalbaday:",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const Gap(6),

                          ...(order['items'] as List? ?? []).map((item) {
                            return Padding(
                              padding: const EdgeInsets.only(left: 10),
                              child: Text(
                                "• ${item['title']} - \$${item['price']}",
                              ),
                            );
                          }).toList(),

                          const Gap(15),

                          /// 🔽 STATUS DROPDOWN (100% SAFE)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF5F5F5),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: currentStatus,
                                isExpanded: true,
                                items: orderStatuses.map((status) {
                                  return DropdownMenuItem<String>(
                                    value: status,
                                    child: Text(
                                      status,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: status == "Successfully"
                                            ? Colors.green
                                            : status == "Pending"
                                                ? Colors.orange
                                                : Colors.blue,
                                      ),
                                    ),
                                  );
                                }).toList(),
                                onChanged: (newStatus) async {
                                  if (newStatus == null) return;
                                  await FirebaseFirestore.instance
                                      .collection('orders')
                                      .doc(orderId)
                                      .update({'status': newStatus});
                                },
                              ),
                            ),
                          ),

                          const Gap(20),

                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () async {
                                    if (customerPhone.isNotEmpty) {
                                      await FlutterPhoneDirectCaller
                                          .callNumber(customerPhone);
                                    }
                                  },
                                  icon: const Icon(Icons.phone),
                                  label:
                                      const Text("Wac Macmiilka"),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor:
                                        const Color(0xFF8D6E63),
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 12),
                                    shape: RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                              const Gap(15),
                              IconButton(
                                icon: const Icon(
                                  Icons.check_circle,
                                  color: Colors.blue,
                                  size: 36,
                                ),
                                onPressed: () {
                                  _showDeleteDialog(context, orderId);
                                },
                              ),
                            ],
                          )
                        ],
                      ),
                    )
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _infoTile(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.blueGrey),
          const Gap(8),
          Text(label,
              style: const TextStyle(fontWeight: FontWeight.bold)),
          const Gap(5),
          Expanded(
            child: Text(value, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, String orderId) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Ma hubtaa?"),
        content: const Text(
            "Dalabkan ma dhamaaday? Haddii aad HAA tiraahdo waa la tirtirayaa."),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Maya")),
          TextButton(
            onPressed: () {
              FirebaseFirestore.instance
                  .collection('orders')
                  .doc(orderId)
                  .delete();
              Navigator.pop(context);
            },
            child: const Text(
              "Haa, waa dhamaaday",
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}
