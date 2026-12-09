import '../models/card_data.dart';
import '../models/payment_receipt.dart';

/// Pasarela simulada para cuando Stripe no está disponible (web, escritorio
/// o sin clave de prueba configurada).
/// - Cualquier tarjeta válida (Luhn) se aprueba.
/// - Las que terminan en 0002 se rechazan, para probar el flujo de error.
class PaymentSimulator {
  const PaymentSimulator();

  Future<PaymentReceipt> charge({
    required CardData card,
    required double amount,
  }) async {
    await Future<void>.delayed(const Duration(seconds: 2));

    if (card.digits.endsWith('0002')) {
      throw const PaymentException('Tarjeta rechazada. Intenta con otra.');
    }
    return PaymentReceipt(
      reference: 'SIM-${DateTime.now().millisecondsSinceEpoch}',
      provider: 'Simulado',
      brand: card.brand,
      last4: card.last4,
    );
  }
}
