import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:sarifle/constants/themes.dart';
import 'package:intl/intl.dart';
import 'package:gap/gap.dart';

class AdminBalanceSheet extends StatefulWidget {
  const AdminBalanceSheet({super.key});

  @override
  State<AdminBalanceSheet> createState() => _AdminBalanceSheetState();
}

class _AdminBalanceSheetState extends State<AdminBalanceSheet> {
  DateTime selectedDate = DateTime.now();

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2023),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: Colors.brown),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != selectedDate) {
      setState(() => selectedDate = picked);
    }
  }

  Future<void> _deleteOrder(String docId) async {
    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: const Text("Ma hubtaa?"),
        content: const Text("Dalabkan si joogto ah ayaa loo tirtirayaa."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Maya")),
          TextButton(
            onPressed: () async {
              await FirebaseFirestore.instance.collection('orders').doc(docId).delete();
              if (mounted) Navigator.pop(context);
            },
            child: const Text("Haa, Tirtir", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    DateTime startOfDay = DateTime(selectedDate.year, selectedDate.month, selectedDate.day, 0, 0, 0);
    DateTime endOfDay = DateTime(selectedDate.year, selectedDate.month, selectedDate.day, 23, 59, 59);

    return Scaffold(
      backgroundColor: const Color(0xFFF3F5F7),
      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        backgroundColor: kSecondaryColor,
        title: const Text("Xisaabinta Maalinlaha", 
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
        actions: [
          IconButton(
            onPressed: () => _selectDate(context),
            icon: const Icon(Icons.calendar_month_outlined, color: Colors.white),
          ),
          const Gap(10),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('orders')
            .where('createdAt', isGreaterThanOrEqualTo: startOfDay)
            .where('createdAt', isLessThanOrEqualTo: endOfDay)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return const Center(child: Text("Khalad ayaa dhacay!"));
          }

          double currentTotalProfit = 0;
          final orders = snapshot.data?.docs ?? [];

          for (var doc in orders) {
            final data = doc.data() as Map<String, dynamic>;
            final items = data['items'] as List<dynamic>? ?? [];
            
            var rawGlobalCost = data['costPrice'] ?? data['costprice'];
            double globalCost = 0.0;
            if (rawGlobalCost != null) {
              globalCost = double.tryParse(rawGlobalCost.toString()) ?? 0.0;
            }

            for (var item in items) {
              double salePrice = (item['price'] as num? ?? 0.0).toDouble();
              var rawItemCost = item['costPrice'] ?? item['costprice'];
              double costPrice = globalCost;
              
              if (rawItemCost != null) {
                costPrice = double.tryParse(rawItemCost.toString()) ?? globalCost;
              }
              
              int qty = (item['quantity'] ?? 1).toInt();
              currentTotalProfit += (salePrice - costPrice) * qty;
            }
          }

          return Column(
            children: [
              _buildHeaderSection(),
              Expanded(
                child: orders.isEmpty 
                  ? _buildEmptyState() 
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      itemCount: orders.length,
                      itemBuilder: (context, index) {
                        final doc = orders[index];
                        final data = doc.data() as Map<String, dynamic>;
                        return _buildModernOrderCard(data, doc.id);
                      },
                    ),
              ),
              _buildBottomSummary(currentTotalProfit),
            ],
          );
        },
      ),
    );
  }

  Widget _buildModernOrderCard(Map<String, dynamic> data, String docId) {
    final items = data['items'] as List<dynamic>? ?? [];
    String userName = data['userName'] ?? 'Macaamiil aan la aqoon';
    String phoneNumber = data['phoneNumber'] ?? 'No Phone';

    var rawGlobalCost = data['costPrice'] ?? data['costprice'];
    double globalCost = 0.0;
    if (rawGlobalCost != null) {
      globalCost = double.tryParse(rawGlobalCost.toString()) ?? 0.0;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Stack(
        children: [
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Colors.brown.withOpacity(0.1), shape: BoxShape.circle),
                child: const Icon(Icons.person_outline, color: Colors.brown, size: 22),
              ),
              title: Text(userName, 
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87)),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(phoneNumber, style: const TextStyle(fontSize: 13, color: Colors.grey)),
                  Text("Total: \$${(data['totalPrice'] ?? 0.0)}", 
                    style: const TextStyle(color: Colors.brown, fontWeight: FontWeight.bold, fontSize: 14)),
                ],
              ),
              children: [
                const Divider(height: 1, indent: 20, endIndent: 20, color: Color(0xFFEEEEEE)),
                ...items.map((item) {
                  double price = (item['price'] as num? ?? 0.0).toDouble();
                  var rawItemCost = item['costPrice'] ?? item['costprice'];
                  double cost = globalCost;
                  if (rawItemCost != null) {
                    cost = double.tryParse(rawItemCost.toString()) ?? globalCost;
                  }
                  
                  int qty = (item['quantity'] ?? 1).toInt();
                  double profit = (price - cost) * qty;

                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.03),
                      borderRadius: BorderRadius.circular(10)
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item['title'] ?? 'No Title', 
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold, 
                                  fontSize: 15, 
                                  color: Colors.black,
                                ),
                              ),
                              const Gap(4),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(5)),
                                    child: Text("Qty: $qty", style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                  ),
                                  const Gap(10),
                                  Text("Cost: \$${cost.toStringAsFixed(2)}", 
                                    style: const TextStyle(fontSize: 12, color: Colors.blueGrey)),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text("\$${price.toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87)),
                            Container(
                              margin: const EdgeInsets.only(top: 4), // ✅ HALKAN AYAA LA SAXAY
                              child: Text(
                                "${profit >= 0 ? '+' : ''}\$${profit.toStringAsFixed(2)}", 
                                style: TextStyle(
                                  fontSize: 13, 
                                  color: profit >= 0 ? Colors.green[700] : Colors.red, 
                                  fontWeight: FontWeight.bold
                                )
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }).toList(),
                const Gap(15),
              ],
            ),
          ),
          Positioned(
            top: 5,
            right: 5,
            child: IconButton(
              onPressed: () => _deleteOrder(docId),
              icon: Icon(Icons.delete_outline, color: Colors.red.withOpacity(0.6), size: 20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: const BoxDecoration(
        color: kSecondaryColor,
        borderRadius: BorderRadius.only(bottomLeft: Radius.circular(30), bottomRight: Radius.circular(30)),
      ),
      child: Column(
        children: [
          const Text("Taariikhda la eegayo", style: TextStyle(color: Colors.white70, fontSize: 14)),
          const Gap(5),
          Text(DateFormat('EEEE, dd MMM yyyy').format(selectedDate), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(child: Text("Maalintan wax dalab ah ma jiro", style: TextStyle(color: Colors.grey)));
  }

  Widget _buildBottomSummary(double total) {
    return Container(
      padding: const EdgeInsets.all(25),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(topLeft: Radius.circular(35), topRight: Radius.circular(35)),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 15)],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text("FAA'IIDADA GUUD", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
          Text("\$${total.toStringAsFixed(2)}", style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.brown)),
        ],
      ),
    );
  }
}