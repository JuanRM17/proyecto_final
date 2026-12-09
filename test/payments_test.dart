import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final/features/checkout/providers/checkout_provider.dart';
import 'package:proyecto_final/features/payments/data/payment_simulator.dart';
import 'package:proyecto_final/features/payments/models/card_data.dart';
import 'package:proyecto_final/features/payments/models/payment_receipt.dart';
import 'package:proyecto_final/features/subscriptions/models/subscription_plan.dart';
import 'package:proyecto_final/features/subscriptions/models/user_subscription.dart';

CardData _card(String number) =>
    CardData(holder: 'JUAN', number: number, expiry: '12/30', cvv: '123');

void main() {
  test('hay al menos tres planes, con descuento creciente', () {
    expect(subscriptionPlans.length, greaterThanOrEqualTo(3));
    final discounts = subscriptionPlans.map((p) => p.discountPercent).toList();
    expect(discounts, [5, 10, 15]);
    for (final p in subscriptionPlans) {
      expect(p.annualPrice, lessThan(p.monthlyPrice * 12));
    }
  });

  test('el descuento del plan se aplica al total del pedido', () {
    const totals = CheckoutTotals(subtotal: 1000, discountPercent: 10);
    expect(totals.discount, 100);
    expect(totals.total, 900);
    const none = CheckoutTotals(subtotal: 250.5, discountPercent: 0);
    expect(none.total, 250.5);
  });

  test('renovación mensual y anual', () {
    final start = DateTime(2026, 1, 31, 10);
    expect(BillingPeriod.annual.renewalFrom(start), DateTime(2027, 1, 31, 10));
    expect(BillingPeriod.monthly.renewalFrom(DateTime(2026, 5, 10)),
        DateTime(2026, 6, 10));
  });

  test('una suscripción cancelada conserva beneficios hasta el fin del periodo',
      () {
    UserSubscription sub(String status) => UserSubscription.fromMap({
          'planId': 'profesional',
          'period': 'mensual',
          'amount': 299,
          'status': status,
          'startedAt': DateTime(2026, 1, 1).millisecondsSinceEpoch,
          'renewsAt': DateTime(2026, 2, 1).millisecondsSinceEpoch,
        })!;

    expect(sub('activa').isActiveAt(DateTime(2026, 3, 1)), isTrue);
    expect(sub('cancelada').isActiveAt(DateTime(2026, 1, 20)), isTrue);
    expect(sub('cancelada').isActiveAt(DateTime(2026, 2, 2)), isFalse);
    expect(UserSubscription.fromMap({'planId': 'no-existe'})!
        .isActiveAt(DateTime(2026)), isFalse);
  });

  test('pasarela simulada aprueba y rechaza según la tarjeta de prueba',
      () async {
    const sim = PaymentSimulator();
    final ok = await sim.charge(card: _card('4242 4242 4242 4242'), amount: 10);
    expect(ok.provider, 'Simulado');
    expect(ok.brand, 'Visa');
    expect(ok.last4, '4242');
    expect(ok.toMap().containsKey('paymentMethodId'), isFalse);

    expect(
      () => sim.charge(card: _card('4000 0000 0000 0002'), amount: 10),
      throwsA(isA<PaymentException>()),
    );
  });
}
