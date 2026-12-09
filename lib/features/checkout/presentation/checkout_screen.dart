import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/services/biometric_service.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../cart/providers/cart_provider.dart';
import '../../payments/models/payment_receipt.dart';
import '../../payments/presentation/card_payment_form.dart';
import '../../subscriptions/providers/subscription_provider.dart';
import '../providers/checkout_provider.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _cardKey = GlobalKey<CardPaymentFormState>();
  final _address = TextEditingController();

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _pay() async {
    final addressOk = _formKey.currentState!.validate();
    final cardOk = _cardKey.currentState!.validate();
    if (!addressOk || !cardOk) return;
    FocusScope.of(context).unfocus();

    final total = ref.read(checkoutTotalsProvider).total;
    final biometric = ref.read(biometricServiceProvider);
    if (await biometric.isAvailable()) {
      final confirmed = await biometric.authenticate(
        'Confirma tu pedido de ${formatMoney(total)}',
      );
      if (!mounted) return;
      if (!confirmed) {
        showAppSnack(context, 'Pedido no confirmado.');
        return;
      }
    }

    final orderId = await ref.read(checkoutControllerProvider.notifier).pay(
          address: _address.text.trim(),
          charge: (amount) => _cardKey.currentState!.charge(
            amount: amount,
            description: 'Pedido de insumos',
          ),
        );
    if (!mounted) return;

    if (orderId != null) {
      context.go('/order-success/$orderId');
    } else {
      final error = ref.read(checkoutControllerProvider).error;
      showAppSnack(
        context,
        error is PaymentException
            ? error.message
            : 'No se pudo completar el pedido. Revisa tu conexión e intenta de nuevo.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(cartProvider).values.toList();
    final totals = ref.watch(checkoutTotalsProvider);
    final plan = ref.watch(activePlanProvider);
    final loading = ref.watch(checkoutControllerProvider).isLoading;
    final theme = Theme.of(context);

    if (items.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Pago')),
        body: const Center(child: Text('Tu carrito está vacío')),
      );
    }

    Widget amountRow(String label, String value, {TextStyle? style}) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [Text(label, style: style), Text(value, style: style)],
          ),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Pago')),
      body: ResponsiveCenter(
        maxWidth: 560,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      for (final i in items)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text('${i.quantity} × ${i.name}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis),
                              ),
                              Text(formatMoney(i.price * i.quantity)),
                            ],
                          ),
                        ),
                      const Divider(),
                      if (totals.discountPercent > 0) ...[
                        amountRow('Subtotal', formatMoney(totals.subtotal)),
                        amountRow(
                          'Descuento plan ${plan?.name ?? ''} '
                              '(${totals.discountPercent}%)',
                          '-${formatMoney(totals.discount)}',
                          style: TextStyle(
                            color: theme.colorScheme.secondary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                      amountRow('Total', formatMoney(totals.total),
                          style: theme.textTheme.titleMedium),
                    ],
                  ),
                ),
              ),
              if (plan == null) ...[
                const SizedBox(height: 12),
                Card(
                  margin: EdgeInsets.zero,
                  child: ListTile(
                    leading: const Icon(Icons.workspace_premium_outlined),
                    title: const Text('Ahorra hasta 15% en insumos'),
                    subtitle: const Text('Con un plan de asesoría veterinaria'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: loading ? null : () => context.push('/subscriptions'),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              Text('Entrega', style: theme.textTheme.titleLarge),
              const SizedBox(height: 12),
              Form(
                key: _formKey,
                child: TextFormField(
                  controller: _address,
                  enabled: !loading,
                  minLines: 2,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  validator: (v) =>
                      Validators.required(v, 'La dirección de entrega'),
                  decoration: const InputDecoration(
                    labelText: 'Dirección de entrega',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text('Datos de la tarjeta', style: theme.textTheme.titleLarge),
              const SizedBox(height: 12),
              CardPaymentForm(key: _cardKey, enabled: !loading),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: loading ? null : _pay,
                child: loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text('Pagar ${formatMoney(totals.total)}'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
