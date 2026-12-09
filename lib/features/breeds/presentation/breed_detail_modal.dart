import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/responsive.dart';
import '../../../core/widgets/app_network_image.dart';
import '../data/breed_vet_catalog.dart';
import '../models/breed.dart';

/// Abre la ficha de la raza cubriendo toda la pantalla, con transición
/// de la imagen (Hero) desde la tarjeta.
Future<void> showBreedDetail(BuildContext context, Breed breed) {
  return Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      opaque: true,
      fullscreenDialog: true,
      transitionDuration: const Duration(milliseconds: 450),
      reverseTransitionDuration: const Duration(milliseconds: 350),
      pageBuilder: (_, _, _) => BreedDetailModal(breed: breed),
      transitionsBuilder: (_, animation, _, child) => FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: child,
      ),
    ),
  );
}

class BreedDetailModal extends StatelessWidget {
  const BreedDetailModal({super.key, required this.breed});

  final Breed breed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: ResponsiveCenter(
        maxWidth: 800,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              stretch: true,
              expandedHeight: 340,
              flexibleSpace: FlexibleSpaceBar(
                title: Text(breed.name),
                stretchModes: const [
                  StretchMode.zoomBackground,
                  StretchMode.fadeTitle,
                ],
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    Hero(
                      tag: 'breed-${breed.id}',
                      child: AppNetworkImage(url: breed.imageUrl),
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Colors.black54],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.all(24),
              sliver: SliverList.list(
                children: [
                  _InfoTile(
                    icon: Icons.place_outlined,
                    label: 'Origen',
                    value: breed.origin,
                  ),
                  _InfoTile(
                    icon: Icons.category_outlined,
                    label: 'Aptitud',
                    value: breed.purpose,
                  ),
                  _InfoTile(
                    icon: Icons.monitor_weight_outlined,
                    label: 'Peso aproximado',
                    value: breed.weight,
                  ),
                  const SizedBox(height: 16),
                  Text(breed.description, style: theme.textTheme.bodyLarge),
                  const SizedBox(height: 24),
                  Text('Características', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final t in breed.traits) Chip(label: Text(t)),
                    ],
                  ),
                  const SizedBox(height: 32),
                  _VetSection(info: resolveVetInfo(breed)),
                  const SizedBox(height: 24),
                  FilledButton.tonalIcon(
                    onPressed: () =>
                        GoRouter.of(context).push('/assistant', extra: breed),
                    icon: const Icon(Icons.support_agent),
                    label: Text('Preguntar al asistente sobre ${breed.name}'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(label),
        subtitle: Text(value),
      ),
    );
  }
}

/// Ficha veterinaria: descripción, cuidados sugeridos y enfermedades.
class _VetSection extends StatelessWidget {
  const _VetSection({required this.info});

  final VetInfo info;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(Icons.health_and_safety_outlined, color: scheme.primary),
            const SizedBox(width: 8),
            Text('Ficha veterinaria', style: theme.textTheme.titleLarge),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(info.description, style: theme.textTheme.bodyLarge),
          ),
        ),
        const SizedBox(height: 16),
        _VetList(
          title: 'Cuidados sugeridos',
          icon: Icons.check_circle_outline,
          color: scheme.secondary,
          items: info.care,
        ),
        const SizedBox(height: 16),
        _VetList(
          title: 'Enfermedades a las que es susceptible',
          icon: Icons.warning_amber_rounded,
          color: scheme.error,
          items: info.diseases,
        ),
        const SizedBox(height: 16),
        Text(
          info.isGeneric
              ? 'No hay datos específicos de esta raza; se muestran '
                    'recomendaciones generales para bovinos. '
                    'Consulta a tu médico veterinario zootecnista.'
              : 'Información orientativa. Consulta a tu médico veterinario '
                    'zootecnista para un plan sanitario adecuado a tu región.',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _VetList extends StatelessWidget {
  const _VetList({
    required this.title,
    required this.icon,
    required this.color,
    required this.items,
  });

  final String title;
  final IconData icon;
  final Color color;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (items.isEmpty) return const SizedBox.shrink();

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon, size: 20, color: color),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(item, style: theme.textTheme.bodyMedium),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
