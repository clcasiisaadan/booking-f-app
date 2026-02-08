import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../model/product_model.dart';

class ProductNotifier extends StateNotifier<List<ProductModel>> {
  ProductNotifier() : super([]);

  int _nextPid() => state.isEmpty
      ? 1
      : state.map((e) => e.pid).reduce((a, b) => a > b ? a : b) + 1;

  void addProduct(ProductModel product) {
    state = [...state, product.copyWith(pid: _nextPid())];
  }

  void updateProduct(ProductModel updated) {
    state = [
      for (final p in state)
        if (p.pid == updated.pid) updated else p
    ];
  }

  void deleteProduct(int pid) {
    state = state.where((p) => p.pid != pid).toList();
  }

  List<ProductModel> byCategory(String category) {
    return state.where((p) => p.category == category).toList();
  }
}

final productNotifierProvider =
    StateNotifierProvider<ProductNotifier, List<ProductModel>>(
        (ref) => ProductNotifier());
