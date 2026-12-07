import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/notification_service.dart';
import '../../../core/services/preferences_provider.dart';

class PushTopic {
  const PushTopic({
    required this.id,
    required this.title,
    required this.description,
  });

  final String id;
  final String title;
  final String description;
}

const pushTopics = [
  PushTopic(
    id: 'pedidos',
    title: 'Pedidos',
    description: 'Avisos cuando tu compra o pedido fue realizado',
  ),
  PushTopic(
    id: 'avisos',
    title: 'Campañas y avisos',
    description: 'Promociones, campañas de vacunación y comunicados',
  ),
];

/// Temas a los que se suscribe a cada usuario la primera vez (puede
/// desactivarlos después en Perfil > Notificaciones).
const defaultPushTopics = ['pedidos', 'avisos'];

final notificationServiceProvider =
    Provider<NotificationService>((ref) => NotificationService());


/// Temas a los que está suscrito el usuario (se guarda en el dispositivo).
class TopicSubscriptionsNotifier extends Notifier<Set<String>> {
  static const _key = 'fcm_topics';
  static const _initKey = 'fcm_topics_initialized';
  static const _defaultsKey = 'fcm_default_topics_applied';

  @override
  Set<String> build() {
    final saved = ref.read(sharedPreferencesProvider).getStringList(_key);
    return (saved ?? const <String>[]).toSet();
  }

  /// Suscribe a los temas por defecto una sola vez por tema, para no
  /// reactivar alguno que el usuario haya desactivado.
  Future<void> syncOnLogin() async {
    final prefs = ref.read(sharedPreferencesProvider);
    final applied = (prefs.getStringList(_defaultsKey) ??
            // Versiones anteriores solo suscribían a "pedidos".
            (prefs.getBool(_initKey) == true ? ['pedidos'] : <String>[]))
        .toSet();

    for (final topic in defaultPushTopics) {
      if (applied.contains(topic)) continue;
      if (await setSubscribed(topic, true)) applied.add(topic);
    }
    await prefs.setStringList(_defaultsKey, applied.toList());
  }

  /// Devuelve false si no se pudo cambiar (por ejemplo, sin conexión).
  Future<bool> setSubscribed(String topic, bool subscribed) async {
    if (!supportsPushNotifications) return false;
    try {
      final service = ref.read(notificationServiceProvider);
      if (subscribed) {
        await service.subscribe(topic);
      } else {
        await service.unsubscribe(topic);
      }
    } catch (_) {
      return false;
    }

    final next = {...state};
    if (subscribed) {
      next.add(topic);
    } else {
      next.remove(topic);
    }
    state = next;
    await ref.read(sharedPreferencesProvider).setStringList(_key, next.toList());
    return true;
  }
}

final topicSubscriptionsProvider =
    NotifierProvider<TopicSubscriptionsNotifier, Set<String>>(
  TopicSubscriptionsNotifier.new,
);