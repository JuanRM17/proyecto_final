/// Comprobante de un cobro aprobado (pedido o suscripción).
class PaymentReceipt {
  const PaymentReceipt({
    required this.reference,
    required this.provider,
    required this.brand,
    required this.last4,
    this.paymentMethodId,
  });

  /// Referencia de la operación (p. ej. `pi_sim_...`).
  final String reference;

  /// "Stripe" o "Simulado".
  final String provider;

  final String brand;
  final String last4;

  /// Id del PaymentMethod creado en Stripe (`pm_...`), si se usó Stripe.
  final String? paymentMethodId;

  Map<String, Object> toMap() => {
        'paymentRef': reference,
        'paymentProvider': provider,
        'paymentBrand': brand,
        'paymentLast4': last4,
        'paymentMethodId': ?paymentMethodId,
      };
}

/// El cobro fue rechazado o no se pudo procesar.
class PaymentException implements Exception {
  const PaymentException(this.message);
  final String message;

  @override
  String toString() => message;
}
