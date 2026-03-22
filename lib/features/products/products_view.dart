import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../widgets/ui_bits.dart';

class ProductsView extends StatelessWidget {
  const ProductsView({
    super.key,
    required this.store,
    required this.productQuery,
    required this.productCategoryFilter,
    required this.onQueryChanged,
    required this.onCategoryChanged,
    required this.onAdd,
    required this.onEdit,
  });

  final PosStore store;
  final String productQuery;
  final String productCategoryFilter;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<String> onCategoryChanged;
  final VoidCallback onAdd;
  final ValueChanged<Product> onEdit;

  Future<bool> _confirmDelete(BuildContext context, Product product) async {
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Eliminar producto'),
            content: Text('¿Seguro que quieres eliminar ${product.name}?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Eliminar'),
              ),
            ],
          ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'es_MX', symbol: r'$');
    final categories = [
      'Todas',
      ...{...store.products.map((p) => p.category)}.toList()..sort(),
    ];
    final filtered = store.products.where((p) {
      final matchesQuery =
          productQuery.trim().isEmpty ||
          p.name.toLowerCase().contains(productQuery.toLowerCase()) ||
          p.category.toLowerCase().contains(productQuery.toLowerCase());
      final matchesCategory =
          productCategoryFilter == 'Todas' ||
          p.category == productCategoryFilter;
      return matchesQuery && matchesCategory;
    }).toList();

    return buildPageScaffold(
      'Productos',
      'Catálogo claro, filtrable y fácil de operar',
      Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              buildSectionHeader(
                context,
                'Catálogo de productos',
                'Busca, filtra y administra flores y artículos sin perderte.',
                trailing: FilledButton.icon(
                  onPressed: store.canManageCatalog ? onAdd : null,
                  icon: const Icon(Icons.add),
                  label: const Text('Agregar producto'),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      onChanged: onQueryChanged,
                      decoration: buildInput('Buscar producto o categoría'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 220,
                    child: DropdownButtonFormField<String>(
                      initialValue: productCategoryFilter,
                      items: categories
                          .map(
                            (c) => DropdownMenuItem(value: c, child: Text(c)),
                          )
                          .toList(),
                      onChanged: (value) => onCategoryChanged(value ?? 'Todas'),
                      decoration: buildInput('Categoría'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (filtered.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Text('No hay productos que coincidan con el filtro.'),
                )
              else
                ...filtered.map(
                  (product) => Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: const Color(0xFFF0E8E3),
                        child: Icon(
                          product.iconData,
                          color: const Color(0xFF835B47),
                        ),
                      ),
                      title: Text(product.name),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(product.category),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              buildStatusChip(
                                context,
                                'Stock ${product.stock}',
                                background: product.stock <= product.minStock
                                    ? const Color(0xFFFFE7E3)
                                    : const Color(0xFFE8F7EC),
                                foreground: product.stock <= product.minStock
                                    ? const Color(0xFF9F2D20)
                                    : const Color(0xFF215732),
                              ),
                              buildStatusChip(
                                context,
                                'Mín ${product.minStock}',
                                background: const Color(0xFFE8EEFF),
                                foreground: const Color(0xFF294C8A),
                              ),
                            ],
                          ),
                        ],
                      ),
                      trailing: Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            currency.format(product.price),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          IconButton(
                            onPressed: store.canManageCatalog
                                ? () => onEdit(product)
                                : null,
                            tooltip: 'Editar',
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            onPressed: store.canManageCatalog
                                ? () async {
                                    final ok = await _confirmDelete(
                                      context,
                                      product,
                                    );
                                    if (ok) {
                                      await store.deleteProduct(product.id);
                                    }
                                  }
                                : null,
                            tooltip: 'Eliminar',
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
