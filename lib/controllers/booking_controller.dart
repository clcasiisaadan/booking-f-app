import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class BookedSlotsNotifier extends StateNotifier<AsyncValue<Set<String>>> {
  BookedSlotsNotifier(this._ref, this._productId) : super(const AsyncValue.loading()) {
    fetchBookedSlots();
  }

  final Ref _ref;
  final String _productId;

  // Ka soo akhriso Firestore wakhtiyada la qabsaday ee garoonkan[cite: 3]
  Future<void> fetchBookedSlots() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('bookings')
          .where('productId', isEqualTo: _productId)
          .get();

      Set<String> slots = {};
      for (var doc in snapshot.docs) {
        final data = doc.data();
        String date = data['date'] ?? '';
        String timeSlot = data['timeSlot'] ?? '';
        if (date.isNotEmpty && timeSlot.isNotEmpty) {
          slots.add("$date-$timeSlot");
        }
      }
      state = AsyncValue.data(slots);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  // Ku keydi ballanta cusub Firestore[cite: 3]
  Future<bool> bookSlot({
    required String date,
    required String slot,
    required String productName,
    required String productId,
    required String userName,
    required String phone,
    required double price,
    required String currency,
  }) async {
    try {
      // 1. Ku dar Firestore collection-ka 'bookings'[cite: 3]
      await FirebaseFirestore.instance.collection('bookings').add({
        'productId': productId,
        'productName': productName,
        'date': date,
        'timeSlot': slot,
        'userName': userName,
        'phone': phone,
        'price': price,
        'currency': currency,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // 2. Cusbooneysii state-ka maxalliga ah[cite: 3]
      state.whenData((currentSlots) {
        state = AsyncValue.data({...currentSlots, "$date-$slot"});
      });

      return true;
    } catch (e) {
      return false;
    }
  }
}

// Waxaan isticmaaleynaa Family si aan ugu gudbinno productId-ga garoonka[cite: 3]
final bookedSlotsProvider = StateNotifierProvider.family<BookedSlotsNotifier, AsyncValue<Set<String>>, String>((ref, productId) {
  return BookedSlotsNotifier(ref, productId);
});