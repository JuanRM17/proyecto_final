import 'package:firebase_database/firebase_database.dart';

/// Guarda en `inventory/{uid}/{productId}/adjust` las unidades usadas
/// (negativas) o agregadas a mano (positivas). Lo comprado sale de los pedidos.
class InventoryRepository {
  InventoryRepository(this._db);

  final FirebaseDatabase _db;

  Stream<Map<String, int>> watchAdjustments(String uid) {
    return _db.ref('inventory/$uid').onValue.map((event) {
      final value = event.snapshot.value;
      if (value is! Map) return <String, int>{};

      final result = <String, int>{};
      value.forEach((key, data) {
        if (data is Map && data['adjust'] is num) {
          result[key.toString()] = (data['adjust'] as num).toInt();
        }
      });
      return result;
    });
  }

  Future<void> adjust({
    required String uid,
    required String productId,
    required int delta,
  }) {
    return _db.ref('inventory/$uid/$productId').update({
      'adjust': ServerValue.increment(delta),
      'updatedAt': ServerValue.timestamp,
    }).timeout(const Duration(seconds: 15));
  }
}
