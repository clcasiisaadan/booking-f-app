import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sarifle/model/product_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ItemBagNotifier extends StateNotifier<List<ProductModel>> {
  // Marka hore liisku waa madhan yahay, kadibna wuxuu soo ridaa wixii kaydsan
  ItemBagNotifier() : super([]) {
    _loadCartFromStorage();
  }

  // 1. ➕ Add new item / Kordhi QTY
  void addNewItemBag(ProductModel productModel) {
    final isItemInBag = state.any((item) => item.pid == productModel.pid);

    if (isItemInBag) {
      // HADDII AY JIRTO: KORDHI QTY-GA
      state = [
        for (final item in state)
          if (item.pid == productModel.pid)
            item.copyWith(qty: item.qty + productModel.qty)
          else
            item,
      ];
    } else {
      // HADDII AYSAN JIRIN: Ku dar alaabta cusub
      state = [...state, productModel];
    }
    _saveCartToStorage(); // Kaydi markasta oo isbeddel dhaco
  }

  // ➖ Remove item
  void removeItem(int pid) {
    state = state.where((product) => product.pid != pid).toList();
    _saveCartToStorage();
  }

  // ➕ Kordhinta QTY ee gudaha Cart-ka
  void incrementQty(int pid) {
    state = [
      for (final product in state)
        if (product.pid == pid)
          product.copyWith(qty: product.qty + 1)
        else
          product,
    ];
    _saveCartToStorage();
  }

  // ➖ Dhimista QTY ee gudaha Cart-ka
  void decreaseQty(int pid) {
    state = [
      for (final product in state)
        if (product.pid == pid && product.qty > 1)
          product.copyWith(qty: product.qty - 1)
        else
          product,
    ];
    _saveCartToStorage();
  }

  // =========================================================================
  // 💾 KAYDINTA (LOCAL STORAGE)
  // =========================================================================

  Future<void> _saveCartToStorage() async {
    final prefs = await SharedPreferences.getInstance();
    final String encodedData = jsonEncode(state.map((item) => item.toJson()).toList());
    await prefs.setString('user_cart_data', encodedData);
  }

  Future<void> _loadCartFromStorage() async {
    final prefs = await SharedPreferences.getInstance();
    final String? cartString = prefs.getString('user_cart_data');
    if (cartString != null) {
      final List<dynamic> decodedData = jsonDecode(cartString);
      state = decodedData.map((item) => ProductModel.fromJson(item)).toList();
    }
  }
}

// =========================================================================
// 🚀 PROVIDERS
// =========================================================================

final itemBagProvider =
    StateNotifierProvider<ItemBagNotifier, List<ProductModel>>((ref) {
  return ItemBagNotifier();
});

// 💰 Qiimaha Guud (Xisaabinta Tooska ah)
final priceCalcProvider = Provider<double>((ref) {
  final itemBag = ref.watch(itemBagProvider);
  return itemBag.fold(0, (sum, item) => sum + (item.price * item.qty));
});