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

  Future<bool> _confirmDelete(BuildContext context, Customer customer) async {
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Eliminar cliente'),
            content: Text('¿Seguro que quieres eliminar a ${customer.name}?'),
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
    final filtered = customerQuery.trim().isEmpty
        ? store.customers
        : store.customers.where((c) {
            final q = customerQuery.toLowerCase();
            return c.name.toLowerCase().contains(q) ||
                c.city.toLowerCase().contains(q) ||
                c.phone.contains(customerQuery);
          }).toList();

    return buildPageScaffold(
      'Clientes',
      'Directorio limpio, rápido de buscar y fácil de editar',
      Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              buildSectionHeader(
                context,
                'Directorio de clientes',
                'Ubica clientes por nombre, ciudad o teléfono.',
                trailing: FilledButton.icon(
                  onPressed: store.canManageCatalog ? onAdd : null,
                  icon: const Icon(Icons.add),
                  label: const Text('Agregar cliente'),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                onChanged: onQueryChanged,
                decoration: buildInput('Buscar cliente, ciudad o teléfono'),
              ),
              const SizedBox(height: 16),
              if (filtered.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Text('No hay clientes que coincidan con la búsqueda.'),
                )
              else
                ...filtered.map(
                  (customer) => Container(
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
                        backgroundColor: const Color(0xFFE7F0EA),
                        child: Text(customer.name.characters.first),
                      ),
                      title: Text(customer.name),
                      subtitle: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          buildStatusChip(
                            context,
                            customer.city,
                            background: const Color(0xFFE8EEFF),
                            foreground: const Color(0xFF294C8A),
                          ),
                          buildStatusChip(
                            context,
                            customer.phone,
                            background: const Color(0xFFF1E8FF),
                            foreground: const Color(0xFF5E3A8A),
                          ),
                        ],
                      ),
                      trailing: Wrap(
                        spacing: 8,
                        children: [
                          IconButton(
                            onPressed: store.canManageCatalog
                                ? () => onEdit(customer)
                                : null,
                            tooltip: 'Editar',
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            onPressed: store.canManageCatalog
                                ? () async {
                                    final ok = await _confirmDelete(
                                      context,
                                      customer,
                                    );
                                    if (ok) {
                                      await store.deleteCustomer(customer.id);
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
