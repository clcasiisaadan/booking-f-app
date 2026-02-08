import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:gap/gap.dart';
import 'package:lottie/lottie.dart';

import '../controllers/product_controller.dart';
import '../model/product_model.dart';
import '../widgets/card_widget.dart';
import '../constants/themes.dart';
import 'detail_page.dart';

class ComputerCategoryPage extends ConsumerStatefulWidget {
  const ComputerCategoryPage({super.key});

  @override
  ConsumerState<ComputerCategoryPage> createState() =>
      _ComputerCategoryPageState();
}

class _ComputerCategoryPageState extends ConsumerState<ComputerCategoryPage>
    with SingleTickerProviderStateMixin {
  late final PageController _pageController;
  int _currentPage = 0;

  // 1. Saxitaanka Banners: Waxaan ku daray xogta dhalinaysay error-ka Null (color, icon, button)
  final List<Map<String, dynamic>> banners = [
    {
      "title": "Apple Store",
      "subtitle": "Find the Apple product and accessories you’re looking for",
      "lottie": "assets/products/E-commerce.json",
    },
    {
      "title": "New Arrivals",
      "subtitle": "Discover the latest gadgets and electronics today",
      "lottie": "assets/laptops/E-commerce.json",
      "color": Colors.indigo,
      "icon": Icons.laptop_mac,
      "button": "View More",
    },
    {
      "title": "Fast Delivery",
      "subtitle": "Get your products delivered in no time",
      "lottie": "assets/products/Delivery guy.json",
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
      if (_pageController.hasClients) {
        _currentPage = (_currentPage + 1) % banners.length;
        _pageController.animateToPage(
          _currentPage,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeOut,
        );
        if (mounted) setState(() {});
      }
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

    // 2. Filter-ka Computers-ka
    final List<ProductModel> computerProducts = allProducts
        .where((product) => product.category == 'Computers')
        .toList();

    final int itemCount = computerProducts.length;
    final int hotSalesCount = itemCount < 4 ? itemCount : 4;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Computers",
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: itemCount == 0
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(30.0),
                child: Text(
                  'Wali ma jirto alaab Computer ah. Fadlan ku dar adigoo isticmaalaya Admin Panel.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, color: Colors.grey),
                ),
              ),
            )
          : SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 3. Banner Section oo Lottie leh
                  SizedBox(
                    height: 210,
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: banners.length,
                      onPageChanged: (value) =>
                          setState(() => _currentPage = value),
                      itemBuilder: (context, index) {
                        final item = banners[index];
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            color:
                                item["color"] ?? Colors.blue, // Fallback color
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
                                    Text(item["title"] ?? "Store",
                                        style: const TextStyle(
                                            fontSize: 22,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white)),
                                    const Gap(8),
                                    Row(
                                      children: [
                                        Icon(item["icon"] ?? Icons.star,
                                            color: Colors.white, size: 22),
                                        const Gap(6),
                                        Expanded(
                                          child: Text(item["subtitle"] ?? "",
                                              maxLines: 2,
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
                                      child: Text(item["button"] ?? "Shop Now",
                                          style: TextStyle(
                                              color: item["color"],
                                              fontWeight: FontWeight.bold)),
                                    )
                                  ],
                                ),
                              ),
                              Expanded(
                                flex: 1,
                                child: Lottie.asset(
                                  item["lottie"],
                                  fit: BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) =>
                                      const Icon(Icons.computer,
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
                  SizedBox(
                    height: 280,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: hotSalesCount,
                      itemBuilder: (context, index) {
                        final product = computerProducts[index];
                        final originalIndex =
                            allProducts.indexWhere((p) => p.pid == product.pid);
                        return GestureDetector(
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) =>
                                      DetailsPage(getIndex: originalIndex))),
                          child: SizedBox(
                            width: 220,
                            child:
                                ProductCardWidget(productIndex: originalIndex),
                          ),
                        );
                      },
                    ),
                  ),
                  const Gap(30),
                  _sectionTitle("Featured Computers"),
                  const Gap(10),
                  MasonryGridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverSimpleGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2),
                    itemCount: itemCount,
                    itemBuilder: (context, index) {
                      final product = computerProducts[index];
                      final originalIndex =
                          allProducts.indexWhere((p) => p.pid == product.pid);
                      return GestureDetector(
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) =>
                                    DetailsPage(getIndex: originalIndex))),
                        child: Padding(
                          padding: const EdgeInsets.all(4.0),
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
        const Text("See all", style: TextStyle(color: Colors.indigo)),
      ],
    );
  }
}
