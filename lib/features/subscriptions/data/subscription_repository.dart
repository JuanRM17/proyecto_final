import 'package:firebase_database/firebase_database.dart';

import '../../payments/models/payment_receipt.dart';
import '../models/subscription_plan.dart';
import '../models/user_subscription.dart';

/// Suscripción en `subscriptions/{uid}` y sus cobros en
/// `subscriptions/{uid}/history`.
class SubscriptionRepository {
  SubscriptionRepository(this._db);

  final FirebaseDatabase _db;

  Stream<UserSubscription?> watch(String uid) => _db
      .ref('subscriptions/$uid')
      .onValue
      .map((event) => UserSubscription.fromMap(event.snapshot.value));

  Future<void> activate({
    required String uid,
    required SubscriptionPlan plan,
    required BillingPeriod period,
    required PaymentReceipt receipt,
  }) async {
    final now = DateTime.now();
    final amount = plan.priceFor(period);
    final ref = _db.ref('subscriptions/$uid');

    await ref.update({
      'planId': plan.id,
      'period': period.id,
      'amount': amount,
      'status': UserSubscription.statusActive,
      'startedAt': now.millisecondsSinceEpoch,
      'renewsAt': period.renewalFrom(now).millisecondsSinceEpoch,
      'canceledAt': null,
      ...receipt.toMap(),
    }).timeout(const Duration(seconds: 15));

    await ref.child('history').push().set({
      'planId': plan.id,
      'period': period.id,
      'amount': amount,
      'createdAt': ServerValue.timestamp,
      ...receipt.toMap(),
    }).timeout(const Duration(seconds: 15));
  }

  Future<void> cancel(String uid) => _db.ref('subscriptions/$uid').update({
        'status': UserSubscription.statusCanceled,
        'canceledAt': ServerValue.timestamp,
      }).timeout(const Duration(seconds: 15));

  Future<void> resume(String uid) => _db.ref('subscriptions/$uid').update({
        'status': UserSubscription.statusActive,
        'canceledAt': null,
      }).timeout(const Duration(seconds: 15));
}
