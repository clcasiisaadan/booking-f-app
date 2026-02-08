import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:sarifle/constants/themes.dart';
import 'package:sarifle/controllers/itembag_controller.dart';
import 'package:sarifle/controllers/product_controller.dart';
import 'package:sarifle/views/Login%20Screen.dart' hide HomePage2;
import 'package:sarifle/views/detail_page.dart';
import 'package:sarifle/views/AdminOrdersPage.dart';
import 'package:sarifle/widgets/card_widget.dart';
import 'package:sarifle/views/manageproductspage1.dart';
import 'package:sarifle/views/AdminAnnouncementPage.dart';
import 'package:sarifle/views/admin_balance_sheet.dart';
import '../model/product_model.dart';

final currentIndexProvider = StateProvider<int>((ref) => 0);
final isAdminProvider = StateProvider<bool>((ref) => false);
final selectedCategoryProvider = StateProvider<String>((ref) => 'All');

class HomePage2 extends ConsumerWidget {
  const HomePage2({super.key});

  // --- CATEGORIES-KA OO LA MID AH KUWA MANAGE PAGE-KA ---
  final List<String> categories = const [
    'All',
    'Women', 
    'Curve', 
    'Kids', 
    'Men', 
    'Shoes', 
    'Jewelry', 
    'Baby', 
    'Tops', 
    'Men Fashion',
    'Electronics'
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allProducts = ref.watch(productNotifierProvider);
    final itemBag = ref.watch(itemBagProvider);
    final currentIndex = ref.watch(currentIndexProvider);
    final isAdmin = ref.watch(isAdminProvider);
    final selectedCategory = ref.watch(selectedCategoryProvider);

    final List<ProductModel> filteredProducts = selectedCategory == 'All'
        ? allProducts
        : allProducts
            .where((p) => p.category.trim() == selectedCategory)
            .toList();

    final List<Widget> screens = [
      _buildHomeContent(context, ref, filteredProducts, isAdmin, allProducts),
      const Center(
          child: Text("Cart Page",
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: Colors.black))),
      _buildUserOrdersList(), 
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: _buildAppBar(context, ref, itemBag.length, isAdmin),
      drawer: _buildDrawer(context, ref, isAdmin), 
      body: Stack(
        children: [
          screens[currentIndex],
          if (!isAdmin) _buildNotificationListener(context),
        ],
      ),
      bottomNavigationBar: _buildBottomNavBar(ref, currentIndex),
    );
  }

  Widget _buildUserOrdersList() {
    final user = FirebaseAuth.instance.currentUser;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .where('userId', isEqualTo: user?.uid)
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(child: Text("Ma jiraan dalabyo aad samaysay."));
        }

        return ListView.builder(
          itemCount: snapshot.data!.docs.length,
          padding: const EdgeInsets.all(15),
          itemBuilder: (context, index) {
            var orderData = snapshot.data!.docs[index];
            String status = orderData['status'] ?? 'Pending';

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              child: ListTile(
                title: Text("Dalabka: #${orderData.id.substring(0, 7)}", 
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Gap(5),
                    Row(
                      children: [
                        const Text("Xaaladda: "),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: _getStatusColor(status),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            status,
                            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                trailing: Text("\$${orderData['totalAmount']}", 
                    style: const TextStyle(color: kPrimaryColor, fontWeight: FontWeight.w900)),
              ),
            );
          },
        );
      },
    );
  }

  Color _getStatusColor(String status) {
    if (status.toLowerCase() == 'pending') return Colors.orange;
    if (status.toLowerCase() == 'starting') return Colors.blue;
    if (status.toLowerCase() == 'delivered') return Colors.green;
    return Colors.grey;
  }

  Widget _buildHomeContent(
      BuildContext context,
      WidgetRef ref,
      List<ProductModel> products,
      bool isAdmin,
      List<ProductModel> allProducts) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Gap(15),
          // --- CATEGORY LIST ---
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: SizedBox(
              height: 50,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                itemCount: categories.length,
                separatorBuilder: (context, index) => const Gap(10),
                itemBuilder: (context, index) {
                  return _categoryChip(ref, categories[index]);
                },
              ),
            ),
          ),
          const Gap(25),
          _sectionHeader('Discover Products'),
          const Gap(15),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: products.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 50),
                      child: Column(
                        children: [
                          Icon(Icons.inventory_2_outlined,
                              size: 60, color: Colors.grey[400]),
                          const Gap(10),
                          const Text("Alaab lama hayo category-gan.",
                              style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.black,
                                  fontWeight: FontWeight.w900)),
                        ],
                      ),
                    ),
                  )
                : MasonryGridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: products.length,
                    gridDelegate:
                        const SliverSimpleGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2),
                    mainAxisSpacing: 15,
                    crossAxisSpacing: 15,
                    itemBuilder: (_, index) {
                      final currentProduct = products[index];
                      final originalIndex = allProducts.indexOf(currentProduct);
print("picture urllllllllllllllllllll: ${products}, Product ID: ${products[index]}"); // Debug print
                      return GestureDetector(
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) =>
                                    DetailsPage(getIndex: originalIndex))),
                        child: ProductCardWidget(productIndex: originalIndex),
                      );
                    },
                  ),
          ),
          const Gap(30),
        ],
      ),
    );
  }

  Widget _categoryChip(WidgetRef ref, String label) {
    final selectedCategory = ref.watch(selectedCategoryProvider);
    final bool isSelected = selectedCategory == label;
    return GestureDetector(
      onTap: () => ref.read(selectedCategoryProvider.notifier).state = label,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? kPrimaryColor : Colors.white,
          borderRadius: BorderRadius.circular(15), // Square round style
          boxShadow: isSelected 
            ? [BoxShadow(color: kPrimaryColor.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))]
            : [const BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
          border: Border.all(
              color: isSelected ? kPrimaryColor : Colors.grey.shade300,
              width: 1.5),
        ),
        child: Text(label,
            style: TextStyle(
                color: isSelected ? Colors.white : Colors.black87,
                fontWeight: FontWeight.w900,
                fontSize: 14)),
      ),
    );
  }

  Widget _buildDrawer(BuildContext context, WidgetRef ref, bool isAdmin) {
    final user = FirebaseAuth.instance.currentUser;
    final String userEmail =
        user?.email ?? (isAdmin ? "admin@Easy.com" : "customer@mail.com");
    final String userName =
        user?.displayName ?? (isAdmin ? "Easy Admin" : "Customer");

    return Drawer(
      width: MediaQuery.of(context).size.width * 0.80,
      backgroundColor: Colors.white,
      child: Column(
        children: [
          UserAccountsDrawerHeader(
            decoration: const BoxDecoration(
              gradient:
                  LinearGradient(colors: [Color(0xFF8E3B6D), Colors.indigo]),
            ),
            currentAccountPicture: const CircleAvatar(
              backgroundColor: Colors.white,
              child: Icon(Icons.person, size: 40, color: Colors.indigo),
            ),
            accountName: Text(userName,
                style:
                    const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
            accountEmail: Text(userEmail,
                style: const TextStyle(fontWeight: FontWeight.w500)),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _customDrawerItem(context, ref, Icons.home_rounded, "Home", 0),
                if (isAdmin) ...[
                  const Divider(),
                  const Padding(
                    padding: EdgeInsets.only(left: 15, top: 10, bottom: 5),
                    child: Text("ADMIN PANEL",
                        style: TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.w900,
                            fontSize: 14)),
                  ),
                  _customDrawerItem(context, ref, Icons.analytics_outlined,
                      "Arag Dalabaadka", 99,
                      isSpecial: true,
                      page: const AdminOrdersPage(),
                      iconColor: Colors.green),
                  _customDrawerItem(context, ref,
                      Icons.dashboard_customize_outlined, "Manage Products", 99,
                      isSpecial: true,
                      page: const ManageProductsPage1(),
                      iconColor: Colors.indigo),
                  _customDrawerItem(context, ref, Icons.campaign_rounded,
                      "Dir Ogeysiis (Promo)", 99,
                      isSpecial: true,
                      page: const AdminNotificationPage(),
                      iconColor: Colors.orange),
                  _customDrawerItem(
                      context,
                      ref,
                      Icons.account_balance_wallet_outlined,
                      "Balance Sheet",
                      99,
                      isSpecial: true,
                      page: const AdminBalanceSheet(),
                      iconColor: Colors.teal),
                ] else ...[
                  const Divider(),
                  _customDrawerItem(
                      context, ref, Icons.shopping_cart_rounded, "My Cart", 1),
                  _customDrawerItem(context, ref, Icons.local_shipping_rounded,
                      "My Orders", 2),
                ],
              ],
            ),
          ),
          const Divider(),
          ListTile(
            leading:
                const Icon(Icons.logout_rounded, color: Colors.red, size: 28),
            title: const Text("Logout",
                style: TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.w900,
                    fontSize: 16)),
            onTap: () {
              ref.read(isAdminProvider.notifier).state = false;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (context) => const LoginScreen()),
                (route) => false,
              );
            },
          ),
          const Gap(20),
        ],
      ),
    );
  }

  Widget _customDrawerItem(BuildContext context, WidgetRef ref, IconData icon,
      String title, int index,
      {bool isSpecial = false, Widget? page, Color? iconColor}) {
    final currentIndex = ref.watch(currentIndexProvider);
    final isSelected = !isSpecial && currentIndex == index;

    return ListTile(
      onTap: () {
        if (isSpecial && page != null) {
          Navigator.pop(context);
          Navigator.push(
              context, MaterialPageRoute(builder: (context) => page));
        } else {
          ref.read(currentIndexProvider.notifier).state = index;
          Navigator.pop(context);
        }
      },
      leading: Icon(icon,
          color: isSelected ? kPrimaryColor : (iconColor ?? Colors.black),
          size: 28),
      title: Text(
        title,
        style: TextStyle(
          color: isSelected ? kPrimaryColor : Colors.black,
          fontWeight: isSelected ? FontWeight.w900 : FontWeight.bold,
          fontSize: 16,
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(
      BuildContext context, WidgetRef ref, int cartCount, bool isAdmin) {
    return AppBar(
      backgroundColor: kSecondaryColor,
      title: const Text("ZENITH",
          style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5)),
      iconTheme: const IconThemeData(color: Colors.white, size: 28),
      actions: [
        if (!isAdmin)
          Padding(
            padding: const EdgeInsets.only(right: 15),
            child: Badge(
              backgroundColor: kPrimaryColor,
              label: Text(cartCount.toString(),
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
              child: IconButton(
                icon: const Icon(Icons.shopping_cart_outlined, size: 28),
                onPressed: () =>
                    ref.read(currentIndexProvider.notifier).state = 1,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildBottomNavBar(WidgetRef ref, int currentIndex) {
    return BottomNavigationBar(
      currentIndex: currentIndex,
      onTap: (index) => ref.read(currentIndexProvider.notifier).state = index,
      selectedItemColor: kPrimaryColor,
      unselectedItemColor: Colors.black,
      selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w900),
      unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700),
      items: const [
        BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_rounded),
            label: 'Home'),
        BottomNavigationBarItem(
            icon: Icon(Icons.shopping_cart_outlined),
            activeIcon: Icon(Icons.shopping_cart_rounded),
            label: 'Cart'),
        BottomNavigationBarItem(
            icon: Icon(Icons.local_shipping_outlined),
            activeIcon: Icon(Icons.local_shipping_rounded),
            label: 'Orders'),
      ],
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Text(title,
          style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: kSecondaryColor)),
    );
  }

  Widget _buildNotificationListener(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('announcements')
          .doc('latest')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasData && snapshot.data!.exists) {
          var data = snapshot.data!.data() as Map<String, dynamic>;
          if (data['active'] == true) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _showDiscountPopup(context, data['title'], data['message']);
            });
          }
        }
        return const SizedBox();
      },
    );
  }

  void _showDiscountPopup(BuildContext context, String title, String msg) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: Colors.redAccent,
        title: Text(title,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.w900)),
        content: Text(msg,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("OK",
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 18))),
        ],
      ),
    );
  }
}