import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../auth/providers/auth_provider.dart';
import '../../cart/providers/cart_provider.dart';
import '../../payments/models/payment_receipt.dart';
import '../../subscriptions/providers/subscription_provider.dart';
import '../data/order_repository.dart';
import '../models/purchase_order.dart';

final orderRepositoryProvider = Provider<OrderRepository>(
  (ref) => OrderRepository(ref.watch(firebaseDatabaseProvider)),
);

/// Importes del pedido con el descuento de la suscripción vigente.
class CheckoutTotals {
  const CheckoutTotals({required this.subtotal, required this.discountPercent});

  final double subtotal;
  final int discountPercent;

  double get discount =>
      (subtotal * discountPercent / 100 * 100).roundToDouble() / 100;
  double get total => subtotal - discount;
}

final checkoutTotalsProvider = Provider.autoDispose<CheckoutTotals>(
  (ref) => CheckoutTotals(
    subtotal: ref.watch(cartTotalProvider),
    discountPercent: ref.watch(subscriptionDiscountProvider),
  ),
);

class CheckoutController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  /// Cobra el total con [charge], guarda el pedido y vacía el carrito.
  /// Devuelve el id del pedido, o null si algo falló.
  Future<String?> pay({
    required String address,
    required Future<PaymentReceipt> Function(double amount) charge,
  }) async {
    final user = ref.read(sessionProvider);
    final cartItems = ref.read(cartProvider).values.toList();
    final totals = ref.read(checkoutTotalsProvider);
    if (user == null || cartItems.isEmpty) return null;

    state = const AsyncLoading();
    String? orderId;

    state = await AsyncValue.guard(() async {
      final receipt = await charge(totals.total);
      orderId = await ref.read(orderRepositoryProvider).placeOrder(
            uid: user.uid,
            items: cartItems
                .map((i) => OrderItem(
                      productId: i.productId,
                      name: i.name,
                      price: i.price,
                      quantity: i.quantity,
                    ))
                .toList(),
            subtotal: totals.subtotal,
            discountPercent: totals.discountPercent,
            total: totals.total,
            address: address,
            receipt: receipt,
          );
      ref.read(cartProvider.notifier).clear();
    });

    if (state.hasError || orderId == null) return null;
    return orderId;
  }
}

final checkoutControllerProvider =
    AsyncNotifierProvider<CheckoutController, void>(CheckoutController.new);
