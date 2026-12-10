import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../model/product_model.dart';

// 1. PROVIDER-KA WEYN
final productNotifierProvider = StateNotifierProvider<ProductNotifier, List<ProductModel>>(
  (ref) => ProductNotifier(),
);

class ProductNotifier extends StateNotifier<List<ProductModel>> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  ProductNotifier() : super([]) {
    _listenToProductsFromFirebase();
  }

  // 🚀 SHAQADA 1: KU DARISTA ALAABTA (Admin Post)
  Future<void> addProduct(ProductModel product) async {
    try {
      final String uniqueId = product.id.isNotEmpty && product.id != '1' && product.id != '2' 
          ? product.id 
          : DateTime.now().millisecondsSinceEpoch.toString();
          
      final newProduct = product.copyWith(
        pid: uniqueId,
        id: uniqueId,
      );
      
      // Ku dar Firebase adoo isticmaalaya uniqueId
      await _db.collection('products').doc(uniqueId).set(newProduct.toJson());
    } catch (e) {
      print("Error adding product: $e");
    }
  }

  // 🔄 SHAQADA 2: WAX KA BEDDELKA ALAABTA
  Future<void> editProduct(ProductModel updatedProduct) async {
    try {
      await _db.collection('products').doc(updatedProduct.pid.toString()).update(updatedProduct.toJson());
    } catch (e) {
      print("Error editing product: $e");
    }
  }

  // 🗑️ SHAQADA 3: TIRITRIDDA ALAABTA (Badelay int unaqday dynamic si uusan ugu dhicin type error)
  Future<void> deleteProduct(dynamic pid) async {
    try {
      await _db.collection('products').doc(pid.toString()).delete();
    } catch (e) {
      print("Error deleting product: $e");
    }
  }

  // ➕ SHAQADA 4: KORDHINTA QTY (User interaction)
  void incrementQty(dynamic pid) {
    state = [
      for (final product in state)
        if (product.pid == pid)
          product.copyWith(qty: product.qty + 1)
        else
          product,
    ];
    final updatedProduct = state.firstWhere((p) => p.pid == pid, orElse: () => state.first);
    _updateFirebaseQty(pid, updatedProduct.qty);
  }

  // ➖ SHAQADA 5: DHIMISTA QTY
  void decreaseQty(dynamic pid) {
    state = [
      for (final product in state)
        if (product.pid == pid)
          product.copyWith(qty: product.qty > 1 ? product.qty - 1 : 1)
        else
          product,
    ];
    final updatedProduct = state.firstWhere((p) => p.pid == pid, orElse: () => state.first);
    _updateFirebaseQty(pid, updatedProduct.qty);
  }

  // 🔄 SHAQADA 6: DIB U DAJISTA QTY
  void resetQty(dynamic pid) {
    state = [
      for (final product in state)
        if (product.pid == pid) product.copyWith(qty: 1) else product,
    ];
    _updateFirebaseQty(pid, 1);
  }

  Future<void> _updateFirebaseQty(dynamic pid, int newQty) async {
    try {
      await _db.collection('products').doc(pid.toString()).update({'qty': newQty});
    } catch (e) {
      print("Error updating qty: $e");
    }
  }

  // =========================================================================
  // 🔥 FIREBASE REAL-TIME LISTENER (SNAPSHOTS)
  // =========================================================================

  void _listenToProductsFromFirebase() {
    try {
      _db.collection('products').snapshots().listen((snapshot) async {
        if (snapshot.docs.isNotEmpty) {
          state = snapshot.docs.map((doc) {
            final data = doc.data();
            return ProductModel.fromMap(data, doc.id);
          }).toList();
        } else {
          // Haddii Firebase uu madhan yahay, geli xogta Default-ka ah hal mar
          final defaults = _defaultProducts();
          for (var product in defaults) {
            await _db.collection('products').doc(product.pid.toString()).set(product.toJson());
          }
          state = defaults;
        }
      }, onError: (e) {
        print("Error listening to Firebase: $e");
        state = _defaultProducts();
      });
    } catch (e) {
      print("Error setting up snapshot listener: $e");
      state = _defaultProducts();
    }
  }

  List<ProductModel> _defaultProducts() {
    return [
      ProductModel(
        pid: '1',
        id: '1',
        title: 'MacBook Pro M3',
        price: 3415.00,
        costPrice: 2800.00,
        shortDescription: 'Laptop-ka ugu awoodda badan.',
        longDescription: 'M3 Chip, 16GB RAM, 512GB SSD.',
        imageUrl: 'https://cdn-icons-png.flaticon.com/512/3233/3233777.png',
        category: 'Computers',
        city: 'Muqdisho',
        neighborhood: 'Hodan',
        rating: 4.8,
        review: 120,
      ),
      ProductModel(
        pid: '2',
        id: '2',
        title: 'iPhone 16 Pro',
        price: 1099.00,
        costPrice: 850.00,
        shortDescription: 'Cusbooneysiin hore.',
        longDescription: 'Kamarad sare iyo batari cimri dheer.',
        imageUrl: 'https://cdn-icons-png.flaticon.com/512/3233/3233777.png',
        category: 'Electronics',
        city: 'Muqdisho',
        neighborhood: 'Karan',
        rating: 4.7,
        review: 350,
      ),
    ];
  }
}