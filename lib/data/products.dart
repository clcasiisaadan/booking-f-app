import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:gap/gap.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:lottie/lottie.dart';
import 'package:sarifle/constants/themes.dart';
import 'package:sarifle/controllers/itembag_controller.dart';
import 'package:sarifle/controllers/product_controller.dart';
import 'package:sarifle/views/detail_page.dart';

import '../widgets/card_widget.dart';
import '../widgets/chip_widget.dart';

final currentIndexProvider = StateProvider<int>((ref) => 0);

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(productNotifierProvider);
    final itemBag = ref.watch(itemBagProvider);
    final currentIndex = ref.watch(currentIndexProvider);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF082B44), // Midabka Ourstore.com
        elevation: 0,
        title: const Text("Ourstore.com",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 20, top: 10),
            child: Badge(
              label: Text(itemBag.length.toString()),
              child: const Icon(Icons.local_mall_outlined, color: Colors.white),
            ),
          ),
        ],
      ),
      body: IndexedStack(
        index: currentIndex,
        children: [
          _buildHomeContent(context, products),
          const Center(child: Text("Favorites Page")),
          const Center(child: Text("Contact Page")),
          const Center(child: Text("Profile Page")),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: currentIndex,
        onTap: (index) => ref.read(currentIndexProvider.notifier).state = index,
        selectedItemColor: Colors.purple,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(
              icon: Icon(Icons.favorite), label: 'Favorite'),
          BottomNavigationBarItem(
              icon: Icon(Icons.contact_mail), label: 'Contact'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }

  Widget _buildHomeContent(BuildContext context, List products) {
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Banner-ka Apple Store (Sida sawirkaaga)
                _buildPromoBanner(),
                const Gap(20),

                // Categories
                const SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChipWidget(chipLabel: 'All'),
                      Gap(10),
                      ChipWidget(chipLabel: 'Computers'),
                      Gap(10),
                      ChipWidget(chipLabel: 'Headset'),
                      Gap(10),
                      ChipWidget(chipLabel: 'Phones'),
                    ],
                  ),
                ),
                const Gap(25),
                const Text("Hot Sales",
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const Gap(10),
              ],
            ),
          ),
        ),

        // GRID-KA PRODUCTS-KA OO LEH SAWRIO DHAB AH
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 15),
          sliver: SliverMasonryGrid.count(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            itemBuilder: (context, index) {
              final product = products[index];
              return _buildProductCard(context, product, index);
            },
            childCount: products.length,
          ),
        ),
        const SliverGap(20),
      ],
    );
  }

  Widget _buildProductCard(BuildContext context, dynamic product, int index) {
    return GestureDetector(
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => DetailsPage(getIndex: index))),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 5)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(15)),
              child: Image.network(
                // Halkan waxaan ku isticmaalnay sawirro dhab ah oo internet-ka ah
                _getImageUrl(product.title),
                height: 150,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    const Icon(Icons.image, size: 50),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.title,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text("\$${product.price}",
                      style: const TextStyle(
                          color: Colors.purple, fontWeight: FontWeight.bold)),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  // Shaqadan waxay soo saaraysaa sawir dhab ah iyadoo fiirinaysa magaca
  String _getImageUrl(String title) {
    if (title.toLowerCase().contains('macbook')) {
      return "https://m.media-amazon.com/images/I/61CHpSOnKLL._AC_SL1500_.jpg";
    }
    if (title.toLowerCase().contains('iphone')) {
      return "https://m.media-amazon.com/images/I/618Bb+Qz7tL._AC_SL1500_.jpg";
    }
    if (title.toLowerCase().contains('sony')) {
      return "https://m.media-amazon.com/images/I/51SKmu2G9FL._AC_SL1500_.jpg";
    }
    if (title.toLowerCase().contains('canon')) {
      return "https://m.media-amazon.com/images/I/71EWRyqzw0L._AC_SL1500_.jpg";
    }
    return "https://m.media-amazon.com/images/I/71fV6Xz7t9L._AC_SL1500_.jpg"; // Default
  }

  Widget _buildPromoBanner() {
    return Container(
      width: double.infinity,
      height: 160,
      decoration: BoxDecoration(
        color: const Color(0xFF6A3664),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Stack(
        children: [
          const Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Apple Store",
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold)),
                Text("Find the Apple products\nyou're looking for",
                    style: TextStyle(color: Colors.white70)),
              ],
            ),
          ),
          Positioned(
            right: 10,
            child: Image.network(
              "https://purepng.com/public/uploads/large/purepng.com-apple-iphone-x-frontappleapple-iphone-iphone-xiphone-10iphone-x-frontsmartphonemobile-215250667468yv3jt.png",
              height: 150,
            ),
          )
        ],
      ),
    );
  }
}
