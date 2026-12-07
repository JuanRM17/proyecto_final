import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../auth/providers/auth_provider.dart';
import '../../orders/providers/orders_provider.dart';
import '../../products/providers/products_provider.dart';
import '../data/inventory_repository.dart';
import '../models/inventory_item.dart';

final inventoryRepositoryProvider = Provider<InventoryRepository>(
  (ref) => InventoryRepository(ref.watch(firebaseDatabaseProvider)),
);

final inventoryAdjustmentsProvider =
    StreamProvider.autoDispose<Map<String, int>>((ref) {
  final uid = ref.watch(sessionProvider.select((u) => u?.uid));
  if (uid == null) return Stream.value(const <String, int>{});
  return ref.watch(inventoryRepositoryProvider).watchAdjustments(uid);
});

/// Inventario del usuario: compras de sus pedidos más sus ajustes.
final inventoryProvider =
    Provider.autoDispose<AsyncValue<List<InventoryItem>>>((ref) {
  final orders = ref.watch(ordersProvider);
  final adjustments = ref.watch(inventoryAdjustmentsProvider);
  final products = ref.watch(productsProvider);

  return orders.whenData(
    (list) => buildInventory(
      orders: list,
      // Si los ajustes o el catálogo fallan, el inventario se muestra igual
      // con lo comprado.
      adjustments: adjustments.value ?? const {},
      products: products.value ?? const [],
    ),
  );
});

/// Filtro por categoría (null = todas).
class InventoryCategoryNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? category) => state = category;
}

final inventoryCategoryProvider =
    NotifierProvider<InventoryCategoryNotifier, String?>(
  InventoryCategoryNotifier.new,
);

/// Registra uso (delta negativo) o entrada manual (delta positivo).
Future<void> adjustInventory(WidgetRef ref, String productId, int delta) async {
  final uid = ref.read(sessionProvider)?.uid;
  if (uid == null) return;
  await ref
      .read(inventoryRepositoryProvider)
      .adjust(uid: uid, productId: productId, delta: delta);
}
