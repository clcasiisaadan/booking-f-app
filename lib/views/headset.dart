import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

import '../widgets/card_widget.dart';
import 'detail_page.dart';
import '../controllers/product_controller.dart';
import '../model/product_model.dart';

class HeadsetsScreen extends ConsumerStatefulWidget {
  const HeadsetsScreen({super.key});

  @override
  ConsumerState<HeadsetsScreen> createState() => _HeadsetsScreenState();
}

class _HeadsetsScreenState extends ConsumerState<HeadsetsScreen>
    with SingleTickerProviderStateMixin {
  late final PageController _pageController;
  int _currentPage = 0;

  final List<Map<String, dynamic>> banners = [
    {
      "title": "Headsets Store",
      "subtitle": "Find gaming, music, and pro audio headsets.",
      "image": "assets/headsets/headset1.jpg",
      "button": "Shop Now",
    },
    {
      "title": "Sony WH-1000XM5",
      "subtitle": "Noise cancelling at its best",
      "image": "assets/headsets/headset2.jpg",
      "button": "Shop Sony",
    },
    {
      "title": "AirPods Max",
      "subtitle": "Premium wireless over-ear audio",
      "image": "assets/headsets/headset3.jpg",
      "button": "Shop Apple",
    },
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _autoScroll();
  }

  void _autoScroll() async {
    while (mounted) {
      await Future.delayed(const Duration(seconds: 4));
      if (!mounted) return;
      _currentPage = (_currentPage + 1) % banners.length;
      _pageController.animateToPage(
        _currentPage,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOut,
      );
      if (mounted) setState(() {});
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allProducts = ref.watch(productNotifierProvider);
    final List<ProductModel> headsetProducts =
        allProducts.where((product) => product.category == 'Headset').toList();

    final int itemCount = headsetProducts.length;
    final int hotSalesCount = itemCount < 4 ? itemCount : 4;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Headsets",
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: itemCount == 0
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(30.0),
                child: Text(
                  'Wali ma jirto alaab Headset ah oo la helay. Fadlan ku dar adigoo isticmaalaya Admin Panel.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, color: Colors.grey),
                ),
              ),
            )
          : SingleChildScrollView(
              physics:
                  const BouncingScrollPhysics(), // Waxay ka dhigtaa mid Smooth ah
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  /// 🔥 SLIDER BANNER
                  SizedBox(
                    height: 210,
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: banners.length,
                      itemBuilder: (context, index) {
                        final item = banners[index];
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            color: Colors.deepPurple.shade300,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          padding: const EdgeInsets.all(20),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(item["title"],
                                        style: const TextStyle(
                                            fontSize: 22,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white)),
                                    const Gap(8),
                                    Row(
                                      children: [
                                        const Icon(Icons.headphones,
                                            color: Colors.white, size: 22),
                                        const Gap(6),
                                        Expanded(
                                          child: Text(item["subtitle"],
                                              style: const TextStyle(
                                                  color: Colors.white70,
                                                  fontSize: 13)),
                                        ),
                                      ],
                                    ),
                                    const Gap(15),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 15, vertical: 10),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(25),
                                      ),
                                      child: Text(item["button"],
                                          style: const TextStyle(
                                              color: Colors.deepPurple,
                                              fontWeight: FontWeight.bold)),
                                    )
                                  ],
                                ),
                              ),
                              Expanded(
                                flex: 1,
                                child: Image.asset(
                                  item["image"],
                                  fit: BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) =>
                                      const Icon(Icons.headset_mic,
                                          size: 50, color: Colors.white),
                                ),
                              )
                            ],
                          ),
                        );
                      },
                    ),
                  ),

                  const Gap(20),
                  _sectionTitle("Hot Sales"),
                  const Gap(10),

                  /// 🔥 HOT SALES LIST
                  SizedBox(
                    height: 280,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      itemCount: hotSalesCount,
                      itemBuilder: (context, index) {
                        final product = headsetProducts[index];
                        final originalIndex =
                            allProducts.indexWhere((p) => p.pid == product.pid);

                        return GestureDetector(
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) =>
                                      DetailsPage(getIndex: originalIndex))),
                          child: Container(
                            width: 220,
                            margin: const EdgeInsets.only(right: 10),
                            child:
                                ProductCardWidget(productIndex: originalIndex),
                          ),
                        );
                      },
                    ),
                  ),

                  const Gap(30),
                  _sectionTitle("Featured Headsets"),
                  const Gap(10),

                  /// 🔥 FEATURED PRODUCTS GRID
                  MasonryGridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverSimpleGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2),
                    itemCount: itemCount,
                    itemBuilder: (context, index) {
                      final product = headsetProducts[index];
                      final originalIndex =
                          allProducts.indexWhere((p) => p.pid == product.pid);

                      return GestureDetector(
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) =>
                                    DetailsPage(getIndex: originalIndex))),
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          constraints: const BoxConstraints(
                              minHeight: 250), // Overflow-ka ayay celisaa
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

  Widget _sectionTitle(String title) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const Text("See all", style: TextStyle(color: Colors.deepPurple)),
      ],
    );
  }
}
