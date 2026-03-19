import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/store.dart';
import '../widgets/ui_bits.dart';

class DashboardView extends StatelessWidget {
  const DashboardView({super.key, required this.store});
  final PosStore store;

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'es_MX', symbol: r'$');
    return FutureBuilder<Map<String, Object?>>(
      future: store.dashboardStats(),
      builder: (context, snapshot) {
        final stats = snapshot.data;
        final salesToday = (stats?['salesToday'] as num?)?.toDouble() ?? 0;
        final activeOrders =
            (stats?['activeOrders'] as int?) ?? store.orders.length;
        final lowStock =
            (stats?['lowStock'] as int?) ??
            store.products.where((p) => p.stock <= p.minStock).length;
        final inventoryValue =
            (stats?['inventoryValue'] as num?)?.toDouble() ?? 0;
        final salesTodayCount = (stats?['salesTodayCount'] as int?) ?? 0;
        final cashToday =
            (stats?['cashToday'] as Map<String, Object?>?) ?? const {};
        final cashTotal = (cashToday['grandTotal'] as num?)?.toDouble() ?? 0;

        return buildPageScaffold(
          'Dashboard',
          'Resumen general del negocio',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  buildMetricCard(
                    'Ventas de hoy',
                    currency.format(salesToday),
                    Icons.attach_money_rounded,
                  ),
                  buildMetricCard(
                    'Pedidos activos',
                    activeOrders.toString(),
                    Icons.assignment_turned_in_rounded,
                  ),
                  buildMetricCard(
                    'Stock bajo',
                    lowStock.toString(),
                    Icons.warning_amber_rounded,
                  ),
                  buildMetricCard(
                    'Valor inventario',
                    currency.format(inventoryValue),
                    Icons.payments_outlined,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Pulso del día',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 12),
                            buildSummaryRow(
                              'Ventas registradas hoy',
                              salesTodayCount.toString(),
                            ),
                            buildSummaryRow(
                              'Pedidos pendientes',
                              activeOrders.toString(),
                            ),
                            buildSummaryRow(
                              'Caja del día',
                              currency.format(cashTotal),
                            ),
                            buildSummaryRow(
                              'Promedio por venta',
                              currency.format(
                                salesTodayCount == 0
                                    ? 0
                                    : cashTotal / salesTodayCount,
                              ),
                            ),
                            buildSummaryRow(
                              'Productos en alerta',
                              lowStock.toString(),
                              bold: true,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Últimas ventas',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 12),
                            if (store.sales.isEmpty)
                              const Text('Todavía no hay ventas registradas.')
                            else
                              ...store.sales
                                  .take(4)
                                  .map(
                                    (sale) => ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      title: Text(
                                        sale.customerName?.isNotEmpty == true
                                            ? sale.customerName!
                                            : 'Venta general',
                                      ),
                                      subtitle: Text(
                                        '${sale.items.length} artículos • ${DateFormat('dd/MM HH:mm').format(sale.createdAt)}',
                                      ),
                                      trailing: Text(
                                        currency.format(sale.total),
                                      ),
                                    ),
                                  ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
