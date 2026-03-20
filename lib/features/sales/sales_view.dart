import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../widgets/ui_bits.dart';

class SalesView extends StatelessWidget {
  const SalesView({
    super.key,
    required this.store,
    required this.draft,
    required this.selectedProduct,
    required this.quantityController,
    required this.discountController,
    required this.paymentMethod,
    required this.onSelectedProductChanged,
    required this.onPaymentMethodChanged,
    required this.onDraftChanged,
    required this.salesQuery,
    required this.salesPaymentFilter,
    required this.salesDateRange,
    required this.onSalesQueryChanged,
    required this.onSalesPaymentFilterChanged,
    required this.onPickSalesDateRange,
    required this.onClearSalesDateRange,
  });

  final PosStore store;
  final SalesDraft draft;
  final Product? selectedProduct;
  final TextEditingController quantityController;
  final TextEditingController discountController;
  final String paymentMethod;
  final ValueChanged<Product?> onSelectedProductChanged;
  final ValueChanged<String> onPaymentMethodChanged;
  final VoidCallback onDraftChanged;
  final String salesQuery;
  final String salesPaymentFilter;
  final DateTimeRange? salesDateRange;
  final ValueChanged<String> onSalesQueryChanged;
  final ValueChanged<String> onSalesPaymentFilterChanged;
  final Future<void> Function() onPickSalesDateRange;
  final VoidCallback onClearSalesDateRange;

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'es_MX', symbol: r'$');
    final subtotal = draft.items.fold<double>(
      0,
      (sum, item) => sum + item.total,
    );
    final discount = double.tryParse(discountController.text) ?? 0;
    final total = (subtotal - discount).clamp(0, 9999999);
    final history = store.sales.where((sale) {
      final q = salesQuery.trim().toLowerCase();
      final matchesQuery =
          q.isEmpty ||
          (sale.customerName ?? '').toLowerCase().contains(q) ||
          sale.paymentMethod.toLowerCase().contains(q) ||
          (sale.reference ?? '').toLowerCase().contains(q) ||
          sale.items.any((i) => i.name.toLowerCase().contains(q));
      final matchesPayment =
          salesPaymentFilter == 'Todos' ||
          sale.paymentMethod == salesPaymentFilter;
      final matchesDate =
          salesDateRange == null ||
          (!sale.createdAt.isBefore(salesDateRange!.start) &&
              !sale.createdAt.isAfter(
                salesDateRange!.end.add(const Duration(days: 1)),
              ));
      return matchesQuery && matchesPayment && matchesDate;
    }).toList();

    return buildPageScaffold(
      'Ventas',
      'Caja, historial y ticket exportable',
      LayoutBuilder(
        builder: (context, c) {
          final vertical = c.maxWidth < 1100;
          final left = Expanded(
            child: Column(
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Agregar al carrito',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<Customer?>(
                          initialValue: draft.customer,
                          items: [
                            const DropdownMenuItem<Customer?>(
                              value: null,
                              child: Text('Venta sin cliente'),
                            ),
                            ...store.customers.map(
                              (c) => DropdownMenuItem<Customer?>(
                                value: c,
                                child: Text(c.name),
                              ),
                            ),
                          ],
                          onChanged: (value) {
                            draft.customer = value;
                            onDraftChanged();
                          },
                          decoration: buildInput('Cliente'),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<Product>(
                          initialValue: selectedProduct,
                          items: store.products
                              .map(
                                (p) => DropdownMenuItem(
                                  value: p,
                                  child: Text(
                                    '${p.name} • ${currency.format(p.price)} • Stock ${p.stock}',
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: onSelectedProductChanged,
                          decoration: buildInput('Producto'),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: quantityController,
                          keyboardType: TextInputType.number,
                          decoration: buildInput('Cantidad'),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: selectedProduct == null
                              ? null
                              : () {
                                  final qty =
                                      int.tryParse(quantityController.text) ??
                                      1;
                                  if (qty > 0) {
                                    draft.addProduct(selectedProduct!, qty);
                                    onDraftChanged();
                                  }
                                },
                          icon: const Icon(Icons.add_shopping_cart),
                          label: const Text('Agregar'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Historial',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                onChanged: onSalesQueryChanged,
                                decoration: buildInput(
                                  'Buscar folio, cliente, pago o producto',
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            SizedBox(
                              width: 190,
                              child: DropdownButtonFormField<String>(
                                initialValue: salesPaymentFilter,
                                items:
                                    const [
                                          'Todos',
                                          'Tarjeta',
                                          'Efectivo',
                                          'Transferencia',
                                        ]
                                        .map(
                                          (m) => DropdownMenuItem(
                                            value: m,
                                            child: Text(m),
                                          ),
                                        )
                                        .toList(),
                                onChanged: (value) =>
                                    onSalesPaymentFilterChanged(
                                      value ?? 'Todos',
                                    ),
                                decoration: buildInput('Pago'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            OutlinedButton.icon(
                              onPressed: onPickSalesDateRange,
                              icon: const Icon(Icons.date_range_outlined),
                              label: Text(
                                salesDateRange == null
                                    ? 'Filtrar fechas'
                                    : '${DateFormat('dd/MM').format(salesDateRange!.start)} - ${DateFormat('dd/MM').format(salesDateRange!.end)}',
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (salesDateRange != null)
                              TextButton(
                                onPressed: onClearSalesDateRange,
                                child: const Text('Limpiar'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (history.isEmpty)
                          const Text('Sin ventas que coincidan.')
                        else
                          ...history
                              .take(10)
                              .map(
                                (sale) => ExpansionTile(
                                  tilePadding: EdgeInsets.zero,
                                  childrenPadding: const EdgeInsets.only(
                                    bottom: 8,
                                  ),
                                  title: Text(
                                    '${sale.reference ?? 'Sin folio'} • ${sale.customerName?.isNotEmpty == true ? sale.customerName! : 'Venta general'} • ${sale.paymentMethod}',
                                  ),
                                  subtitle: Text(
                                    DateFormat(
                                      'dd/MM/yyyy HH:mm',
                                    ).format(sale.createdAt),
                                  ),
                                  trailing: Text(currency.format(sale.total)),
                                  children: [
                                    ...sale.items.map(
                                      (item) => ListTile(
                                        dense: true,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              horizontal: 8,
                                            ),
                                        title: Text(item.name),
                                        subtitle: Text(
                                          '${item.quantity} x ${currency.format(item.price)}',
                                        ),
                                        trailing: Text(
                                          currency.format(item.total),
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      child: Column(
                                        children: [
                                          buildSummaryRow(
                                            'Subtotal',
                                            currency.format(sale.subtotal),
                                          ),
                                          buildSummaryRow(
                                            'Descuento',
                                            currency.format(sale.discount),
                                          ),
                                          buildSummaryRow(
                                            'Total',
                                            currency.format(sale.total),
                                            bold: true,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );

          final right = SizedBox(
            width: vertical ? double.infinity : 360,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Resumen / ticket',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAF8F5),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFE8DED4)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Center(
                            child: Text(
                              'FLORERÍA POS',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            DateFormat(
                              'dd/MM/yyyy HH:mm',
                            ).format(DateTime.now()),
                          ),
                          Text('Folio previo: PENDIENTE'),
                          if (draft.customer != null) ...[
                            const SizedBox(height: 4),
                            Text('Cliente: ${draft.customer!.name}'),
                          ],
                          const Divider(),
                          if (draft.items.isEmpty)
                            const Text('Sin artículos')
                          else
                            ...draft.items.asMap().entries.map(
                              (e) => Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${e.value.name} x${e.value.quantity}',
                                      ),
                                    ),
                                    Text(currency.format(e.value.total)),
                                    IconButton(
                                      onPressed: () {
                                        draft.removeAt(e.key);
                                        onDraftChanged();
                                      },
                                      icon: const Icon(Icons.close, size: 16),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          const Divider(),
                          buildSummaryRow(
                            'Subtotal',
                            currency.format(subtotal),
                          ),
                          buildSummaryRow(
                            'Descuento',
                            currency.format(discount),
                          ),
                          buildSummaryRow(
                            'Total',
                            currency.format(total),
                            bold: true,
                          ),
                          const SizedBox(height: 8),
                          Text('Pago: $paymentMethod'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: discountController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: buildInput('Descuento'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: paymentMethod,
                      items: const ['Tarjeta', 'Efectivo', 'Transferencia']
                          .map(
                            (m) => DropdownMenuItem(value: m, child: Text(m)),
                          )
                          .toList(),
                      onChanged: (value) =>
                          onPaymentMethodChanged(value ?? 'Tarjeta'),
                      decoration: buildInput('Pago'),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: draft.items.isEmpty
                                ? null
                                : () async {
                                    final reference =
                                        'PENDIENTE-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
                                    final path = await store.exportTicketToFile(
                                      items: draft.items,
                                      paymentMethod: paymentMethod,
                                      discount: discount,
                                      customerName: draft.customer?.name,
                                      reference: reference,
                                    );
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Ticket exportado: $path',
                                          ),
                                        ),
                                      );
                                    }
                                  },
                            icon: const Icon(Icons.download_outlined),
                            label: const Text('Exportar ticket'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: draft.items.isEmpty
                          ? null
                          : () async {
                              await store.registerSale(
                                items: draft.items,
                                paymentMethod: paymentMethod,
                                discount: discount,
                                customerName: draft.customer?.name,
                              );
                              onSalesQueryChanged('');
                              draft.clear();
                              onDraftChanged();
                            },
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('Cobrar'),
                    ),
                  ],
                ),
              ),
            ),
          );

          return vertical
              ? Column(children: [left, const SizedBox(height: 16), right])
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [left, const SizedBox(width: 16), right],
                );
        },
      ),
    );
  }
}
