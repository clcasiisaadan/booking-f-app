import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:url_launcher/url_launcher.dart';

// View-yadaada 
import 'package:sarifle/views/adminProvider.dart' hide HomePage;
import 'package:sarifle/views/home_page.dart';
import 'package:sarifle/constants/themes.dart';
import 'package:sarifle/controllers/itembag_controller.dart';
import 'package:sarifle/controllers/product_controller.dart';
import 'package:sarifle/views/Login Screen.dart';
import 'package:sarifle/views/detail_page.dart';
import 'package:sarifle/views/customer_order_status_page.dart';
import 'package:sarifle/views/cart_page.dart';
import 'package:sarifle/views/contact_page.dart';
import 'package:sarifle/views/AdminOrdersPage.dart';
import 'package:sarifle/views/AdminAnnouncementPage.dart';
import '../widgets/ads_banner_widget.dart';
import '../widgets/card_widget.dart';
import '../model/product_model.dart'; // Hubi inuu ku jiro product_model

// --- Providers ---
final currentIndexProvider = StateProvider<int>((ref) => 0);
final isAdminProvider = StateProvider<bool>((ref) => false);
final selectedCategoryProvider = StateProvider<String>((ref) => 'All');

// --- Category Model ---
class CategoryItem {
  final String title;
  final String imageUrl;
  CategoryItem({required this.title, required this.imageUrl});
}

// Liiska Category-yada (Hubi in Titles-ku ay la mid yihiin kuwa Admin-ka)
final List<CategoryItem> categoryList = [
  CategoryItem(title: "All", imageUrl: "assets/all.png"),
   CategoryItem(title: "Electronics", imageUrl: "assets/laptops/electronics.jpg"),
  CategoryItem(title: "Women", imageUrl: "assets/laptops/women.jpg"),
  CategoryItem(title: "Kids", imageUrl: " assets/laptops/baby.jpg"),
  CategoryItem(title: "Men", imageUrl: "assets/laptops/men.jpg"),
  CategoryItem(title: "Shoes", imageUrl: "assets/laptops/shoes.jpg"),
  CategoryItem(title: "Jewelry", imageUrl: "assets/laptops/jwelery.jpg"),
  CategoryItem(title: "Baby", imageUrl: "assets/laptops/baby.jpg"),
 
  
];

class HomePage1 extends ConsumerWidget {
  const HomePage1({super.key});

  Future<void> _launchWhatsApp(BuildContext context) async {
    const String phoneNumber = "25261XXXXXXX"; 
    final String url = "https://wa.me/$phoneNumber";
    final Uri uri = Uri.parse(url);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint("WhatsApp Error: $e");
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 1. Hel dhammaan alaabta ka imaanaysa database-ka
    final List<ProductModel> allProducts = ref.watch(productNotifierProvider);
    final itemBag = ref.watch(itemBagProvider);
    final currentIndex = ref.watch(currentIndexProvider);
    final isAdmin = ref.watch(isAdminProvider);
    final selectedCategory = ref.watch(selectedCategoryProvider);

    // 2. --- LOGIC-GA KALA SOOCIDDA (XALLINTA DHIBKAAGA) ---
    final List<ProductModel> filteredProducts = selectedCategory == 'All'
        ? allProducts
        : allProducts.where((product) {
            // Halkan waxaan ku xaqiijinaynaa in Category-ga alaabta uu si sax ah ula mid yahay kan la doortay
            // Waxaan isticmaalaynaa trim() si meelaha banaan (spaces) aysan dhib u keenin
            return product.category.trim() == selectedCategory.trim();
          }).toList();

    // Hot sales waxay ka dhex muuqanayaan kaliya category-ga la doortay
    final hotSalesCount = filteredProducts.length < 4 ? filteredProducts.length : 4;

    final List<Widget> screens = [
      _buildHomeContent(context, ref, filteredProducts, hotSalesCount, isAdmin, allProducts),
      const SupportPage(),
      const OurStoreLottieApp(),
      const CustomerOrderStatusPage(),
      const EcommerceProfile(),
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: currentIndex == 4 ? null : _buildAppBar(context, ref, itemBag.length, isAdmin) as PreferredSizeWidget,
      drawer: _buildDrawer(context, ref, isAdmin), 
      body: screens[currentIndex],
      floatingActionButton: (currentIndex == 0)
          ? FloatingActionButton(
              onPressed: () => _launchWhatsApp(context),
              backgroundColor: const Color(0xFF25D366),
              elevation: 8,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              child: const Icon(Icons.chat_bubble_rounded, color: Colors.white, size: 28),
            )
          : null,
      bottomNavigationBar: _buildBottomNavBar(ref, currentIndex),
    );
  }

  Widget _buildHomeContent(BuildContext context, WidgetRef ref, List<ProductModel> products, int hotSalesCount, bool isAdmin, List<ProductModel> allProducts) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Gap(15),
          if (!isAdmin) ...[const AdsBannerWidget(), const Gap(15)],
          
          // Qaybta Goobooyinka Categories-ka
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: categoryList.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 5, 
                mainAxisSpacing: 10,
                crossAxisSpacing: 5,
                childAspectRatio: 0.8,
              ),
              itemBuilder: (context, index) {
                final item = categoryList[index];
                final isSelected = ref.watch(selectedCategoryProvider) == item.title;
                return GestureDetector(
                  onTap: () => ref.read(selectedCategoryProvider.notifier).state = item.title,
                  child: Column(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected ? const Color(0xFF8E3B6D) : Colors.grey.shade200,
                            width: 2.5,
                          ),
                        ),
                        child: CircleAvatar(
                          radius: 28,
                          backgroundColor: const Color(0xFFF5F5F5),
                          backgroundImage: AssetImage(item.imageUrl),
                        ),
                      ),
                      const Gap(5),
                      Text(item.title, 
                        style: TextStyle(
                          fontSize: 10, 
                          color: isSelected ? const Color(0xFF8E3B6D) : Colors.black,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500
                        ), 
                        textAlign: TextAlign.center, 
                        overflow: TextOverflow.ellipsis
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          const Gap(25),
          _sectionHeader(ref.watch(selectedCategoryProvider) == "All" ? 'Hot Sales' : '${ref.watch(selectedCategoryProvider)} Hot Deals'),
          const Gap(10),
          if (products.isEmpty)
            const Center(child: Padding(
              padding: EdgeInsets.all(20.0),
              child: Text("Hadda alaab ma taalo category-gan"),
            ))
          else
            SizedBox(
              height: 280,
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                scrollDirection: Axis.horizontal,
                itemCount: hotSalesCount,
                itemBuilder: (_, index) {
                   final product = products[index];
                   final globalIndex = allProducts.indexOf(product);
                   return Container(
                    width: 200,
                    margin: const EdgeInsets.only(right: 15),
                    child: ProductCardWidget(productIndex: globalIndex),
                  );
                },
              ),
            ),

          const Gap(25),
          _sectionHeader('All Products'),
          const Gap(15),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: products.isEmpty ? const SizedBox() : MasonryGridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: products.length,
              gridDelegate: const SliverSimpleGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2),
              mainAxisSpacing: 15,
              crossAxisSpacing: 15,
              itemBuilder: (_, index) {
                final product = products[index];
                final globalIndex = allProducts.indexOf(product);
                return GestureDetector(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DetailsPage(getIndex: globalIndex))),
                  child: ProductCardWidget(productIndex: globalIndex),
                );
              },
            ),
          ),
          const Gap(30),
        ],
      ),
    );
  }

  // --- Drawer, AppBar & BottomNavBar Logic (sidoodii hore) ---
  Widget _buildDrawer(BuildContext context, WidgetRef ref, bool isAdmin) {
    final user = FirebaseAuth.instance.currentUser;
    return Drawer(
      backgroundColor: Colors.white,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.only(top: 60, left: 20, right: 20, bottom: 30),
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [Color(0xFF8E3B6D), kSecondaryColor]),
              borderRadius: BorderRadius.only(bottomLeft: Radius.circular(30), bottomRight: Radius.circular(30)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CircleAvatar(radius: 35, backgroundColor: Colors.white, child: Icon(Icons.person, size: 45, color: kSecondaryColor)),
                const Gap(15),
                Text(user?.displayName ?? "User Name", style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                Text(user?.email ?? "User Email", style: const TextStyle(color: Colors.white70, fontSize: 14)),
              ],
            ),
          ),
          const Gap(10),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              children: [
                _customDrawerItem(context, ref, Icons.home_rounded, "Home", 0),
                if (isAdmin) ...[
                  const Divider(color: Color(0xFFEEEEEE)),
                  _customDrawerItem(context, ref, Icons.analytics_rounded, "Orders", 3),
                  _customDrawerItem(context, ref, Icons.campaign_rounded, "Announcements", 99, isSpecial: true, page: const AdminNotificationPage()),
                  const Divider(color: Color(0xFFEEEEEE)),
                ],
                _customDrawerItem(context, ref, Icons.shopping_cart_rounded, "My Cart", 1),
                _customDrawerItem(context, ref, Icons.contact_support_rounded, "Support", 2),
                _customDrawerItem(context, ref, Icons.person_outline, "My Profile", 4),
              ],
            ),
          ),
          ListTile(
            onTap: () async {
              await FirebaseAuth.instance.signOut();
              if (context.mounted) {
                Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (context) => const LoginScreen()), (route) => false);
              }
            },
            leading: const Icon(Icons.logout_rounded, color: Colors.redAccent),
            title: const Text("Logout", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
          const Gap(20),
        ],
      ),
    );
  }

  Widget _customDrawerItem(BuildContext context, WidgetRef ref, IconData icon, String title, int index, {bool isSpecial = false, Widget? page}) {
    final currentIndex = ref.watch(currentIndexProvider);
    final isSelected = !isSpecial && currentIndex == index;
    return ListTile(
      onTap: () {
        if (isSpecial && page != null) {
          Navigator.push(context, MaterialPageRoute(builder: (context) => page));
        } else {
          ref.read(currentIndexProvider.notifier).state = index;
          Navigator.pop(context);
        }
      },
      leading: Icon(icon, color: isSelected ? const Color(0xFF8E3B6D) : Colors.black87),
      title: Text(title, style: TextStyle(color: isSelected ? const Color(0xFF8E3B6D) : Colors.black, fontWeight: FontWeight.bold)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    );
  }

  Widget _buildAppBar(BuildContext context, WidgetRef ref, int cartCount, bool isAdmin) {
    return AppBar(
      backgroundColor: kSecondaryColor,
      title: const Text("ZENITH", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      iconTheme: const IconThemeData(color: Colors.white),
      actions: [
        if (!isAdmin) IconButton(
          icon: Badge(label: Text(cartCount.toString()), child: const Icon(Icons.shopping_cart_outlined)),
          onPressed: () => ref.read(currentIndexProvider.notifier).state = 1,
        ),
        const Gap(10),
      ],
    );
  }

  Widget _buildBottomNavBar(WidgetRef ref, int currentIndex) {
    return BottomNavigationBar(
      currentIndex: currentIndex,
      onTap: (index) => ref.read(currentIndexProvider.notifier).state = index,
      selectedItemColor: const Color(0xFF8E3B6D),
      unselectedItemColor: Colors.black,
      type: BottomNavigationBarType.fixed,
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.home_outlined), label: 'Home'),
        BottomNavigationBarItem(icon: Icon(Icons.shopping_cart_outlined), label: 'Cart'),
        BottomNavigationBarItem(icon: Icon(Icons.contact_support_outlined), label: 'Support'),
        BottomNavigationBarItem(icon: Icon(Icons.list_alt_rounded), label: 'Orders'),
        BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: 'Profile'),
      ],
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)));
  }
}

// Profile Page (Template)
class EcommerceProfile extends StatelessWidget {
  const EcommerceProfile({super.key});
  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: Text("Profile Page")));
  }
}