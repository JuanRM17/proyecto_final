import 'subscription_plan.dart';

/// Suscripción del usuario guardada en `subscriptions/{uid}`.
class UserSubscription {
  const UserSubscription({
    required this.planId,
    required this.period,
    required this.amount,
    required this.status,
    required this.startedAt,
    required this.renewsAt,
    required this.brand,
    required this.last4,
    required this.provider,
  });

  static const statusActive = 'activa';
  static const statusCanceled = 'cancelada';

  final String planId;
  final BillingPeriod period;
  final double amount;
  final String status;
  final DateTime startedAt;

  /// Próximo cobro, o fin del acceso si está cancelada.
  final DateTime renewsAt;

  final String brand;
  final String last4;
  final String provider;

  SubscriptionPlan? get plan => planById(planId);

  bool get isCanceled => status == statusCanceled;

  /// Una suscripción cancelada conserva sus beneficios hasta el fin del
  /// periodo ya pagado.
  bool isActiveAt(DateTime now) =>
      plan != null &&
      (status == statusActive ||
          (status == statusCanceled && now.isBefore(renewsAt)));

  static UserSubscription? fromMap(Object? raw) {
    if (raw is! Map) return null;
    final map = Map<String, dynamic>.from(raw);
    final planId = map['planId'];
    if (planId is! String) return null;

    DateTime date(String key) =>
        DateTime.fromMillisecondsSinceEpoch((map[key] as num?)?.toInt() ?? 0);

    return UserSubscription(
      planId: planId,
      period: BillingPeriod.fromId(map['period'] as String?),
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      status: map['status'] as String? ?? statusActive,
      startedAt: date('startedAt'),
      renewsAt: date('renewsAt'),
      brand: map['paymentBrand'] as String? ?? '',
      last4: map['paymentLast4'] as String? ?? '',
      provider: map['paymentProvider'] as String? ?? '',
    );
  }
}
