import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../auth/providers/auth_provider.dart';
import '../../payments/models/payment_receipt.dart';
import '../data/subscription_repository.dart';
import '../models/subscription_plan.dart';
import '../models/user_subscription.dart';

final subscriptionRepositoryProvider = Provider<SubscriptionRepository>(
  (ref) => SubscriptionRepository(ref.watch(firebaseDatabaseProvider)),
);

final subscriptionProvider =
    StreamProvider.autoDispose<UserSubscription?>((ref) {
  final uid = ref.watch(sessionProvider.select((u) => u?.uid));
  if (uid == null) return Stream.value(null);
  return ref.watch(subscriptionRepositoryProvider).watch(uid);
});

/// Plan con beneficios vigentes, o null.
final activePlanProvider = Provider.autoDispose<SubscriptionPlan?>((ref) {
  final sub = ref.watch(subscriptionProvider).value;
  if (sub == null || !sub.isActiveAt(DateTime.now())) return null;
  return sub.plan;
});

/// Descuento (0–100) que el plan vigente aplica a los pedidos.
final subscriptionDiscountProvider = Provider.autoDispose<int>(
  (ref) => ref.watch(activePlanProvider)?.discountPercent ?? 0,
);

class SubscriptionController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  String? get _uid => ref.read(sessionProvider)?.uid;

  /// Cobra con [charge] y activa el plan. Devuelve true si todo salió bien.
  Future<bool> subscribe({
    required SubscriptionPlan plan,
    required BillingPeriod period,
    required Future<PaymentReceipt> Function(double amount) charge,
  }) async {
    final uid = _uid;
    if (uid == null) return false;

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final receipt = await charge(plan.priceFor(period));
      await ref.read(subscriptionRepositoryProvider).activate(
            uid: uid,
            plan: plan,
            period: period,
            receipt: receipt,
          );
    });
    return !state.hasError;
  }

  Future<bool> cancel() => _run((repo, uid) => repo.cancel(uid));

  Future<bool> resume() => _run((repo, uid) => repo.resume(uid));

  Future<bool> _run(
    Future<void> Function(SubscriptionRepository repo, String uid) action,
  ) async {
    final uid = _uid;
    if (uid == null) return false;
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => action(ref.read(subscriptionRepositoryProvider), uid),
    );
    return !state.hasError;
  }
}

final subscriptionControllerProvider =
    AsyncNotifierProvider<SubscriptionController, void>(
  SubscriptionController.new,
);
