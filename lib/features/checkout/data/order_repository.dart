import 'package:firebase_database/firebase_database.dart';

import '../../payments/models/payment_receipt.dart';
import '../models/purchase_order.dart';

class OrderRepository {
  OrderRepository(this._db);

  final FirebaseDatabase _db;

  Future<String> placeOrder({
    required String uid,
    required List<OrderItem> items,
    required double subtotal,
    required int discountPercent,
    required double total,
    required String address,
    required PaymentReceipt receipt,
  }) async {
    final ref = _db.ref('orders/$uid').push();
    await ref.set({
      'items': items.map((e) => e.toMap()).toList(),
      'subtotal': subtotal,
      'discountPercent': discountPercent,
      'total': total,
      'address': address,
      'status': 'Pagado',
      ...receipt.toMap(),
      'createdAt': ServerValue.timestamp,
    }).timeout(const Duration(seconds: 15));
    return ref.key!;
  }

  Stream<List<PurchaseOrder>> watchOrders(String uid) {
    return _db.ref('orders/$uid').onValue.map((event) {
      final value = event.snapshot.value;
      if (value is! Map) return <PurchaseOrder>[];

      return value.entries
          .where((e) => e.value is Map)
          .map((e) => PurchaseOrder.fromMap(
                e.key.toString(),
                Map<String, dynamic>.from(e.value as Map),
              ))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    });
  }
}