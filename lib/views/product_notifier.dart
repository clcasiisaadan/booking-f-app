import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sarifle/model/product_model.dart';

// 1. Notifier-ka maamulaya xogta alaabta isla markaana soo jiidanaya Real-time-ka
class ProductNotifier extends StateNotifier<List<ProductModel>> {
  ProductNotifier() : super([]) {
    _fetchProducts();
  }

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  void _fetchProducts() {
    // Isticmaalka snapshots() waxay hubineysaa in marka alaab la soo geliyo ama la beddelo si toos ah loo helo
    _firestore.collection('products').snapshots().listen((snapshot) {
      final List<ProductModel> loadedProducts = snapshot.docs.map((doc) {
        final data = doc.data();
        return ProductModel.fromMap(data, doc.id);
      }).toList();

      state = loadedProducts;
    }, onError: (error) {
      print("Error fetching products: $error");
    });
  }

  // Ku darista alaab cusub (Haddii Admin-ku isticmaalo)
  Future<void> addProduct(ProductModel product) async {
    try {
      await _firestore.collection('products').add(product.toMap());
    } catch (e) {
      print("Error adding product: $e");
    }
  }

  // Tirtiridda alaabta
  Future<void> deleteProduct(String productId) async {
    try {
      await _firestore.collection('products').doc(productId).delete();
    } catch (e) {
      print("Error deleting product: $e");
    }
  }
}

// 2. Provider-ka ay HomePage ka wacayso (ref.watch(productNotifierProvider))
final productNotifierProvider = StateNotifierProvider<ProductNotifier, List<ProductModel>>((ref) {
  return ProductNotifier();
});