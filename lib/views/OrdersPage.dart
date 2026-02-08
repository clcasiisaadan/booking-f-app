import 'package:flutter/material.dart';

class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Tusaale alaabta la iibsaday (Data-dan waxaad ka soo xiri kartaa Firestore mustaqbalka)
    final List<Map<String, dynamic>> myOrders = [
      {
        "name": "iPhone 15 Pro Max",
        "price": "$1,199",
        "image": "https://m.media-amazon.com/images/I/81+GIkwqLIL._AC_UF1000,1000_QL80_.jpg",
        "status": "La keenay"
      },
      {
        "name": "MacBook Air M2",
        "price": "$999",
        "image": "https://m.media-amazon.com/images/I/71f5Eu5lJSL._AC_UF1000,1000_QL80_.jpg",
        "status": "Wadooyinka"
      },
      {
        "name": "Sony WH-1000XM5",
        "price": "$350",
        "image": "https://m.media-amazon.com/images/I/51aXvjzcukL._AC_SL1500_.jpg",
        "status": "La keenay"
      },
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text(
          "Dalabyadayda",
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 20),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: myOrders.isEmpty
          ? _buildEmptyState()
          : ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 15),
              itemCount: myOrders.length,
              itemBuilder: (context, index) {
                return _buildOrderCard(myOrders[index]);
              },
            ),
    );
  }

  // --- 📦 KAARKA ALAABTA ---
  Widget _buildOrderCard(Map<String, dynamic> order) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Sawirka Alaabta
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              order['image'],
              width: 80,
              height: 80,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 15),
          // Faahfaahinta Alaabta
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order['name'],
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1F2937)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 5),
                Text(
                  "Qiimaha: ${order['price']}",
                  style: const TextStyle(color: Color(0xFF8E3B6D), fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 8),
                // Status-ka (La keenay/Wadooyinka)
                Row(
                  children: [
                    Icon(
                      order['status'] == "La keenay" ? Icons.check_circle : Icons.local_shipping,
                      size: 14,
                      color: order['status'] == "La keenay" ? Colors.green : Colors.orange,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      order['status'],
                      style: TextStyle(
                        fontSize: 12,
                        color: order['status'] == "La keenay" ? Colors.green : Colors.orange,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Badhan yar oo menu ah
          const Icon(Icons.chevron_right, color: Colors.grey),
        ],
      ),
    );
  }

  // --- 📭 HADDII ALAAB LA IIBSADAY AYSAN JIRIN ---
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.shopping_bag_outlined, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 15),
          const Text("Wali waxba ma iibsan!", style: TextStyle(color: Colors.grey, fontSize: 16)),
        ],
      ),
    );
  }
}