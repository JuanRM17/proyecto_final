import '../../checkout/models/purchase_order.dart';
import '../../products/models/product.dart';

/// Unidades a partir de las cuales un insumo se marca como "por agotarse".
const kLowStockThreshold = 2;

/// Un insumo veterinario que el usuario tiene (o tuvo) en su inventario.
class InventoryItem {
  const InventoryItem({
    required this.productId,
    required this.name,
    required this.category,
    required this.imageUrl,
    required this.purchased,
    required this.adjustment,
    required this.lastPurchase,
  });

  final String productId;
  final String name;
  final String category;
  final String imageUrl;

  /// Unidades compradas en todos los pedidos.
  final int purchased;

  /// Unidades usadas (cero o negativo). Solo los pedidos suman existencias.
  final int adjustment;

  final DateTime lastPurchase;

  int get stock {
    final s = purchased + adjustment;
    return s < 0 ? 0 : s;
  }

  bool get isOut => stock == 0;
  bool get isLow => !isOut && stock <= kLowStockThreshold;
}

/// Arma el inventario sumando las compras de cada pedido y aplicando los
/// ajustes del usuario. Los agotados van al final.
List<InventoryItem> buildInventory({
  required List<PurchaseOrder> orders,
  required Map<String, int> adjustments,
  required List<Product> products,
}) {
  final catalog = {for (final p in products) p.id: p};
  final purchased = <String, int>{};
  final names = <String, String>{};
  final lastPurchase = <String, DateTime>{};

  for (final order in orders) {
    for (final item in order.items) {
      if (item.productId.isEmpty) continue;
      purchased[item.productId] =
          (purchased[item.productId] ?? 0) + item.quantity;
      names.putIfAbsent(item.productId, () => item.name);
      final last = lastPurchase[item.productId];
      if (last == null || order.createdAt.isAfter(last)) {
        lastPurchase[item.productId] = order.createdAt;
      }
    }
  }

  final items = purchased.entries.map((e) {
    final product = catalog[e.key];
    return InventoryItem(
      productId: e.key,
      name: product?.name ?? names[e.key] ?? e.key,
      category: product?.category ?? 'Sin categoría',
      imageUrl: product?.imageUrl ?? '',
      purchased: e.value,
      adjustment: adjustments[e.key] ?? 0,
      lastPurchase: lastPurchase[e.key]!,
    );
  }).toList()
    ..sort((a, b) {
      if (a.isOut != b.isOut) return a.isOut ? 1 : -1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

  return items;
}
