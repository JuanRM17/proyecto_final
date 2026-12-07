import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/biometric_service.dart';
import '../providers/auth_provider.dart';
import '../providers/biometric_provider.dart';

class BiometricLockScreen extends ConsumerStatefulWidget {
  const BiometricLockScreen({super.key});

  @override
  ConsumerState<BiometricLockScreen> createState() =>
      _BiometricLockScreenState();
}

class _BiometricLockScreenState extends ConsumerState<BiometricLockScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
  }

  Future<void> _unlock() async {
    final service = ref.read(biometricServiceProvider);

    if (!await service.isAvailable()) {
      // El dispositivo ya no tiene huella ni bloqueo: se desactiva el bloqueo.
      if (!mounted) return;
      await ref.read(biometricEnabledProvider.notifier).setEnabled(false);
      if (!mounted) return;
      ref.read(appUnlockedProvider.notifier).unlock();
      return;
    }

    final ok = await service.authenticate('Desbloquea GanaderiApp');
    if (!mounted) return;
    if (ok) ref.read(appUnlockedProvider.notifier).unlock();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.fingerprint,
                      size: 96, color: theme.colorScheme.primary),
                  const SizedBox(height: 24),
                  Text('GanaderiApp bloqueada',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall),
                  const SizedBox(height: 8),
                  const Text('Verifica tu identidad para continuar',
                      textAlign: TextAlign.center),
                  const SizedBox(height: 32),
                  FilledButton(
                    onPressed: _unlock,
                    child: const Text('Desbloquear'),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () =>
                        ref.read(authControllerProvider.notifier).signOut(),
                    child: const Text('Cerrar sesión'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}