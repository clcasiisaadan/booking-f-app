import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../model/product_model.dart';

// 1. PROVIDER-KA WEYN (Global Access)
final productNotifierProvider = StateNotifierProvider<ProductNotifier, List<ProductModel>>(
  (ref) => ProductNotifier(),
);

// 2. PRODUCT NOTIFIER - MAAREEYAHA XAALADDA
class ProductNotifier extends StateNotifier<List<ProductModel>> {
  
  ProductNotifier() : super([]) {
    _loadProductsFromStorage();
  }

  // 🚀 SHAQADA 1: KU DARISTA ALAABTA (Admin Post)
  Future<void> addProduct(ProductModel product) async {
    // Generates a new unique ID
    final newId = _nextId;
    final newProduct = product.copyWith(pid: newId);
    
    // Add to state (at the beginning of the list)
    state = [newProduct, ...state];
    await _saveProductsToStorage();
  }

  // 🔄 SHAQADA 2: WAX KA BEDDELKA ALAABTA
  Future<void> editProduct(ProductModel updatedProduct) async {
    state = [
      for (final product in state)
        if (product.pid == updatedProduct.pid) updatedProduct else product,
    ];
    await _saveProductsToStorage();
  }

  // 🗑️ SHAQADA 3: TIRITRIDDA ALAABTA
  Future<void> deleteProduct(int pid) async {
    state = state.where((p) => p.pid != pid).toList();
    await _saveProductsToStorage();
  }

  // ➕ SHAQADA 4: KORDHINTA QTY (User interaction)
  void incrementQty(int pid) {
    state = [
      for (final product in state)
        if (product.pid == pid)
          product.copyWith(qty: product.qty + 1)
        else
          product,
    ];
  }

  // ➖ SHAQADA 5: DHIMISTA QTY
  void decreaseQty(int pid) {
    state = [
      for (final product in state)
        if (product.pid == pid)
          product.copyWith(qty: product.qty > 1 ? product.qty - 1 : 1)
        else
          product,
    ];
  }

  // 🔄 SHAQADA 6: DIB U DAJISTA QTY
  void resetQty(int pid) {
    state = [
      for (final product in state)
        if (product.pid == pid) product.copyWith(qty: 1) else product,
    ];
  }

  // Helitaanka ID-ga xiga si toos ah
  int get _nextId => state.isNotEmpty
      ? state.map((p) => p.pid).reduce((a, b) => a > b ? a : b) + 1
      : 1;

  // =========================================================================
  // 💾 KAYDINTA IYO SOO RARISTA (LOCAL STORAGE)
  // =========================================================================

  Future<void> _saveProductsToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String encodedData = jsonEncode(state.map((p) => p.toJson()).toList());
      await prefs.setString('all_products_data', encodedData);
    } catch (e) {
      print("Error saving products: $e");
    }
  }

  Future<void> _loadProductsFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? productString = prefs.getString('all_products_data');

      if (productString != null && productString.isNotEmpty) {
        final List<dynamic> decodedData = jsonDecode(productString);
        state = decodedData.map((item) => ProductModel.fromJson(item)).toList();
      } else {
        // Haddii storage-ku maran yahay, soo rari Default Data
        state = _defaultProducts();
        await _saveProductsToStorage();
      }
    } catch (e) {
      print("Error loading products: $e");
      state = _defaultProducts();
    }
  }

  // Xogta bilowga ah (Mock Data)
  List<ProductModel> _defaultProducts() {
    return [
      ProductModel(
        pid: 1,
        title: 'MacBook Pro M3',
        price: 3415.00,
        costPrice: 2800.00, // <--- Waxaan ku daray xogtan
        shortDescription: 'Laptop-ka ugu awoodda badan.',
        longDescription: 'M3 Chip, 16GB RAM, 512GB SSD.',
        imgUrl: 'https://cdn-icons-png.flaticon.com/512/3233/3233800.png',
        category: 'Computers',
        rating: 4.8,
        review: 120,
      ),
      ProductModel(
        pid: 2,
        title: 'iPhone 16 Pro',
        price: 1099.00,
        costPrice: 850.00, // <--- Waxaan ku daray xogtan
        shortDescription: 'Cusbooneysiin hore.',
        longDescription: 'Kamarad sare iyo batari cimri dheer.',
        imgUrl: 'https://cdn-icons-png.flaticon.com/512/3233/3233777.png',
        category: 'Phones',
        rating: 4.7,
        review: 350,
      ),
    ];
  }
}