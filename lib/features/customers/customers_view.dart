import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../widgets/ui_bits.dart';

class CustomersView extends StatelessWidget {
  const CustomersView({
    super.key,
    required this.store,
    required this.customerQuery,
    required this.onQueryChanged,
    required this.onAdd,
    required this.onEdit,
  });

  final PosStore store;
  final String customerQuery;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onAdd;
  final ValueChanged<Customer> onEdit;

  @override
  Widget build(BuildContext context) {
    final filtered = customerQuery.trim().isEmpty
        ? store.customers
        : store.customers
              .where(
                (c) =>
                    c.name.toLowerCase().contains(
                      customerQuery.toLowerCase(),
                    ) ||
                    c.city.toLowerCase().contains(
                      customerQuery.toLowerCase(),
                    ) ||
                    c.phone.contains(customerQuery),
              )
              .toList();

    return buildPageScaffold(
      'Clientes',
      'Directorio editable',
      Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              TextField(
                onChanged: onQueryChanged,
                decoration: buildInput('Buscar cliente, ciudad o teléfono'),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: store.canManageCatalog ? onAdd : null,
                  icon: const Icon(Icons.add),
                  label: const Text('Agregar cliente'),
                ),
              ),
              const SizedBox(height: 12),
              ...filtered.map(
                (customer) => ListTile(
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFFE7F0EA),
                    child: Text(customer.name.characters.first),
                  ),
                  title: Text(customer.name),
                  subtitle: Text('${customer.phone} • ${customer.city}'),
                  trailing: Wrap(
                    spacing: 8,
                    children: [
                      IconButton(
                        onPressed: store.canManageCatalog
                            ? () => onEdit(customer)
                            : null,
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        onPressed: store.canManageCatalog
                            ? () => store.deleteCustomer(customer.id)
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
