import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/store.dart';
import '../widgets/ui_bits.dart';

class ReportsView extends StatelessWidget {
  const ReportsView({
    super.key,
    required this.store,
    required this.reportRange,
    required this.onPickRange,
    required this.onClearRange,
  });

  final PosStore store;
  final DateTimeRange? reportRange;
  final Future<void> Function() onPickRange;
  final VoidCallback onClearRange;

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'es_MX', symbol: r'$');
    final start = reportRange?.start;
    final end = reportRange?.end.add(const Duration(days: 1));

    return FutureBuilder<List<Object>>(
      future: Future.wait([
        store.salesTotalForRange(start: start, end: end),
        store.salesCountForRange(start: start, end: end),
        store.topProducts(start: start, end: end),
      ]),
      builder: (context, snapshot) {
        final totalSales = snapshot.hasData
            ? (snapshot.data![0] as double)
            : 0.0;
        final salesCount = snapshot.hasData ? (snapshot.data![1] as int) : 0;
        final topItems = snapshot.hasData
            ? (snapshot.data![2] as List<Map<String, Object?>>)
            : <Map<String, Object?>>[];
        final avgTicket = salesCount == 0 ? 0.0 : totalSales / salesCount;

        return buildPageScaffold(
          'Reportes',
          'Resumen con filtro por fecha',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: onPickRange,
                    icon: const Icon(Icons.date_range_outlined),
                    label: Text(
                      reportRange == null
                          ? 'Filtrar fechas'
                          : '${DateFormat('dd/MM').format(reportRange!.start)} - ${DateFormat('dd/MM').format(reportRange!.end)}',
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (reportRange != null)
                    TextButton(
                      onPressed: onClearRange,
                      child: const Text('Limpiar'),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  buildMetricCard(
                    'Ventas filtradas',
                    salesCount.toString(),
                    Icons.receipt_long_outlined,
                  ),
                  buildMetricCard(
                    'Ingresos totales',
                    currency.format(totalSales),
                    Icons.savings_outlined,
                  ),
                  buildMetricCard(
                    'Ticket promedio',
                    currency.format(avgTicket),
                    Icons.point_of_sale_outlined,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Productos más vendidos',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (topItems.isEmpty)
                        const Text('Todavía no hay ventas para reportar.')
                      else
                        ...topItems
                            .take(8)
                            .map(
                              (e) => ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  (e['name'] as String?) ?? 'Sin nombre',
                                ),
                                trailing: Text(
                                  '${((e['quantity'] as num?)?.toInt() ?? 0)} pzs',
                                ),
                              ),
                            ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
