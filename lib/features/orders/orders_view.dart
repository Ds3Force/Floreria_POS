import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../widgets/ui_bits.dart';

class OrdersView extends StatelessWidget {
  const OrdersView({
    super.key,
    required this.store,
    required this.orderQuery,
    required this.orderStatusFilter,
    required this.onQueryChanged,
    required this.onStatusChanged,
    required this.onAdd,
    required this.onEdit,
  });

  final PosStore store;
  final String orderQuery;
  final String orderStatusFilter;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<String> onStatusChanged;
  final VoidCallback onAdd;
  final ValueChanged<FlowerOrder> onEdit;

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'es_MX', symbol: r'$');
    const statuses = [
      'Todos',
      'Confirmado',
      'En preparación',
      'Listo',
      'Entregado',
    ];
    final filtered = store.orders.where((o) {
      final matchesQuery =
          orderQuery.trim().isEmpty ||
          o.id.toLowerCase().contains(orderQuery.toLowerCase()) ||
          o.customer.toLowerCase().contains(orderQuery.toLowerCase()) ||
          o.description.toLowerCase().contains(orderQuery.toLowerCase()) ||
          o.status.toLowerCase().contains(orderQuery.toLowerCase());
      final matchesStatus =
          orderStatusFilter == 'Todos' || o.status == orderStatusFilter;
      return matchesQuery && matchesStatus;
    }).toList();

    return buildPageScaffold(
      'Pedidos',
      'Gestión de entregas con filtros',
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
                      decoration: buildInput('Buscar pedido, cliente o estado'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 220,
                    child: DropdownButtonFormField<String>(
                      initialValue: orderStatusFilter,
                      items: statuses
                          .map(
                            (s) => DropdownMenuItem(value: s, child: Text(s)),
                          )
                          .toList(),
                      onChanged: (value) => onStatusChanged(value ?? 'Todos'),
                      decoration: buildInput('Estado'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed:
                      store.canManageCatalog && store.customers.isNotEmpty
                      ? onAdd
                      : null,
                  icon: const Icon(Icons.add),
                  label: const Text('Nuevo pedido'),
                ),
              ),
              const SizedBox(height: 12),
              ...filtered.map(
                (order) => ListTile(
                  title: Text('${order.id} • ${order.customer}'),
                  subtitle: Text(
                    '${order.description}\n${DateFormat('dd/MM/yyyy HH:mm').format(order.deliveryDate)} • ${order.status}',
                  ),
                  isThreeLine: true,
                  trailing: Wrap(
                    spacing: 8,
                    children: [
                      Text(currency.format(order.total)),
                      IconButton(
                        onPressed: store.canManageCatalog
                            ? () => onEdit(order)
                            : null,
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        onPressed: store.canManageCatalog
                            ? () => store.deleteOrder(order.id)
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
