import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final/features/checkout/models/purchase_order.dart';
import 'package:proyecto_final/features/inventory/models/inventory_item.dart';
import 'package:proyecto_final/features/products/models/product.dart';

PurchaseOrder _order(String id, int day, List<OrderItem> items) =>
    PurchaseOrder(
      id: id,
      items: items,
      total: 0,
      address: '',
      status: 'Pagado',
      paymentBrand: '',
      paymentLast4: '',
      createdAt: DateTime(2026, 1, day),
    );

OrderItem _item(String id, int qty) =>
    OrderItem(productId: id, name: 'Nombre $id', price: 10, quantity: qty);

const _vacuna = Product(
  id: 'vac',
  name: 'Vacuna',
  category: 'Vacunas',
  description: '',
  price: 10,
  imageUrl: 'https://x/vac.png',
);

void main() {
  test('suma compras de varios pedidos y aplica ajustes', () {
    final inv = buildInventory(
      orders: [
        _order('a', 1, [_item('vac', 3), _item('des', 1)]),
        _order('b', 5, [_item('vac', 2)]),
      ],
      adjustments: {'vac': -1},
      products: [_vacuna],
    );

    final vac = inv.firstWhere((i) => i.productId == 'vac');
    expect(vac.purchased, 5);
    expect(vac.stock, 4);
    expect(vac.name, 'Vacuna');
    expect(vac.category, 'Vacunas');
    expect(vac.lastPurchase, DateTime(2026, 1, 5));

    final des = inv.firstWhere((i) => i.productId == 'des');
    expect(des.name, 'Nombre des'); // ya no está en el catálogo
    expect(des.isLow, isTrue);
  });

  test('el stock nunca es negativo y los agotados van al final', () {
    final inv = buildInventory(
      orders: [_order('a', 1, [_item('a1', 1), _item('z9', 4)])],
      adjustments: {'a1': -3},
      products: const [],
    );
    expect(inv.map((i) => i.productId), ['z9', 'a1']);
    expect(inv.last.stock, 0);
    expect(inv.last.isOut, isTrue);
  });
}
