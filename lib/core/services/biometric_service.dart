import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

/// Biométrico solo en móvil.
bool get supportsBiometrics =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

class BiometricService {
  final LocalAuthentication _auth = LocalAuthentication();

  /// ¿El dispositivo tiene huella, rostro o bloqueo de pantalla configurado?
  Future<bool> isAvailable() async {
    if (!supportsBiometrics) return false;
    try {
      return await _auth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  /// Muestra el diálogo del sistema. Devuelve false si se cancela o falla.
  Future<bool> authenticate(String reason) async {
    if (!await isAvailable()) return false;
    try {
      return await _auth.authenticate(localizedReason: reason);
    } catch (_) {
      return false;
    }
  }
}

final biometricServiceProvider =
    Provider<BiometricService>((ref) => BiometricService());