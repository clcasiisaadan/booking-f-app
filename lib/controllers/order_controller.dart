// lib/controllers/order_controller.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../model/order_model.dart';

class OrderNotifier extends StateNotifier<List<OrderModel>> {
  OrderNotifier()
      : super([
          OrderModel(
            orderId: 1001,
            userName: 'Ahmed Ali',
            totalAmount: 149.99,
            date: '2025-12-15',
            status: 'Pending',
            products: ['Sony Headset (x1)', 'Jeans Casri Ah (x2)'],
          ),
          OrderModel(
            orderId: 1002,
            userName: 'Fadumo Abdi',
            totalAmount: 3415.00,
            date: '2025-12-14',
            status: 'Delivered',
            products: ['MacBook Pro (x1)'],
          ),
          OrderModel(
            orderId: 1003,
            userName: 'Mohamed Said',
            totalAmount: 500.00,
            date: '2025-12-13',
            status: 'Shipped',
            products: ['Epson EcoTank (x1)', 'Shaati Cad (x2)'],
          ),
        ]);

  // Wuxuu wax ka beddelayaa Xaaladda Dalabka
  void updateOrderStatus(int orderId, String newStatus) {
    state = [
      for (final order in state)
        if (order.orderId == orderId)
          order.copyWith(status: newStatus)
        else
          order,
    ];
  }
}

final orderNotifierProvider =
    StateNotifierProvider<OrderNotifier, List<OrderModel>>((ref) {
  return OrderNotifier();
});
