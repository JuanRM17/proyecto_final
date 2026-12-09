import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../payments/models/payment_receipt.dart';
import '../../payments/presentation/card_payment_form.dart';
import '../models/subscription_plan.dart';
import '../providers/subscription_provider.dart';

/// Pago de la suscripción a un plan.
class SubscriptionCheckoutScreen extends ConsumerStatefulWidget {
  const SubscriptionCheckoutScreen({
    super.key,
    required this.plan,
    required this.period,
  });

  final SubscriptionPlan plan;
  final BillingPeriod period;

  @override
  ConsumerState<SubscriptionCheckoutScreen> createState() =>
      _SubscriptionCheckoutScreenState();
}

class _SubscriptionCheckoutScreenState
    extends ConsumerState<SubscriptionCheckoutScreen> {
  final _cardKey = GlobalKey<CardPaymentFormState>();

  Future<void> _subscribe() async {
    if (!_cardKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final plan = widget.plan;
    final ok = await ref.read(subscriptionControllerProvider.notifier).subscribe(
          plan: plan,
          period: widget.period,
          charge: (amount) => _cardKey.currentState!.charge(
            amount: amount,
            description:
                'Suscripción ${plan.name} (${widget.period.label.toLowerCase()})',
          ),
        );
    if (!mounted) return;

    if (ok) {
      showAppSnack(context, '¡Bienvenido al plan ${plan.name}!');
      context.pop();
    } else {
      final error = ref.read(subscriptionControllerProvider).error;
      showAppSnack(
        context,
        error is PaymentException
            ? error.message
            : 'No se pudo activar la suscripción. Revisa tu conexión.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final plan = widget.plan;
    final period = widget.period;
    final price = plan.priceFor(period);
    final renewal = formatDateTime(period.renewalFrom(DateTime.now()))
        .split(' ')
        .first;
    final loading = ref.watch(subscriptionControllerProvider).isLoading;

    return Scaffold(
      appBar: AppBar(title: const Text('Suscripción')),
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(plan.icon, color: theme.colorScheme.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Plan ${plan.name} · ${period.label}',
                              style: theme.textTheme.titleLarge,
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Total hoy', style: theme.textTheme.titleMedium),
                          Text(formatMoney(price),
                              style: theme.textTheme.titleMedium),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Se renueva automáticamente el $renewal por '
                        '${formatMoney(price)}. Puedes cancelar cuando quieras '
                        'desde Perfil > Mi suscripción.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text('Datos de la tarjeta', style: theme.textTheme.titleLarge),
              const SizedBox(height: 12),
              CardPaymentForm(key: _cardKey, enabled: !loading),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: loading ? null : _subscribe,
                child: loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text('Suscribirme por ${formatMoney(price)}'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
