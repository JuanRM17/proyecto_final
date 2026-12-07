import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/app_network_image.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../home/providers/home_tab_provider.dart';
import '../models/inventory_item.dart';
import '../providers/inventory_provider.dart';

/// Pestaña con los insumos veterinarios que el usuario tiene.
class InventoryScreen extends ConsumerWidget {
  const InventoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inventory = ref.watch(inventoryProvider);
    final category = ref.watch(inventoryCategoryProvider);

    return ResponsiveCenter(
      maxWidth: 760,
      child: inventory.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _Message(
          icon: Icons.cloud_off_outlined,
          text: 'No se pudo cargar tu inventario.',
          action: OutlinedButton(
            onPressed: () => ref.invalidate(inventoryProvider),
            child: const Text('Reintentar'),
          ),
        ),
        data: (items) {
          if (items.isEmpty) {
            return _Message(
              icon: Icons.inventory_2_outlined,
              text: 'Aún no tienes insumos.\n'
                  'Lo que compres en la tienda aparecerá aquí.',
              action: FilledButton(
                onPressed: () => ref.read(homeTabProvider.notifier).select(1),
                child: const Text('Ir a la tienda'),
              ),
            );
          }

          final categories = items.map((i) => i.category).toSet().toList()
            ..sort();
          final visible = category == null
              ? items
              : items.where((i) => i.category == category).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              if (categories.length > 1) ...[
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: const Text('Todos'),
                        selected: category == null,
                        onSelected: (_) => ref
                            .read(inventoryCategoryProvider.notifier)
                            .select(null),
                      ),
                      for (final c in categories) ...[
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: Text(c),
                          selected: category == c,
                          onSelected: (_) => ref
                              .read(inventoryCategoryProvider.notifier)
                              .select(c),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              for (final item in visible) ...[
                _InventoryTile(item: item),
                const SizedBox(height: 12),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _InventoryTile extends ConsumerWidget {
  const _InventoryTile({required this.item});

  final InventoryItem item;

  Future<void> _adjust(BuildContext context, WidgetRef ref, int delta) async {
    try {
      await adjustInventory(ref, item.productId, delta);
    } catch (_) {
      if (context.mounted) {
        showAppSnack(context, 'No se pudo actualizar el inventario.');
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final lastDate = formatDateTime(item.lastPurchase).split(' ').first;

    return Opacity(
      opacity: item.isOut ? 0.75 : 1,
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 64,
                    height: 64,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: AppNetworkImage(url: item.imageUrl),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${item.category} · Última compra $lastDate',
                          style: theme.textTheme.bodySmall,
                        ),
                        if (item.isOut || item.isLow) ...[
                          const SizedBox(height: 6),
                          _StatusBadge(out: item.isOut),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    children: [
                      Text(
                        '${item.stock}',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: item.isOut
                              ? scheme.outline
                              : item.isLow
                                  ? scheme.error
                                  : scheme.primary,
                        ),
                      ),
                      Text(
                        item.stock == 1 ? 'unidad' : 'unidades',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ],
              ),
              const Divider(height: 24),
              Row(
                children: [
                  const Spacer(),
                  IconButton(
                    tooltip: 'Agregar una unidad',
                    onPressed: () => _adjust(context, ref, 1),
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                  const SizedBox(width: 4),
                  OutlinedButton.icon(
                    onPressed:
                        item.isOut ? null : () => _adjust(context, ref, -1),
                    icon: const Icon(Icons.remove_circle_outline, size: 18),
                    label: const Text('Usar 1'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.out});

  final bool out;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = out ? scheme.outline : scheme.error;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        out ? 'Agotado' : 'Por agotarse',
        style: Theme.of(context)
            .textTheme
            .labelSmall
            ?.copyWith(color: color, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text, this.action});

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 72, color: theme.colorScheme.outline),
            const SizedBox(height: 16),
            Text(text,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge),
            if (action != null) ...[
              const SizedBox(height: 20),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
