import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:sarifle/model/product_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// 1. Samee Provider dhagaysta isbeddelka qofka (Auth State)
final authStateProvider = StreamProvider<User?>((ref) {
  return FirebaseAuth.instance.authStateChanges();
});

class ItemBagNotifier extends StateNotifier<List<ProductModel>> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String? userId;

  ItemBagNotifier(this.userId) : super([]) {
    _loadCartFromFirebase();
  }

  // ➕ Add new item / Kordhi QTY (Firebase)
  Future<void> addNewItemBag(ProductModel productModel) async {
    if (userId == null) return;

    final cartRef = _firestore.collection('carts').doc(userId).collection('items');
    final docRef = cartRef.doc(productModel.pid.toString());

    final doc = await docRef.get();

    if (doc.exists) {
      int currentQty = doc.data()?['qty'] ?? 0;
      await docRef.update({'qty': currentQty + productModel.qty});
    } else {
      await docRef.set(productModel.toJson());
    }
    
    await _loadCartFromFirebase();
  }

  // ➖ Remove item (Firebase)
  Future<void> removeItem(int pid) async {
    if (userId == null) return;

    await _firestore
        .collection('carts')
        .doc(userId)
        .collection('items')
        .doc(pid.toString())
        .delete();

    await _loadCartFromFirebase();
  }

  // ➕ Kordhinta QTY (Firebase logic)
  Future<void> incrementQty(int pid) async {
    if (userId == null) return;

    final docRef = _firestore.collection('carts').doc(userId).collection('items').doc(pid.toString());
    await docRef.update({'qty': FieldValue.increment(1)});
    
    await _loadCartFromFirebase();
  }

  // ➖ Dhimista QTY (Firebase logic)
  Future<void> decreaseQty(int pid) async {
    if (userId == null) return;

    final docRef = _firestore.collection('carts').doc(userId).collection('items').doc(pid.toString());
    final doc = await docRef.get();

    if (doc.exists && (doc.data()?['qty'] ?? 1) > 1) {
      await docRef.update({'qty': FieldValue.increment(-1)});
      await _loadCartFromFirebase();
    }
  }

  // =========================================================================
  // ✨ WIXII KA DHIMMANAA (UI WRAPPERS)
  // =========================================================================

  void increaseItemQty(int pid) {
    incrementQty(pid);
  }

  void decreaseItemQty(int pid) {
    decreaseQty(pid);
  }

  // 🗑️ Masax Cart-ka (Marka dalabka la gudbiyo)
  Future<void> clearCart() async {
    if (userId == null) return;
    
    final items = await _firestore.collection('carts').doc(userId).collection('items').get();
    
    WriteBatch batch = _firestore.batch();
    for (var doc in items.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
    
    state = [];
  }

  // 🔥 FIREBASE LOADING (USER-SPECIFIC)
  Future<void> _loadCartFromFirebase() async {
    if (userId == null) {
      state = [];
      return;
    }

    try {
      final snapshot = await _firestore
          .collection('carts')
          .doc(userId)
          .collection('items')
          .get();

      // Waxaan isticmaalnay fromMap si uu u waafaqsanaado qaabdhismeedka Model-kaaga
      state = snapshot.docs.map((doc) => ProductModel.fromMap(doc.data(), doc.id)).toList();
    } catch (e) {
      print("Error loading cart: $e");
    }
  }
}

// =========================================================================
// 🚀 PROVIDERS
// =========================================================================

final itemBagProvider = StateNotifierProvider<ItemBagNotifier, List<ProductModel>>((ref) {
  final authState = ref.watch(authStateProvider);
  final user = authState.value;

  return ItemBagNotifier(user?.uid);
});

final priceCalcProvider = Provider<double>((ref) {
  final itemBag = ref.watch(itemBagProvider);
  return itemBag.fold(0, (sum, item) => sum + (item.price * item.qty));
});