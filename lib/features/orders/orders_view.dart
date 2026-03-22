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

  Future<bool> _confirmDelete(BuildContext context, FlowerOrder order) async {
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Eliminar pedido'),
            content: Text(
              '¿Seguro que quieres eliminar el pedido ${order.id}?',
            ),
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

  Color _statusBg(String status) {
    switch (status) {
      case 'Entregado':
        return const Color(0xFFE8F7EC);
      case 'Listo':
        return const Color(0xFFE8EEFF);
      case 'En preparación':
        return const Color(0xFFFFF3DE);
      default:
        return const Color(0xFFF1E8FF);
    }
  }

  Color _statusFg(String status) {
    switch (status) {
      case 'Entregado':
        return const Color(0xFF215732);
      case 'Listo':
        return const Color(0xFF294C8A);
      case 'En preparación':
        return const Color(0xFF8A5A00);
      default:
        return const Color(0xFF5E3A8A);
    }
  }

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
      final q = orderQuery.toLowerCase();
      final matchesQuery =
          orderQuery.trim().isEmpty ||
          o.id.toLowerCase().contains(q) ||
          o.customer.toLowerCase().contains(q) ||
          o.description.toLowerCase().contains(q) ||
          o.status.toLowerCase().contains(q);
      final matchesStatus =
          orderStatusFilter == 'Todos' || o.status == orderStatusFilter;
      return matchesQuery && matchesStatus;
    }).toList();

    return buildPageScaffold(
      'Pedidos',
      'Seguimiento claro de entregas y estados',
      Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              buildSectionHeader(
                context,
                'Gestión de pedidos',
                'Filtra por cliente, folio o estado de entrega.',
                trailing: FilledButton.icon(
                  onPressed:
                      store.canManageCatalog && store.customers.isNotEmpty
                      ? onAdd
                      : null,
                  icon: const Icon(Icons.add),
                  label: const Text('Nuevo pedido'),
                ),
              ),
              const SizedBox(height: 16),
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
              const SizedBox(height: 16),
              if (filtered.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Text('No hay pedidos que coincidan con el filtro.'),
                )
              else
                ...filtered.map(
                  (order) => Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ),
                    child: ListTile(
                      title: Text('${order.id} • ${order.customer}'),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(order.description),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              buildStatusChip(
                                context,
                                order.status,
                                background: _statusBg(order.status),
                                foreground: _statusFg(order.status),
                              ),
                              buildStatusChip(
                                context,
                                DateFormat(
                                  'dd/MM/yyyy HH:mm',
                                ).format(order.deliveryDate),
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
                            currency.format(order.total),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          IconButton(
                            onPressed: store.canManageCatalog
                                ? () => onEdit(order)
                                : null,
                            tooltip: 'Editar',
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            onPressed: store.canManageCatalog
                                ? () async {
                                    final ok = await _confirmDelete(
                                      context,
                                      order,
                                    );
                                    if (ok) {
                                      await store.deleteOrder(order.id);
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
