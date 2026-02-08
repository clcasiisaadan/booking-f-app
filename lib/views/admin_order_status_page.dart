import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AdminOrderStatusPage extends StatelessWidget {
  const AdminOrderStatusPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Manage Orders")),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('orders')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("Ma jiraan dalabyo"));
          }

          return ListView.builder(
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              final data =
                  snapshot.data!.docs[index].data() as Map<String, dynamic>;
              final docId = snapshot.data!.docs[index].id;
              final status = data['status'] ?? 'starting';

              return Card(
                margin: const EdgeInsets.all(12),
                child: ListTile(
                  title: Text("Order ID: $docId",
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text("Status: $status"),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) async {
                      await FirebaseFirestore.instance
                          .collection('orders')
                          .doc(docId)
                          .update({'status': value});
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                          value: 'starting', child: Text('Starting')),
                      const PopupMenuItem(
                          value: 'pending', child: Text('Pending')),
                      const PopupMenuItem(
                          value: 'success', child: Text('Success')),
                    ],
                    child: const Icon(Icons.edit),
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
