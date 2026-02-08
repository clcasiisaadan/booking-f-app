import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:gap/gap.dart';

import '../controllers/product_controller.dart';
import '../model/product_model.dart';
import '../widgets/card_widget.dart';
import 'detail_page.dart';

class CamerasScreen extends ConsumerWidget {
  const CamerasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allProducts = ref.watch(productNotifierProvider);

    // 🔍 KALA SHAANDHEYNTA: KALIYA alaabta leh category 'Cameras'
    final List<ProductModel> filteredProducts =
        allProducts.where((product) => product.category == 'Cameras').toList();

    final int itemCount = filteredProducts.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Cameras"),
        centerTitle: true,
      ),
      body: itemCount == 0
          ? const Center(
              child: Text(
                'Wali ma jirto alaab Camera ah oo la helay.',
                style: TextStyle(fontSize: 18, color: Colors.grey),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Featured Cameras',
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const Gap(10),
                  MasonryGridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverSimpleGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2),
                    itemCount: itemCount,
                    itemBuilder: (context, index) {
                      final product = filteredProducts[index];
                      final originalIndex =
                          allProducts.indexWhere((p) => p.pid == product.pid);

                      return GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  DetailsPage(getIndex: originalIndex),
                            ),
                          );
                        },
                        child: SizedBox(
                          height: 240,
                          child: ProductCardWidget(productIndex: originalIndex),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
    );
  }
}
