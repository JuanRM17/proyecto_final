import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/biometric_service.dart';
import '../../../core/services/preferences_provider.dart';

/// Si el usuario activó el bloqueo con huella (se guarda en el dispositivo).
class BiometricEnabledNotifier extends Notifier<bool> {
  static const _key = 'biometric_lock';

  @override
  bool build() => ref.read(sharedPreferencesProvider).getBool(_key) ?? false;

  /// Al activar, exige una verificación exitosa. Devuelve false si falla.
  Future<bool> setEnabled(bool value) async {
    if (value) {
      final ok = await ref
          .read(biometricServiceProvider)
          .authenticate('Confirma tu identidad para activar el bloqueo');
      if (!ok) return false;
    }
    await ref.read(sharedPreferencesProvider).setBool(_key, value);
    state = value;
    return true;
  }
}

final biometricEnabledProvider =
    NotifierProvider<BiometricEnabledNotifier, bool>(
  BiometricEnabledNotifier.new,
);

/// Se vuelve true cuando el usuario se desbloquea en esta ejecución.
class AppUnlockedNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void unlock() => state = true;
}

final appUnlockedProvider =
    NotifierProvider<AppUnlockedNotifier, bool>(AppUnlockedNotifier.new);