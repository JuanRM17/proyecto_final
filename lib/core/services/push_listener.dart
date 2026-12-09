import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/providers/auth_provider.dart';
import '../../features/home/providers/home_tab_provider.dart';
import '../../features/notifications/providers/notifications_provider.dart';
import '../router/app_router.dart';
import 'notification_service.dart';

/// Datos personalizados que entiende la app (en la consola: campaña >
/// Opciones adicionales > Datos personalizados):
///  - "route": pantalla a abrir, una de [_allowedRoutes].
///  - "tab": pestaña de inicio a mostrar, una de [_tabs].
const _allowedRoutes = {
  '/orders',
  '/cart',
  '/profile',
  '/notifications',
  '/map',
  '/assistant',
};
const _tabs = {'razas': 0, 'insumos': 1, 'inventario': 2};

final scaffoldMessengerKeyProvider =
    Provider<GlobalKey<ScaffoldMessengerState>>(
  (ref) => GlobalKey<ScaffoldMessengerState>(),
);

final pushListenerProvider = Provider<void>((ref) {
  if (!supportsPushNotifications) return;

  final router = ref.watch(routerProvider);
  final messengerKey = ref.watch(scaffoldMessengerKeyProvider);
  final subscriptions = <StreamSubscription<RemoteMessage>>[];

  /// Destino codificado como "/ruta" o "tab:nombre".
  String? targetOf(RemoteMessage message) {
    final route = message.data['route'];
    if (route is String && _allowedRoutes.contains(route)) return route;
    final tab = message.data['tab'];
    if (tab is String && _tabs.containsKey(tab.toLowerCase())) {
      return 'tab:${tab.toLowerCase()}';
    }
    return null;
  }

  void goTo(String? target) {
    if (target == null) return;
    if (target.startsWith('tab:')) {
      final index = _tabs[target.substring(4)];
      if (index == null) return;
      router.go('/');
      ref.read(homeTabProvider.notifier).select(index);
    } else if (_allowedRoutes.contains(target)) {
      router.push(target);
    }
  }

  void open(RemoteMessage message) => goTo(targetOf(message));

  // 1) Primer plano: Android no muestra la notificación del sistema con la
  //    app abierta, así que se avisa dentro de la app (iOS la muestra el
  //    sistema; ver NotificationService.init).
  subscriptions.add(
    FirebaseMessaging.onMessage.listen((message) {
      if (defaultTargetPlatform != TargetPlatform.android) return;
      final notification = message.notification;
      if (notification == null) return;

      final title = notification.title ?? 'GanaderiApp';
      final body = notification.body ?? '';
      final target = targetOf(message);

      messengerKey.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 6),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
                if (body.isNotEmpty) Text(body),
              ],
            ),
            action: target == null
                ? null
                : SnackBarAction(label: 'Ver', onPressed: () => goTo(target)),
          ),
        );
    }),
  );

  // 2) Segundo plano: el usuario toca la notificación.
  subscriptions.add(FirebaseMessaging.onMessageOpenedApp.listen(open));

  // 3) Cerrada: la app se abrió al tocar la notificación.
  FirebaseMessaging.instance.getInitialMessage().then((message) {
    if (message != null) {
      Future<void>.delayed(const Duration(seconds: 1), () => open(message));
    }
  }).catchError((_) {});

  // Permiso y suscripción por defecto al iniciar sesión.
  ref.listen(sessionProvider, (previous, next) {
    final wasAllowed = previous?.canAccess ?? false;
    if (next != null && next.canAccess && !wasAllowed) {
      _setup(ref);
    }
  }, fireImmediately: true);

  ref.onDispose(() {
    for (final s in subscriptions) {
      s.cancel();
    }
  });
});

Future<void> _setup(Ref ref) async {
  try {
    await ref.read(notificationServiceProvider).init();
    await ref.read(topicSubscriptionsProvider.notifier).syncOnLogin();
  } catch (e) {
    debugPrint('FCM setup error: $e');
  }
}