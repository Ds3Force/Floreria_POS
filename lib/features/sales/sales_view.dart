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
    required this.noteController,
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
    required this.quickRange,
    required this.onQuickRangeChanged,
  });

  final PosStore store;
  final SalesDraft draft;
  final Product? selectedProduct;
  final TextEditingController quantityController;
  final TextEditingController discountController;
  final TextEditingController noteController;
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
  final String quickRange;
  final ValueChanged<String> onQuickRangeChanged;

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'es_MX', symbol: r'$');
    final subtotal = draft.items.fold<double>(
      0,
      (sum, item) => sum + item.total,
    );
    final discount = double.tryParse(discountController.text) ?? 0;
    final total = (subtotal - discount).clamp(0, 9999999);
    const previewReference = 'V-PREVIA';

    final selectedCustomer = draft.customer == null
        ? null
        : store.customers.cast<Customer?>().firstWhere(
            (c) => c?.id == draft.customer?.id,
            orElse: () => null,
          );
    final selectedProductValue = selectedProduct == null
        ? null
        : store.products.cast<Product?>().firstWhere(
            (p) => p?.id == selectedProduct?.id,
            orElse: () => null,
          );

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

    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    final salesToday = store.sales.where((sale) {
      return !sale.createdAt.isBefore(startOfDay) &&
          sale.createdAt.isBefore(endOfDay);
    }).toList();
    final totalToday = salesToday.fold<double>(
      0,
      (sum, sale) => sum + sale.total,
    );

    return buildPageScaffold(
      'Ventas',
      'Caja, historial y ticket exportable',
      LayoutBuilder(
        builder: (context, c) {
          final vertical = c.maxWidth < 1100;

          final left = Expanded(
            child: SingleChildScrollView(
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
                            initialValue: selectedCustomer,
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
                            initialValue: selectedProductValue,
                            items: store.products
                                .map(
                                  (p) => DropdownMenuItem(
                                    value: p,
                                    child: Text(
                                      '${p.name} • ${currency.format(p.price)} • ${p.stock <= 0
                                          ? 'SIN STOCK'
                                          : p.stock <= p.minStock
                                          ? 'STOCK BAJO: ${p.stock}'
                                          : 'Stock ${p.stock}'}',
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
                          TextField(
                            controller: noteController,
                            onChanged: (value) {
                              draft.note = value;
                              onDraftChanged();
                            },
                            decoration: buildInput('Nota de la venta'),
                            maxLines: 2,
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: selectedProductValue == null
                                ? null
                                : () {
                                    final qty =
                                        int.tryParse(quantityController.text) ??
                                        1;
                                    if (qty <= 0) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'La cantidad debe ser mayor a 0.',
                                          ),
                                        ),
                                      );
                                      return;
                                    }
                                    final alreadyInCart = draft.items
                                        .where(
                                          (item) =>
                                              item.productId ==
                                              selectedProductValue.id,
                                        )
                                        .fold<int>(
                                          0,
                                          (sum, item) => sum + item.quantity,
                                        );
                                    final requestedTotal = alreadyInCart + qty;
                                    if (selectedProductValue.stock <= 0) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Sin stock disponible para ${selectedProductValue.name}.',
                                          ),
                                        ),
                                      );
                                      return;
                                    }
                                    if (requestedTotal >
                                        selectedProductValue.stock) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Stock insuficiente para ${selectedProductValue.name}. Disponible: ${selectedProductValue.stock}, en carrito + solicitado: $requestedTotal.',
                                          ),
                                        ),
                                      );
                                      return;
                                    }
                                    draft.addProduct(selectedProductValue, qty);
                                    onDraftChanged();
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
                            'Ventas del día',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 16,
                            runSpacing: 16,
                            children: [
                              buildMetricCard(
                                'Ventas hoy',
                                salesToday.length.toString(),
                                Icons.receipt_long_outlined,
                              ),
                              buildMetricCard(
                                'Total hoy',
                                currency.format(totalToday),
                                Icons.savings_outlined,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (salesToday.isEmpty)
                            const Text('Todavía no hay ventas registradas hoy.')
                          else
                            ...salesToday
                                .take(8)
                                .map(
                                  (sale) => Card(
                                    margin: const EdgeInsets.only(bottom: 10),
                                    color: const Color(0xFFF7F4EF),
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  sale.reference ?? 'Sin folio',
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                              Text(currency.format(sale.total)),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${DateFormat('dd/MM/yyyy HH:mm').format(sale.createdAt)} • ${sale.customerName?.isNotEmpty == true ? sale.customerName! : 'Venta general'} • ${sale.paymentMethod}',
                                          ),
                                          const SizedBox(height: 10),
                                          Wrap(
                                            spacing: 8,
                                            runSpacing: 8,
                                            children: [
                                              OutlinedButton.icon(
                                                onPressed: () =>
                                                    _showTicketDialog(
                                                      context,
                                                      sale,
                                                      currency,
                                                    ),
                                                icon: const Icon(
                                                  Icons.receipt_long_outlined,
                                                ),
                                                label: const Text('Ver ticket'),
                                              ),
                                              OutlinedButton.icon(
                                                onPressed: () async {
                                                  final path = await store
                                                      .exportTicketToFile(
                                                        items: sale.items,
                                                        paymentMethod:
                                                            sale.paymentMethod,
                                                        discount: sale.discount,
                                                        customerName:
                                                            sale.customerName,
                                                        reference:
                                                            sale.reference,
                                                        note: sale.note,
                                                      );
                                                  if (context.mounted) {
                                                    ScaffoldMessenger.of(
                                                      context,
                                                    ).showSnackBar(
                                                      SnackBar(
                                                        content: Text(
                                                          'Ticket TXT: $path',
                                                        ),
                                                      ),
                                                    );
                                                  }
                                                },
                                                icon: const Icon(
                                                  Icons.description_outlined,
                                                ),
                                                label: const Text('TXT'),
                                              ),
                                              OutlinedButton.icon(
                                                onPressed: () async {
                                                  final path = await store
                                                      .exportTicketToPdf(
                                                        items: sale.items,
                                                        paymentMethod:
                                                            sale.paymentMethod,
                                                        discount: sale.discount,
                                                        customerName:
                                                            sale.customerName,
                                                        reference:
                                                            sale.reference,
                                                        note: sale.note,
                                                      );
                                                  if (context.mounted) {
                                                    ScaffoldMessenger.of(
                                                      context,
                                                    ).showSnackBar(
                                                      SnackBar(
                                                        content: Text(
                                                          'Ticket PDF: $path',
                                                        ),
                                                      ),
                                                    );
                                                  }
                                                },
                                                icon: const Icon(
                                                  Icons.picture_as_pdf_outlined,
                                                ),
                                                label: const Text('PDF'),
                                              ),
                                            ],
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
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Historial de ventas',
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
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ChoiceChip(
                                label: const Text('Todo'),
                                selected: quickRange == 'all',
                                onSelected: (_) => onQuickRangeChanged('all'),
                              ),
                              ChoiceChip(
                                label: const Text('Hoy'),
                                selected: quickRange == 'today',
                                onSelected: (_) => onQuickRangeChanged('today'),
                              ),
                              ChoiceChip(
                                label: const Text('Semana'),
                                selected: quickRange == 'week',
                                onSelected: (_) => onQuickRangeChanged('week'),
                              ),
                              ChoiceChip(
                                label: const Text('Mes'),
                                selected: quickRange == 'month',
                                onSelected: (_) => onQuickRangeChanged('month'),
                              ),
                              OutlinedButton.icon(
                                onPressed: onPickSalesDateRange,
                                icon: const Icon(Icons.date_range_outlined),
                                label: Text(
                                  salesDateRange == null
                                      ? 'Rango manual'
                                      : '${DateFormat('dd/MM').format(salesDateRange!.start)} - ${DateFormat('dd/MM').format(salesDateRange!.end)}',
                                ),
                              ),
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
                                .take(20)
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
                                      if (sale.cashierName?.isNotEmpty == true)
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          child: Align(
                                            alignment: Alignment.centerLeft,
                                            child: Text(
                                              'Cajero: ${sale.cashierName!}',
                                            ),
                                          ),
                                        ),
                                      if (sale.note?.isNotEmpty == true)
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          child: Align(
                                            alignment: Alignment.centerLeft,
                                            child: Text(
                                              'Nota: ${sale.note!}',
                                              style: const TextStyle(
                                                fontStyle: FontStyle.italic,
                                              ),
                                            ),
                                          ),
                                        ),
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
                                            const SizedBox(height: 8),
                                            Wrap(
                                              spacing: 8,
                                              runSpacing: 8,
                                              children: [
                                                OutlinedButton.icon(
                                                  onPressed: () =>
                                                      _showTicketDialog(
                                                        context,
                                                        sale,
                                                        currency,
                                                      ),
                                                  icon: const Icon(
                                                    Icons.receipt_long_outlined,
                                                  ),
                                                  label: const Text(
                                                    'Ver ticket',
                                                  ),
                                                ),
                                                OutlinedButton.icon(
                                                  onPressed: () async {
                                                    final path = await store
                                                        .exportTicketToFile(
                                                          items: sale.items,
                                                          paymentMethod: sale
                                                              .paymentMethod,
                                                          discount:
                                                              sale.discount,
                                                          customerName:
                                                              sale.customerName,
                                                          reference:
                                                              sale.reference,
                                                          note: sale.note,
                                                        );
                                                    if (context.mounted) {
                                                      ScaffoldMessenger.of(
                                                        context,
                                                      ).showSnackBar(
                                                        SnackBar(
                                                          content: Text(
                                                            'Ticket TXT: $path',
                                                          ),
                                                        ),
                                                      );
                                                    }
                                                  },
                                                  icon: const Icon(
                                                    Icons.description_outlined,
                                                  ),
                                                  label: const Text(
                                                    'Reimprimir TXT',
                                                  ),
                                                ),
                                                OutlinedButton.icon(
                                                  onPressed: () async {
                                                    final path = await store
                                                        .exportTicketToPdf(
                                                          items: sale.items,
                                                          paymentMethod: sale
                                                              .paymentMethod,
                                                          discount:
                                                              sale.discount,
                                                          customerName:
                                                              sale.customerName,
                                                          reference:
                                                              sale.reference,
                                                          note: sale.note,
                                                        );
                                                    if (context.mounted) {
                                                      ScaffoldMessenger.of(
                                                        context,
                                                      ).showSnackBar(
                                                        SnackBar(
                                                          content: Text(
                                                            'Ticket PDF: $path',
                                                          ),
                                                        ),
                                                      );
                                                    }
                                                  },
                                                  icon: const Icon(
                                                    Icons
                                                        .picture_as_pdf_outlined,
                                                  ),
                                                  label: const Text(
                                                    'Reimprimir PDF',
                                                  ),
                                                ),
                                              ],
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
            ),
          );

          final right = SizedBox(
            width: vertical ? double.infinity : 380,
            child: SingleChildScrollView(
              child: Card(
                color: const Color(0xFFF7F4EF),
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
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 20,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFFE6DED5)),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x12000000),
                              blurRadius: 14,
                              offset: Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Center(
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.receipt_long,
                                    size: 28,
                                    color: Color(0xFF6D9773),
                                  ),
                                  SizedBox(height: 6),
                                  Text(
                                    'FLORERÍA POS',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 16,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text('Vista previa del ticket'),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                            _ticketMeta(
                              'Fecha',
                              DateFormat(
                                'dd/MM/yyyy HH:mm',
                              ).format(DateTime.now()),
                            ),
                            _ticketMeta('Folio', previewReference),
                            if (draft.customer != null)
                              _ticketMeta('Cliente', draft.customer!.name),
                            if (store.activeCashier?.name != null)
                              _ticketMeta('Cajero', store.activeCashier!.name),
                            if (draft.note.trim().isNotEmpty)
                              _ticketMeta('Nota', draft.note.trim()),
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 10),
                              child: Divider(height: 1),
                            ),
                            if (draft.items.isEmpty)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 8),
                                child: Text('Sin artículos'),
                              )
                            else
                              ...draft.items.asMap().entries.map(
                                (e) => Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              e.value.name,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                          IconButton(
                                            onPressed: () {
                                              draft.removeAt(e.key);
                                              onDraftChanged();
                                            },
                                            icon: const Icon(
                                              Icons.close,
                                              size: 16,
                                            ),
                                            visualDensity:
                                                VisualDensity.compact,
                                          ),
                                        ],
                                      ),
                                      Text(
                                        '${e.value.quantity} x ${currency.format(e.value.price)}',
                                        style: const TextStyle(
                                          color: Colors.black54,
                                        ),
                                      ),
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: Text(
                                          currency.format(e.value.total),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 10),
                              child: Divider(height: 1),
                            ),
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
                            _ticketMeta('Pago', paymentMethod),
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
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          FilledButton.icon(
                            onPressed: draft.items.isEmpty
                                ? null
                                : () async {
                                    final path = await store.exportTicketToFile(
                                      items: draft.items,
                                      paymentMethod: paymentMethod,
                                      discount: discount,
                                      customerName: draft.customer?.name,
                                      reference: previewReference,
                                      note: draft.note.trim(),
                                    );
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text('TXT rápido: $path'),
                                        ),
                                      );
                                    }
                                  },
                            icon: const Icon(Icons.description_outlined),
                            label: const Text('TXT rápido'),
                          ),
                          FilledButton.icon(
                            onPressed: draft.items.isEmpty
                                ? null
                                : () async {
                                    final path = await store.exportTicketToPdf(
                                      items: draft.items,
                                      paymentMethod: paymentMethod,
                                      discount: discount,
                                      customerName: draft.customer?.name,
                                      reference: previewReference,
                                      note: draft.note.trim(),
                                    );
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text('PDF rápido: $path'),
                                        ),
                                      );
                                    }
                                  },
                            icon: const Icon(Icons.picture_as_pdf_outlined),
                            label: const Text('PDF rápido'),
                          ),
                          OutlinedButton.icon(
                            onPressed: draft.items.isEmpty
                                ? null
                                : () async {
                                    final path = await store.saveTicketAsText(
                                      items: draft.items,
                                      paymentMethod: paymentMethod,
                                      discount: discount,
                                      customerName: draft.customer?.name,
                                      reference: previewReference,
                                      note: draft.note.trim(),
                                    );
                                    if (context.mounted && path != null) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'TXT guardado en: $path',
                                          ),
                                        ),
                                      );
                                    }
                                  },
                            icon: const Icon(Icons.save_alt_outlined),
                            label: const Text('Guardar TXT como'),
                          ),
                          OutlinedButton.icon(
                            onPressed: draft.items.isEmpty
                                ? null
                                : () async {
                                    final path = await store.saveTicketAsPdf(
                                      items: draft.items,
                                      paymentMethod: paymentMethod,
                                      discount: discount,
                                      customerName: draft.customer?.name,
                                      reference: previewReference,
                                      note: draft.note.trim(),
                                    );
                                    if (context.mounted && path != null) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'PDF guardado en: $path',
                                          ),
                                        ),
                                      );
                                    }
                                  },
                            icon: const Icon(Icons.save_as_outlined),
                            label: const Text('Guardar PDF como'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: draft.items.isEmpty
                            ? null
                            : () async {
                                try {
                                  await store.registerSale(
                                    items: List<CartItem>.from(draft.items),
                                    paymentMethod: paymentMethod,
                                    discount: discount,
                                    customerName: draft.customer?.name,
                                    note: draft.note.trim().isEmpty
                                        ? null
                                        : draft.note.trim(),
                                  );
                                  onSalesQueryChanged('');
                                  noteController.clear();
                                  draft.clear();
                                  onDraftChanged();
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Venta registrada correctamente.',
                                        ),
                                      ),
                                    );
                                  }
                                } on SaleValidationException catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(e.message)),
                                    );
                                  }
                                }
                              },
                        icon: const Icon(Icons.check_circle_outline),
                        label: const Text('Cobrar'),
                      ),
                    ],
                  ),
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

  Widget _ticketMeta(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(color: Colors.black87, fontSize: 13),
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }

  Future<void> _showTicketDialog(
    BuildContext context,
    SaleRecord sale,
    NumberFormat currency,
  ) async {
    await showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(sale.reference ?? 'Ticket'),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _ticketMeta(
                  'Fecha',
                  DateFormat('dd/MM/yyyy HH:mm').format(sale.createdAt),
                ),
                _ticketMeta(
                  'Cliente',
                  sale.customerName?.isNotEmpty == true
                      ? sale.customerName!
                      : 'Venta general',
                ),
                _ticketMeta('Pago', sale.paymentMethod),
                if (sale.cashierName?.isNotEmpty == true)
                  _ticketMeta('Cajero', sale.cashierName!),
                if (sale.note?.isNotEmpty == true)
                  _ticketMeta('Nota', sale.note!),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Divider(height: 1),
                ),
                ...sale.items.map(
                  (item) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(item.name),
                    subtitle: Text(
                      '${item.quantity} x ${currency.format(item.price)}',
                    ),
                    trailing: Text(currency.format(item.total)),
                  ),
                ),
                const SizedBox(height: 8),
                buildSummaryRow('Subtotal', currency.format(sale.subtotal)),
                buildSummaryRow('Descuento', currency.format(sale.discount)),
                buildSummaryRow(
                  'Total',
                  currency.format(sale.total),
                  bold: true,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }
}
