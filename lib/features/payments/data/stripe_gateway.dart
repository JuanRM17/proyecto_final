import 'package:flutter/foundation.dart';
import 'package:flutter_stripe/flutter_stripe.dart';

import '../../../core/config/stripe_config.dart';
import '../models/payment_receipt.dart';

/// Stripe (SDK nativo) solo en Android e iOS y con una clave de prueba.
bool get supportsStripe =>
    isStripeKeyConfigured &&
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

/// Se llama una vez al arrancar la app.
Future<void> initStripe() async {
  if (!supportsStripe) return;
  try {
    Stripe.publishableKey = kStripePublishableKey;
    await Stripe.instance.applySettings();
  } catch (e) {
    debugPrint('Stripe init error: $e');
  }
}

/// Integración con Stripe sin servidor propio:
///
/// 1. El formulario nativo de Stripe captura la tarjeta (los datos nunca
///    pasan por el código de la app).
/// 2. [charge] crea un PaymentMethod real en tu cuenta de Stripe de prueba:
///    Stripe valida la tarjeta y la tokeniza (`pm_...`).
/// 3. El cobro se simula aquí, porque crear un PaymentIntent exige la clave
///    secreta, que solo puede vivir en un servidor. El resultado depende de
///    la tarjeta de prueba de Stripe usada (ver [_declines]).
class StripeGateway {
  const StripeGateway();

  /// Tarjetas de prueba de Stripe que simulan un rechazo (por sus últimos
  /// 4 dígitos): https://docs.stripe.com/testing#declined-payments
  static const _declines = {
    '0002': 'Tarjeta rechazada por el banco.',
    '9995': 'Fondos insuficientes.',
    '9987': 'La tarjeta fue reportada como extraviada.',
    '9979': 'La tarjeta fue reportada como robada.',
    '0069': 'La tarjeta está vencida.',
    '0127': 'El código de seguridad (CVC) es incorrecto.',
    '0119': 'Error al procesar el pago. Intenta de nuevo.',
  };

  Future<PaymentReceipt> charge({
    required double amount,
    required String cardholderName,
    String? email,
    required String description,
  }) async {
    final PaymentMethod method;
    try {
      method = await Stripe.instance.createPaymentMethod(
        params: PaymentMethodParams.card(
          paymentMethodData: PaymentMethodData(
            billingDetails: BillingDetails(name: cardholderName, email: email),
            metadata: {
              'app': 'GanaderiApp',
              'concepto': description,
              'monto_mxn': amount.toStringAsFixed(2),
            },
          ),
        ),
      );
    } on StripeException catch (e) {
      throw PaymentException(
        e.error.localizedMessage ?? 'Stripe no pudo validar la tarjeta.',
      );
    } on StripeError catch (e) {
      throw PaymentException(e.message);
    }

    // Cobro simulado (aquí iría la confirmación del PaymentIntent).
    await Future<void>.delayed(const Duration(milliseconds: 1200));

    final last4 = method.card.last4 ?? '';
    final decline = _declines[last4];
    if (decline != null) throw PaymentException(decline);

    return PaymentReceipt(
      reference: 'pi_sim_${DateTime.now().millisecondsSinceEpoch}',
      provider: 'Stripe',
      brand: _brandName(method.card.brand),
      last4: last4,
      paymentMethodId: method.id,
    );
  }

  static String _brandName(String? brand) => switch (brand?.toLowerCase()) {
        'visa' => 'Visa',
        'mastercard' => 'Mastercard',
        'amex' || 'americanexpress' => 'Amex',
        'discover' => 'Discover',
        null || '' => 'Tarjeta',
        final other => other[0].toUpperCase() + other.substring(1),
      };
}
