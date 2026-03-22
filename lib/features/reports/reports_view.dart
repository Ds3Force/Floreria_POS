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

  Future<void> _showCashClosureDialog(BuildContext context) async {
    DateTimeRange range =
        reportRange ??
        DateTimeRange(
          start: DateTime(
            DateTime.now().year,
            DateTime.now().month,
            DateTime.now().day,
          ),
          end: DateTime.now(),
        );
    final note = TextEditingController();
    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text('Generar cierre de caja'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Rango del corte'),
                  subtitle: Text(
                    '${DateFormat('dd/MM/yyyy').format(range.start)} - ${DateFormat('dd/MM/yyyy').format(range.end)}',
                  ),
                  trailing: OutlinedButton(
                    onPressed: () async {
                      final picked = await showDateRangePicker(
                        context: context,
                        firstDate: DateTime(2024),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                        initialDateRange: range,
                      );
                      if (picked != null) setLocal(() => range = picked);
                    },
                    child: const Text('Elegir'),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: note,
                  decoration: buildInput('Nota del corte'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () async {
                await store.createCashClosure(
                  start: range.start,
                  end: range.end.add(const Duration(days: 1)),
                  note: note.text.trim(),
                );
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
              child: const Text('Guardar corte'),
            ),
          ],
        ),
      ),
    );
  }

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
        store.topCustomers(start: start, end: end),
        store.cashSummary(start: start, end: end),
        store.inventoryInsights(),
        store.cashClosures(),
      ]),
      builder: (context, snapshot) {
        final totalSales = snapshot.hasData
            ? (snapshot.data![0] as double)
            : 0.0;
        final salesCount = snapshot.hasData ? (snapshot.data![1] as int) : 0;
        final topItems = snapshot.hasData
            ? (snapshot.data![2] as List<Map<String, Object?>>)
            : <Map<String, Object?>>[];
        final topCustomers = snapshot.hasData
            ? (snapshot.data![3] as List<Map<String, Object?>>)
            : <Map<String, Object?>>[];
        final cashSummary = snapshot.hasData
            ? (snapshot.data![4] as Map<String, Object?>)
            : <String, Object?>{};
        final inventoryInsights = snapshot.hasData
            ? (snapshot.data![5] as Map<String, Object?>)
            : <String, Object?>{};
        final closures = snapshot.hasData
            ? (snapshot.data![6] as List<CashClosure>)
            : <CashClosure>[];
        final avgTicket = salesCount == 0 ? 0.0 : totalSales / salesCount;
        final paymentRows =
            (cashSummary['payments'] as List?)?.cast<Map<String, Object?>>() ??
            <Map<String, Object?>>[];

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
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: store.canCloseCash
                        ? () => _showCashClosureDialog(context)
                        : null,
                    icon: const Icon(Icons.point_of_sale),
                    label: const Text('Cerrar caja'),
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
                              'Top clientes',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 12),
                            if (topCustomers.isEmpty)
                              const Text(
                                'Todavía no hay clientes con ventas registradas.',
                              )
                            else
                              ...topCustomers.map(
                                (c) => ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(
                                    (c['customer_name'] as String?) ??
                                        'Sin nombre',
                                  ),
                                  subtitle: Text(
                                    '${((c['visits'] as num?)?.toInt() ?? 0)} ventas',
                                  ),
                                  trailing: Text(
                                    currency.format(
                                      (c['total_spent'] as num?)?.toDouble() ??
                                          0,
                                    ),
                                  ),
                                ),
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
                              'Caja e inventario',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 12),
                            buildSummaryRow(
                              'Total en caja',
                              currency.format(
                                (cashSummary['grandTotal'] as num?)
                                        ?.toDouble() ??
                                    0,
                              ),
                            ),
                            ...paymentRows.map(
                              (p) => buildSummaryRow(
                                p['payment_method'] as String? ?? 'Pago',
                                currency.format(
                                  (p['total_amount'] as num?)?.toDouble() ?? 0,
                                ),
                              ),
                            ),
                            buildSummaryRow(
                              'Productos en alerta',
                              '${inventoryInsights['lowStock'] ?? 0}',
                            ),
                            buildSummaryRow(
                              'Movimientos por merma',
                              '${inventoryInsights['shrinkCount'] ?? 0}',
                            ),
                            buildSummaryRow(
                              'Unidades perdidas',
                              '${inventoryInsights['shrinkUnits'] ?? 0}',
                              bold: true,
                            ),
                          ],
                        ),
                      ),
                    ),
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
                        'Historial de cortes',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (closures.isEmpty)
                        const Text('Todavía no hay cierres de caja guardados.')
                      else
                        ...closures.map(
                          (c) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              '${DateFormat('dd/MM/yyyy').format(c.startAt)} - ${DateFormat('dd/MM/yyyy').format(c.endAt.subtract(const Duration(seconds: 1)))}',
                            ),
                            subtitle: Text(
                              '${c.salesCount} ventas${c.cashierName?.isNotEmpty == true ? ' • ${c.cashierName}' : ''}${c.note.isNotEmpty ? ' • ${c.note}' : ''}',
                            ),
                            trailing: Text(currency.format(c.totalSales)),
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
