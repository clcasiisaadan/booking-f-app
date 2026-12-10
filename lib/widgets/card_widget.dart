import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import '../controllers/itembag_controller.dart';
import '../controllers/product_controller.dart';

class ProductCardWidget extends ConsumerWidget {
  const ProductCardWidget({
    super.key,
    this.productIndex,
    this.title,
    this.price,
    this.image,
  });

  final int? productIndex;
  final String? title;
  final String? price;
  final String? image;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productList = ref.watch(productNotifierProvider);

    // 1. Hubi meesha xogta laga keenayo
    final bool fromFirebase = productIndex == null;

    // 2. Iska ilaali RangeError
    if (!fromFirebase && (productIndex! >= productList.length)) {
      return const SizedBox.shrink();
    }

    // 3. Xogta Product-ka
    final String finalTitle =
        fromFirebase ? title ?? 'No Title' : productList[productIndex!].title;
    final String rawPrice = fromFirebase
        ? price ?? '0'
        : productList[productIndex!].price.toString();
    final String finalPrice = rawPrice.endsWith('.0')
        ? rawPrice.substring(0, rawPrice.length - 2)
        : rawPrice;
    final String finalImage =
        fromFirebase ? image ?? '' : productList[productIndex!].imgUrl;
    final bool isSelected =
        fromFirebase ? false : productList[productIndex!].isSelected;

    return Container(
      margin: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            offset: const Offset(0, 4),
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min, // 👈 Muhiim: Si error-ka loo xalliyo
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // IMAGE SECTION
          // Waxaan ka saarnay Expanded si uusan error u bixin
          Container(
            height: 140, // 👈 Dherer go'an sii sawirka
            width: double.infinity,
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Hero(
                tag: fromFirebase
                    ? "$finalTitle$productIndex"
                    : productList[productIndex!].pid,
                child: _buildImage(finalImage),
              ),
            ),
          ),

          // DETAILS SECTION
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  finalTitle,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 13),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const Gap(2),
                Text(
                  fromFirebase
                      ? "Our Selection"
                      : productList[productIndex!].shortDescription,
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 10),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const Gap(8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "$finalPrice SL SH",
                      style: const TextStyle(
                          fontWeight: FontWeight.w900, fontSize: 14),
                    ),
                    if (!fromFirebase)
                      GestureDetector(
                        onTap: () {
                          final product = productList[productIndex!];
                          if (!product.isSelected) {
                            ref
                                .read(itemBagProvider.notifier)
                                .addNewItemBag(product);
                          } else {
                            ref
                                .read(itemBagProvider.notifier)
                                .removeItem(product.pid);
                          }
                        },
                        child: Icon(
                          isSelected ? Icons.check_circle : Icons.add_circle,
                          size: 24,
                          color: isSelected ? Colors.green : Colors.black,
                        ),
                      ),
                  ],
                ),
                const Gap(8),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // SHAQADA SAWIRKA (Waa la sifeeyey)
  Widget _buildImage(String imagePath) {
    if (imagePath.isEmpty) {
      return const Center(
          child: Icon(Icons.image_outlined, color: Colors.grey));
    }

    if (imagePath.startsWith('http')) {
      return Image.network(
        imagePath,
        fit: BoxFit.contain,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return const Center(child: CircularProgressIndicator(strokeWidth: 2));
        },
        errorBuilder: (context, error, stackTrace) =>
            const Icon(Icons.broken_image, color: Colors.grey),
      );
    } else if (imagePath.startsWith('/') || imagePath.contains('cache')) {
      return Image.file(File(imagePath), fit: BoxFit.contain);
    } else {
      return Image.asset(
        imagePath,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) =>
            const Icon(Icons.image_not_supported),
      );
    }
  }
}