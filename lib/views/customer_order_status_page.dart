import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:gap/gap.dart';

class CustomerOrderStatusPage extends StatelessWidget {
  const CustomerOrderStatusPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Hubinta inuu qofku galay (Login)
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(body: Center(child: Text("Fadlan marka hore soo gal")));
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text("Dalabyadayda", style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('orders')
            .where('userId', isEqualTo: user.uid)
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text("Wali wax dalab ah maadan samayn", 
              style: TextStyle(fontSize: 16, color: Colors.grey)),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              final doc = snapshot.data!.docs[index];
              final data = doc.data() as Map<String, dynamic>;
              
              // Xogta dalabka
              final status = data['status'] ?? 'starting';
              final totalPrice = data['totalAmount'] ?? '0.0';
              final List items = data['items'] ?? []; // Liiska alaabta la dalbaday

              return Card(
                elevation: 2,
                margin: const EdgeInsets.only(bottom: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Qaybta Sare: ID-ga iyo Xaaladda
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "ID: #${doc.id.substring(0, 8).toUpperCase()}",
                            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
                          ),
                          _statusChip(status),
                        ],
                      ),
                      const Divider(height: 25),
                      
                      // Qaybta Dhexe: Maxaa la dalbaday?
                      Column(
                        children: items.map((item) {
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                color: Colors.grey[200],
                                image: item['image'] != null 
                                  ? DecorationImage(image: NetworkImage(item['image']), fit: BoxFit.cover)
                                  : null,
                              ),
                              child: item['image'] == null ? const Icon(Icons.image) : null,
                            ),
                            title: Text(item['name'] ?? 'Alaab aan la aqoon', 
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: Text("Qty: ${item['quantity'] ?? 1}"),
                            trailing: Text("\$${item['price']}", 
                              style: const TextStyle(fontWeight: FontWeight.bold)),
                          );
                        }).toList(),
                      ),
                      
                      const Divider(height: 25),
                      
                      // Qaybta Hoose: Wadarta Lacagta
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text("Wadarta guud:", 
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          Text("\$$totalPrice", 
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.indigo)),
                        ],
                      ),
                      const Gap(10),
                      
                      // Fariinta Adminka (Status Message)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: _statusColor(status).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(_statusIcon(status), color: _statusColor(status), size: 20),
                            const Gap(10),
                            Expanded(
                              child: Text(
                                _statusText(status),
                                style: TextStyle(color: _statusColor(status), fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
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

  // Widget-ka xaaladda (Starting/Pending/Success)
  Widget _statusChip(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: _statusColor(status),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.toUpperCase(),
        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }

  IconData _statusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'starting': return Icons.play_circle_fill;
      case 'pending': return Icons.access_time_filled;
      case 'success': return Icons.check_circle;
      default: return Icons.info;
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'starting': return Colors.blue;
      case 'pending': return Colors.orange;
      case 'success': return Colors.green;
      default: return Colors.grey;
    }
  }

  String _statusText(String status) {
    switch (status.toLowerCase()) {
      case 'starting': return "Adminku wuu aqbalay, hadda ayaa la bilaabay!";
      case 'pending': return "Dalabkaagu wuu socdaa, fadlan sug xoogaa.";
      case 'success': return "Hambalyo! Dalabkaagii waa lagu guulaystay.";
      default: return "Xaaladda dalabka lama hayo.";
    }
  }
}