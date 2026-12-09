import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../models/subscription_plan.dart';
import '../models/user_subscription.dart';
import '../providers/subscription_provider.dart';

String _date(DateTime d) => formatDateTime(d).split(' ').first;

/// Planes de asesoría veterinaria y estado de la suscripción del usuario.
class SubscriptionsScreen extends ConsumerStatefulWidget {
  const SubscriptionsScreen({super.key});

  @override
  ConsumerState<SubscriptionsScreen> createState() =>
      _SubscriptionsScreenState();
}

class _SubscriptionsScreenState extends ConsumerState<SubscriptionsScreen> {
  BillingPeriod? _period;

  @override
  Widget build(BuildContext context) {
    final subscription = ref.watch(subscriptionProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Planes')),
      body: subscription.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('No se pudo cargar tu suscripción.'),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => ref.invalidate(subscriptionProvider),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
        data: (current) {
          final active =
              current != null && current.isActiveAt(DateTime.now());
          final period = _period ?? current?.period ?? BillingPeriod.monthly;

          return ResponsiveCenter(
            maxWidth: 1100,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (active) ...[
                  _CurrentPlanCard(subscription: current),
                  const SizedBox(height: 24),
                ] else ...[
                  Text(
                    'Asesoría veterinaria para tu hato',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Consultas en línea, planes sanitarios y descuentos en '
                    'todos los insumos. Cancela cuando quieras.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 20),
                ],
                Center(
                  child: SegmentedButton<BillingPeriod>(
                    segments: const [
                      ButtonSegment(
                        value: BillingPeriod.monthly,
                        label: Text('Mensual'),
                      ),
                      ButtonSegment(
                        value: BillingPeriod.annual,
                        label: Text('Anual · 2 meses gratis'),
                      ),
                    ],
                    selected: {period},
                    onSelectionChanged: (s) =>
                        setState(() => _period = s.first),
                  ),
                ),
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final cards = [
                      for (final plan in subscriptionPlans)
                        _PlanCard(
                          plan: plan,
                          period: period,
                          isCurrent: active &&
                              !current.isCanceled &&
                              current.planId == plan.id &&
                              current.period == period,
                          hasActivePlan: active,
                        ),
                    ];
                    if (constraints.maxWidth < 720) {
                      return Column(
                        children: [
                          for (final c in cards) ...[
                            c,
                            const SizedBox(height: 16),
                          ],
                        ],
                      );
                    }
                    return IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < cards.length; i++) ...[
                            if (i > 0) const SizedBox(width: 16),
                            Expanded(child: cards[i]),
                          ],
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
                Text(
                  'Precios en MXN con IVA incluido. Los cobros se procesan '
                  'con Stripe en modo de prueba.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CurrentPlanCard extends ConsumerWidget {
  const _CurrentPlanCard({required this.subscription});

  final UserSubscription subscription;

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Cancelar suscripción?'),
        content: Text(
          'Conservarás los beneficios hasta el '
          '${_date(subscription.renewsAt)} y ya no se te cobrará la renovación.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Mantener plan'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancelar suscripción'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final ok =
        await ref.read(subscriptionControllerProvider.notifier).cancel();
    if (context.mounted) {
      showAppSnack(
        context,
        ok ? 'Suscripción cancelada.' : 'No se pudo cancelar. Intenta de nuevo.',
      );
    }
  }

  Future<void> _resume(BuildContext context, WidgetRef ref) async {
    final ok =
        await ref.read(subscriptionControllerProvider.notifier).resume();
    if (context.mounted) {
      showAppSnack(
        context,
        ok ? 'Tu suscripción se renovará normalmente.' : 'No se pudo reactivar.',
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final plan = subscription.plan!;
    final busy = ref.watch(subscriptionControllerProvider).isLoading;
    final canceled = subscription.isCanceled;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(plan.icon, size: 32, color: scheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Tu plan', style: theme.textTheme.bodySmall),
                      Text(
                        '${plan.name} · ${subscription.period.label}',
                        style: theme.textTheme.titleLarge,
                      ),
                    ],
                  ),
                ),
                Chip(
                  label: Text(canceled ? 'Cancelada' : 'Activa'),
                  avatar: Icon(
                    canceled ? Icons.schedule : Icons.check_circle,
                    size: 18,
                    color: canceled ? scheme.error : scheme.secondary,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            _InfoRow(
              icon: Icons.event_outlined,
              text: canceled
                  ? 'Beneficios hasta el ${_date(subscription.renewsAt)}'
                  : 'Próximo cobro: ${_date(subscription.renewsAt)} · '
                      '${formatMoney(subscription.amount)}',
            ),
            _InfoRow(
              icon: Icons.credit_card,
              text: '${subscription.brand} •••• ${subscription.last4}'
                  '${subscription.provider.isEmpty ? '' : ' · ${subscription.provider}'}',
            ),
            _InfoRow(
              icon: Icons.local_offer_outlined,
              text: '${plan.discountPercent}% de descuento aplicado en tus pedidos',
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: canceled
                  ? FilledButton.tonal(
                      onPressed: busy ? null : () => _resume(context, ref),
                      child: const Text('Reactivar renovación'),
                    )
                  : TextButton(
                      onPressed: busy ? null : () => _cancel(context, ref),
                      child: const Text('Cancelar suscripción'),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.plan,
    required this.period,
    required this.isCurrent,
    required this.hasActivePlan,
  });

  final SubscriptionPlan plan;
  final BillingPeriod period;
  final bool isCurrent;
  final bool hasActivePlan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final annual = period == BillingPeriod.annual;

    final card = Card(
      margin: EdgeInsets.zero,
      shape: plan.recommended
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: Color(0xFFB8913B), width: 2),
            )
          : null,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(plan.icon, color: scheme.primary),
                const SizedBox(width: 8),
                Text(plan.name, style: theme.textTheme.titleLarge),
              ],
            ),
            const SizedBox(height: 4),
            Text(plan.tagline, style: theme.textTheme.bodySmall),
            const SizedBox(height: 16),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: formatMoney(plan.priceFor(period)),
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  TextSpan(
                    text: annual ? ' /año' : ' /mes',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            if (annual)
              Text(
                'Ahorras ${formatMoney(plan.annualSavings)} al año',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.secondary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            const Divider(height: 24),
            for (final f in plan.features)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.check_circle_outline,
                        size: 20, color: scheme.secondary),
                    const SizedBox(width: 8),
                    Expanded(child: Text(f, style: theme.textTheme.bodyMedium)),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: isCurrent
                  ? const OutlinedButton(
                      onPressed: null,
                      child: Text('Plan actual'),
                    )
                  : FilledButton(
                      onPressed: () => context.push(
                        '/subscriptions/checkout/${plan.id}'
                        '?period=${period.id}',
                      ),
                      child: Text(
                        hasActivePlan ? 'Cambiar a este plan' : 'Elegir plan',
                      ),
                    ),
            ),
          ],
        ),
      ),
    );

    if (!plan.recommended) return card;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        card,
        Positioned(
          top: -10,
          right: 16,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFB8913B),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Recomendado',
              style: theme.textTheme.labelSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
