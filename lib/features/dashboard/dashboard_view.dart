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
        final weekTotal = (stats?['salesWeek'] as num?)?.toDouble() ?? 0;
        final monthTotal = (stats?['salesMonth'] as num?)?.toDouble() ?? 0;

        return buildPageScaffold(
          'Dashboard',
          'Resumen general del negocio',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6D9773), Color(0xFF86B08C)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x22000000),
                      blurRadius: 18,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Panorama del día',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            currency.format(cashTotal),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 34,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Caja acumulada del día',
                            style: TextStyle(color: Colors.white),
                          ),
                          const SizedBox(height: 18),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              _heroChip(
                                Icons.receipt_long,
                                '$salesTodayCount ventas hoy',
                              ),
                              _heroChip(
                                Icons.assignment_turned_in,
                                '$activeOrders pedidos activos',
                              ),
                              _heroChip(
                                Icons.warning_amber,
                                '$lowStock con stock bajo',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 20),
                    Container(
                      width: 150,
                      height: 150,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: const Icon(
                        Icons.local_florist_rounded,
                        size: 74,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  _metricCard(
                    'Ventas de hoy',
                    currency.format(salesToday),
                    Icons.attach_money_rounded,
                    const Color(0xFFE8F7EC),
                  ),
                  _metricCard(
                    'Pedidos activos',
                    activeOrders.toString(),
                    Icons.assignment_turned_in_rounded,
                    const Color(0xFFFFF3DE),
                  ),
                  _metricCard(
                    'Stock bajo',
                    lowStock.toString(),
                    Icons.warning_amber_rounded,
                    const Color(0xFFFFE7E3),
                  ),
                  _metricCard(
                    'Inventario',
                    currency.format(inventoryValue),
                    Icons.payments_outlined,
                    const Color(0xFFE8EEFF),
                  ),
                  _metricCard(
                    'Semana',
                    currency.format(weekTotal),
                    Icons.date_range_rounded,
                    const Color(0xFFE7F0FF),
                  ),
                  _metricCard(
                    'Mes',
                    currency.format(monthTotal),
                    Icons.calendar_month_rounded,
                    const Color(0xFFF1E8FF),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Pulso del día',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 14),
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
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Últimas ventas',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 14),
                            if (store.sales.isEmpty)
                              const Text('Todavía no hay ventas registradas.')
                            else
                              ...store.sales
                                  .take(4)
                                  .map(
                                    (sale) => Container(
                                      margin: const EdgeInsets.only(bottom: 10),
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF8F5F1),
                                        borderRadius: BorderRadius.circular(18),
                                      ),
                                      child: Row(
                                        children: [
                                          CircleAvatar(
                                            backgroundColor: const Color(
                                              0xFFE8F0E8,
                                            ),
                                            child: Text(
                                              (sale.customerName?.isNotEmpty ==
                                                      true
                                                  ? sale.customerName![0]
                                                  : 'V'),
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  sale
                                                              .customerName
                                                              ?.isNotEmpty ==
                                                          true
                                                      ? sale.customerName!
                                                      : 'Venta general',
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  '${sale.reference ?? 'Sin folio'} • ${DateFormat('dd/MM HH:mm').format(sale.createdAt)}',
                                                ),
                                              ],
                                            ),
                                          ),
                                          Text(
                                            currency.format(sale.total),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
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

  Widget _metricCard(String title, String value, IconData icon, Color color) {
    return SizedBox(
      width: 250,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: color,
                child: Icon(icon, color: const Color(0xFF35523B)),
              ),
              const SizedBox(height: 16),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(title, style: const TextStyle(color: Colors.black54)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _heroChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 16),
          const SizedBox(width: 8),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
