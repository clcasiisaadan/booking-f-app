// lib/model/order_model.dart

class OrderModel {
  final int orderId;
  final String userName;
  final double totalAmount;
  final String date;
  final String status; // Pending, Shipped, Delivered
  final List<String> products; // Tusaale: Magacyada alaabta

  OrderModel({
    required this.orderId,
    required this.userName,
    required this.totalAmount,
    required this.date,
    required this.status,
    required this.products,
  });

  OrderModel copyWith({
    String? status,
  }) {
    return OrderModel(
      orderId: orderId,
      userName: userName,
      totalAmount: totalAmount,
      date: date,
      status: status ?? this.status,
      products: products,
    );
  }
}
