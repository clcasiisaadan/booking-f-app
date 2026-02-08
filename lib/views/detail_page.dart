import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';

import '../controllers/product_controller.dart';
import '../controllers/itembag_controller.dart';
import '../model/product_model.dart';

class DetailsPage extends ConsumerWidget {
  final int getIndex;

  const DetailsPage({
    super.key,
    required this.getIndex,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(productNotifierProvider);
    final itemBagNotifier = ref.read(itemBagProvider.notifier);

    if (getIndex < 0 || getIndex >= products.length) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: Text("Alaabta lama helin")),
      );
    }

    final ProductModel product = products[getIndex];

    return Scaffold(
      backgroundColor: Colors.white, // Nadiif ka dhig asalka
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black),
        ),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.favorite_border, color: Colors.black),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 🖼️ Sawirka oo leh Background khafiif ah
              Container(
                height: 300,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(25),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(25),
                  child: product.imgUrl.startsWith('http')
                      ? Image.network(product.imgUrl.split(',')[0], fit: BoxFit.contain)
                      : Image.asset(product.imgUrl, fit: BoxFit.contain),
                ),
              ),
              const Gap(25),

              // 🏷️ Magaca iyo Qiimaha (Qoraal madow oo muuqda)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      product.title,
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900, // Qoraal aad u muuqda
                        color: Colors.black,
                      ),
                    ),
                  ),
                  Text(
                    "\$${product.price.toStringAsFixed(2)}",
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.indigo,
                    ),
                  ),
                ],
              ),
              const Gap(20),

              // 📖 Sharaxaad (Description)
              const Text(
                'Sharaxaad:',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: Colors.black, // Madow saafi ah
                ),
              ),
              const Gap(8),
              Text(
                product.longDescription,
                style: const TextStyle(
                  fontSize: 16,
                  color: Colors.black87, // Madow yar la khafiifiyay laakiin muuqda
                  height: 1.5,
                ),
              ),
              const Gap(30),

              // 🔢 Dooro Tirada (Text-ka halkan si fiican u caddee)
              const Text(
                "Dooro Tirada:",
                style: TextStyle(
                  fontWeight: FontWeight.bold, 
                  fontSize: 18, 
                  color: Colors.black, // Aad u cad
                ),
              ),
              const Gap(15),
              Row(
                children: [
                  _buildQtyBtn(
                    icon: Icons.remove,
                    onPressed: () => ref.read(productNotifierProvider.notifier).decreaseQty(product.pid),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 25),
                    child: Text(
                      product.qty.toString(),
                      style: const TextStyle(
                        fontSize: 24, 
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                  ),
                  _buildQtyBtn(
                    icon: Icons.add,
                    onPressed: () => ref.read(productNotifierProvider.notifier).incrementQty(product.pid),
                  ),
                ],
              ),
              const Gap(120),
            ],
          ),
        ),
      ),

      // 🛒 Badhanka hoose
      bottomSheet: Container(
        height: 90,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        color: Colors.white,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.indigo,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            minimumSize: const Size(double.infinity, 60),
            elevation: 0,
          ),
          onPressed: () {
            itemBagNotifier.addNewItemBag(product);
            ref.read(productNotifierProvider.notifier).resetQty(product.pid);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Waa lagu daray productiga!")),
            );
          },
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.shopping_cart),
              Gap(10),
              Text("ADD TO CART", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ],
          ),
        ),
      ),
    );
  }

  // Badhamada +/- oo leh xuduud madow si ay u muuqdaan
  Widget _buildQtyBtn({required IconData icon, required VoidCallback onPressed}) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black, width: 1.5), // Xuduud madow
        borderRadius: BorderRadius.circular(10),
      ),
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(icon, color: Colors.black, size: 24),
      ),
    );
  }
}