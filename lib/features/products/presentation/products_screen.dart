import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/app_network_image.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../cart/providers/cart_provider.dart';
import '../models/product.dart';
import '../providers/products_provider.dart';

class ProductsScreen extends ConsumerWidget {
  const ProductsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(productsProvider);
    final filtered = ref.watch(filteredProductsProvider);
    final selected = ref.watch(productCategoryProvider);

    return ResponsiveCenter(
      maxWidth: 1200,
      child: Column(
        children: [
          all.maybeWhen(
            data: (list) {
              final categories = list.map((p) => p.category).toSet().toList()
                ..sort();
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Todos'),
                      selected: selected == null,
                      onSelected: (_) =>
                          ref.read(productCategoryProvider.notifier).select(null),
                    ),
                    for (final c in categories) ...[
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text(c),
                        selected: selected == c,
                        onSelected: (_) => ref
                            .read(productCategoryProvider.notifier)
                            .select(c),
                      ),
                    ],
                  ],
                ),
              );
            },
            orElse: () => const SizedBox.shrink(),
          ),
          Expanded(
            child: filtered.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('No se pudieron cargar los productos.'),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => ref.invalidate(productsProvider),
                      child: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
              data: (products) {
                if (products.isEmpty) {
                  return const Center(
                    child: Text('No hay productos para mostrar.'),
                  );
                }
                return GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 240,
                    childAspectRatio: 0.62,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                  ),
                  itemCount: products.length,
                  itemBuilder: (context, i) => _ProductCard(
                    key: ValueKey(products[i].id),
                    product: products[i],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Tarjeta de insumo que se voltea al tocarla: al frente la foto, el precio
/// y el botón de agregar; atrás la descripción del producto.
class _ProductCard extends StatefulWidget {
  const _ProductCard({super.key, required this.product});

  final Product product;

  @override
  State<_ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<_ProductCard> {
  bool _showBack = false;

  void _flip() => setState(() => _showBack = !_showBack);

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: _showBack ? math.pi : 0),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeInOutCubic,
      builder: (context, angle, _) {
        // Pasada la mitad del giro se dibuja el reverso, girado otros 180°
        // para que su contenido no se vea en espejo.
        final backVisible = angle > math.pi / 2;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0015) // perspectiva
            ..rotateY(angle),
          child: backVisible
              ? Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.rotationY(math.pi),
                  child: _ProductBack(product: widget.product, onTap: _flip),
                )
              : _ProductFront(product: widget.product, onTap: _flip),
        );
      },
    );
  }
}

class _ProductFront extends StatelessWidget {
  const _ProductFront({required this.product, required this.onTap});

  final Product product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AppNetworkImage(url: product.imageUrl),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: CircleAvatar(
                      radius: 14,
                      backgroundColor:
                          theme.colorScheme.surface.withValues(alpha: 0.85),
                      child: Icon(Icons.info_outline,
                          size: 18, color: theme.colorScheme.primary),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    formatMoney(product.price),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _AddButton(product: product),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductBack extends StatelessWidget {
  const _ProductBack({required this.product, required this.onTap});

  final Product product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ),
                  Icon(Icons.flip, size: 18, color: theme.colorScheme.outline),
                ],
              ),
              if (product.category.isNotEmpty) ...[
                const SizedBox(height: 6),
                Chip(
                  label: Text(product.category),
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                ),
              ],
              const Divider(height: 16),
              Expanded(
                child: SingleChildScrollView(
                  child: Text(
                    product.description.isEmpty
                        ? 'Sin descripción disponible.'
                        : product.description,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                formatMoney(product.price),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              _AddButton(product: product),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddButton extends ConsumerWidget {
  const _AddButton({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FilledButton.tonal(
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(40)),
      onPressed: () {
        ref.read(cartProvider.notifier).add(product);
        showAppSnack(context, 'Agregado al carrito');
      },
      child: const Text('Agregar'),
    );
  }
}
