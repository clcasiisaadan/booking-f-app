import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class DeliveryPage extends StatelessWidget {
  final double distance;
  final String address;

  // Driver info
  final String driverName;
  final String driverPhone;

  const DeliveryPage({
    super.key,
    required this.distance,
    required this.address,
    required this.driverName,
    required this.driverPhone,
  });

  String getEstimatedTime() {
    if (distance <= 5) {
      return "15 - 25 daqiiqo";
    } else if (distance <= 10) {
      return "25 - 40 daqiiqo";
    } else {
      return "40 - 60 daqiiqo";
    }
  }

  void callDriver() async {
    final Uri phoneUri = Uri(
      scheme: 'tel',
      path: driverPhone,
    );
    if (await canLaunchUrl(phoneUri)) {
      await launchUrl(phoneUri);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Delivery Status"),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // Order Status
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: const [
                  Icon(Icons.local_shipping, color: Colors.green),
                  SizedBox(width: 10),
                  Text(
                    "Order-kaagu wuu soo dhaw yahay",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  )
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ETA
            Text(
              "⏱ Waqtiga la filayo:",
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              getEstimatedTime(),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.orange,
              ),
            ),

            const SizedBox(height: 20),

            // Driver Info
            Text(
              "👨‍✈️ Darawalka:",
              style: Theme.of(context).textTheme.titleMedium,
            ),

            const SizedBox(height: 10),

            Card(
              child: ListTile(
                leading: const CircleAvatar(
                  child: Icon(Icons.person),
                ),
                title: Text(driverName),
                subtitle: Text(driverPhone),
                trailing: IconButton(
                  icon: const Icon(Icons.call, color: Colors.green),
                  onPressed: callDriver,
                ),
              ),
            ),

            const SizedBox(height: 20),

            Text("📍 Address:"),
            Text(address),

            const Spacer(),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Ku noqo Home"),
              ),
            )
          ],
        ),
      ),
    );
  }
}
