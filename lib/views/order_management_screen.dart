// lib/views/order_management_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../controllers/order_controller.dart';

class OrderManagementScreen extends ConsumerWidget {
  const OrderManagementScreen({super.key});

  // Liiska xaaladaha la dooran karo
  final List<String> statuses = const [
    'Pending',
    'Shipped',
    'Delivered',
    'Cancelled'
  ];

  // Wuxuu muujinayaa midab ku saleysan xaaladda
  Color _getStatusColor(String status) {
    switch (status) {
      case 'Delivered':
        return Colors.green;
      case 'Shipped':
        return Colors.blue;
      case 'Pending':
        return Colors.orange;
      case 'Cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(orderNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Maareynta Dalabaadka'),
        backgroundColor: Colors.deepPurple,
      ),
      body: orders.isEmpty
          ? const Center(child: Text('Wali ma jiraan dalabaad la helay.'))
          : ListView.builder(
              itemCount: orders.length,
              itemBuilder: (context, index) {
                final order = orders[index];
                return Card(
                  margin:
                      const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                  child: ExpansionTile(
                    leading: CircleAvatar(
                      backgroundColor: _getStatusColor(order.status),
                      child: Text(
                        order.orderId.toString(),
                        style:
                            const TextStyle(color: Colors.white, fontSize: 12),
                      ),
                    ),
                    title: Text(
                      'Dalabka #${order.orderId} - ${order.userName}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                        'Qiimaha Guud: \$${order.totalAmount.toStringAsFixed(2)}'),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _getStatusColor(order.status).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        order.status,
                        style: TextStyle(
                            color: _getStatusColor(order.status),
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Alaabta La Dalbaday:',
                                style: TextStyle(fontWeight: FontWeight.bold)),
                            ...order.products
                                .map((p) => Padding(
                                      padding: const EdgeInsets.only(
                                          left: 8.0, top: 4),
                                      child: Text('- $p',
                                          style: const TextStyle(
                                              color: Colors.grey)),
                                    ))
                                .toList(),
                            const Divider(height: 20),
                            const Text('Beddel Xaaladda:',
                                style: TextStyle(fontWeight: FontWeight.bold)),
                            DropdownButton<String>(
                              value: order.status,
                              isExpanded: true,
                              items: statuses.map((String status) {
                                return DropdownMenuItem<String>(
                                  value: status,
                                  child: Text(status,
                                      style: TextStyle(
                                          color: _getStatusColor(status))),
                                );
                              }).toList(),
                              onChanged: (String? newStatus) {
                                if (newStatus != null) {
                                  ref
                                      .read(orderNotifierProvider.notifier)
                                      .updateOrderStatus(
                                          order.orderId, newStatus);
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
