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
      'CRUD completo con filtros útiles',
      Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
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
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: store.canManageCatalog ? onAdd : null,
                  icon: const Icon(Icons.add),
                  label: const Text('Agregar producto'),
                ),
              ),
              const SizedBox(height: 12),
              ...filtered.map(
                (product) => ListTile(
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFFF0E8E3),
                    child: Icon(
                      product.iconData,
                      color: const Color(0xFF835B47),
                    ),
                  ),
                  title: Text(product.name),
                  subtitle: Text(
                    '${product.category} • Stock ${product.stock} • Mín ${product.minStock}',
                  ),
                  trailing: Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(currency.format(product.price)),
                      IconButton(
                        onPressed: store.canManageCatalog
                            ? () => onEdit(product)
                            : null,
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        onPressed: store.canManageCatalog
                            ? () => store.deleteProduct(product.id)
                            : null,
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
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
