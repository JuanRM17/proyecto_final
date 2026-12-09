import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_stripe/flutter_stripe.dart' hide CardData;

import '../../../core/utils/input_formatters.dart';
import '../../../core/utils/validators.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/payment_simulator.dart';
import '../data/stripe_gateway.dart';
import '../models/card_data.dart';
import '../models/payment_receipt.dart';

/// Captura de tarjeta reutilizable (pedidos y suscripciones).
///
/// - Android/iOS con clave de prueba: formulario nativo de Stripe
///   ([CardFormField]); los datos de la tarjeta no pasan por la app.
/// - Otras plataformas: campos propios validados y [PaymentSimulator].
///
/// Uso: `GlobalKey<CardPaymentFormState>()`, luego `validate()` y
/// `charge(...)`.
class CardPaymentForm extends ConsumerStatefulWidget {
  const CardPaymentForm({super.key, this.enabled = true});

  final bool enabled;

  @override
  ConsumerState<CardPaymentForm> createState() => CardPaymentFormState();
}

class CardPaymentFormState extends ConsumerState<CardPaymentForm> {
  final _formKey = GlobalKey<FormState>();
  final _holder = TextEditingController();
  final _number = TextEditingController();
  final _expiry = TextEditingController();
  final _cvv = TextEditingController();
  final _stripeController = CardFormEditController();

  bool _stripeComplete = false;
  bool _showStripeError = false;

  @override
  void dispose() {
    _holder.dispose();
    _number.dispose();
    _expiry.dispose();
    _cvv.dispose();
    _stripeController.dispose();
    super.dispose();
  }

  /// Valida los campos; muestra los errores en pantalla.
  bool validate() {
    final fieldsOk = _formKey.currentState?.validate() ?? false;
    if (!supportsStripe) return fieldsOk;

    setState(() => _showStripeError = !_stripeComplete);
    return fieldsOk && _stripeComplete;
  }

  /// Cobra [amount]. Lanza [PaymentException] si se rechaza.
  Future<PaymentReceipt> charge({
    required double amount,
    required String description,
  }) {
    final holder = _holder.text.trim();
    if (supportsStripe) {
      return const StripeGateway().charge(
        amount: amount,
        cardholderName: holder,
        email: ref.read(sessionProvider)?.email,
        description: description,
      );
    }
    return const PaymentSimulator().charge(
      amount: amount,
      card: CardData(
        holder: holder,
        number: _number.text,
        expiry: _expiry.text,
        cvv: _cvv.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _holder,
            enabled: widget.enabled,
            textCapitalization: TextCapitalization.characters,
            validator: Validators.cardHolder,
            decoration: const InputDecoration(
              labelText: 'Nombre del titular',
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
          const SizedBox(height: 16),
          if (supportsStripe) _stripeForm(theme) else _manualFields(),
          const SizedBox(height: 12),
          _SecureNotice(stripe: supportsStripe),
        ],
      ),
    );
  }

  Widget _stripeForm(ThemeData theme) {
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // flutter_stripe solo aplica `disabled` al crear la vista nativa y
        // nunca la vuelve a habilitar; por eso los toques se bloquean desde
        // Flutter mientras se procesa un pago.
        AbsorbPointer(
          absorbing: !widget.enabled,
          child: CardFormField(
            controller: _stripeController,
            enablePostalCode: false,
            countryCode: 'MX',
            style: CardFormStyle(
              backgroundColor: isDark
                  ? scheme.surfaceContainerHigh
                  : const Color(0xFFFBF7EE),
              textColor: scheme.onSurface,
              placeholderColor: scheme.onSurfaceVariant,
              textErrorColor: scheme.error,
              cursorColor: scheme.primary,
              borderColor: const Color(0xFFB8913B),
              borderWidth: 1,
              borderRadius: 12,
              fontSize: 16,
            ),
            onCardChanged: (details) => setState(() {
              _stripeComplete = details?.complete ?? false;
              if (_stripeComplete) _showStripeError = false;
            }),
          ),
        ),
        if (_showStripeError)
          Padding(
            padding: const EdgeInsets.only(left: 12, top: 4),
            child: Text(
              'Completa los datos de la tarjeta.',
              style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
            ),
          ),
      ],
    );
  }

  Widget _manualFields() {
    return Column(
      children: [
        TextFormField(
          controller: _number,
          enabled: widget.enabled,
          keyboardType: TextInputType.number,
          inputFormatters: [CardNumberFormatter()],
          validator: Validators.cardNumber,
          decoration: const InputDecoration(
            labelText: 'Número de tarjeta',
            prefixIcon: Icon(Icons.credit_card),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextFormField(
                controller: _expiry,
                enabled: widget.enabled,
                keyboardType: TextInputType.number,
                inputFormatters: [ExpiryFormatter()],
                validator: Validators.expiry,
                decoration: const InputDecoration(labelText: 'Vence (MM/AA)'),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: TextFormField(
                controller: _cvv,
                enabled: widget.enabled,
                keyboardType: TextInputType.number,
                obscureText: true,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                validator: Validators.cvv,
                decoration: const InputDecoration(labelText: 'CVV'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SecureNotice extends StatelessWidget {
  const _SecureNotice({required this.stripe});

  final bool stripe;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.lock_outline,
            size: 20,
            color: theme.colorScheme.secondary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              stripe
                  ? 'Pago seguro con Stripe (modo de prueba). Los datos de tu '
                        'tarjeta se envían cifrados a Stripe; GanaderiApp no los '
                        'guarda.\n'
                        'Prueba: 4242 4242 4242 4242 (aprobada), '
                        '4000 0000 0000 0002 (rechazada), '
                        '4000 0000 0000 9995 (fondos insuficientes); '
                        'cualquier fecha futura y CVC.'
                  : 'Pago simulado: no se realiza ningún cargo real. '
                        'Prueba con 4242 4242 4242 4242 (aprobada) o '
                        '4000 0000 0000 0002 (rechazada).',
              style: small,
            ),
          ),
        ],
      ),
    );
  }
}
