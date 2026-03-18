import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/models.dart';
import '../data/store.dart';

class PosHomeShell extends StatefulWidget {
  const PosHomeShell({super.key, required this.store});
  final PosStore store;

  @override
  State<PosHomeShell> createState() => _PosHomeShellState();
}

class _PosHomeShellState extends State<PosHomeShell> {
  int selectedIndex = 0;
  late final SalesDraft draft;
  Product? selectedProduct;
  final quantityController = TextEditingController(text: '1');
  final discountController = TextEditingController(text: '0');
  String paymentMethod = 'Tarjeta';

  @override
  void initState() {
    super.initState();
    draft = SalesDraft();
    widget.store.addListener(_refresh);
  }

  @override
  void dispose() {
    widget.store.removeListener(_refresh);
    quantityController.dispose();
    discountController.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final pages = [
      _dashboard(),
      _products(),
      _sales(),
      _orders(),
      _customers(),
      _inventory(),
      _reports(),
    ];

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 1050;
            if (compact) {
              return Column(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: pages[selectedIndex],
                    ),
                  ),
                  NavigationBar(
                    selectedIndex: selectedIndex,
                    onDestinationSelected: (index) =>
                        setState(() => selectedIndex = index),
                    destinations: const [
                      NavigationDestination(
                        icon: Icon(Icons.dashboard_outlined),
                        label: 'Inicio',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.local_florist_outlined),
                        label: 'Productos',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.point_of_sale_outlined),
                        label: 'Ventas',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.assignment_outlined),
                        label: 'Pedidos',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.people_outline),
                        label: 'Clientes',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.inventory_2_outlined),
                        label: 'Stock',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.bar_chart_outlined),
                        label: 'Reportes',
                      ),
                    ],
                  ),
                ],
              );
            }
            return Row(
              children: [
                _Sidebar(
                  selectedIndex: selectedIndex,
                  onSelect: (index) => setState(() => selectedIndex = index),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: pages[selectedIndex],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _dashboard() {
    final currency = NumberFormat.currency(locale: 'es_MX', symbol: r'$');
    final salesToday = widget.store.sales
        .where((sale) {
          final now = DateTime.now();
          return sale.createdAt.year == now.year &&
              sale.createdAt.month == now.month &&
              sale.createdAt.day == now.day;
        })
        .fold<double>(0, (sum, sale) => sum + sale.total);
    final inventoryValue = widget.store.products.fold<double>(
      0,
      (sum, p) => sum + p.price * p.stock,
    );
    final lowStock = widget.store.products
        .where((p) => p.stock <= p.minStock)
        .length;
    return _page(
      'Dashboard',
      'Resumen general del negocio',
      Wrap(
        spacing: 16,
        runSpacing: 16,
        children: [
          _metric(
            'Ventas de hoy',
            currency.format(salesToday),
            Icons.attach_money_rounded,
          ),
          _metric(
            'Pedidos activos',
            widget.store.orders.length.toString(),
            Icons.assignment_turned_in_rounded,
          ),
          _metric(
            'Stock bajo',
            lowStock.toString(),
            Icons.warning_amber_rounded,
          ),
          _metric(
            'Valor inventario',
            currency.format(inventoryValue),
            Icons.payments_outlined,
          ),
          SizedBox(
            width: 520,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Ventas recientes',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (widget.store.sales.isEmpty)
                      const Text('Sin ventas aún.')
                    else
                      ...widget.store.sales
                          .take(5)
                          .map(
                            (sale) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                '${sale.items.length} artículos • ${sale.paymentMethod}',
                              ),
                              subtitle: Text(
                                DateFormat(
                                  'dd/MM/yyyy HH:mm',
                                ).format(sale.createdAt),
                              ),
                              trailing: Text(currency.format(sale.total)),
                            ),
                          ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _products() {
    final currency = NumberFormat.currency(locale: 'es_MX', symbol: r'$');
    return _page(
      'Productos',
      'CRUD completo',
      Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: () => _showProductDialog(),
                  icon: const Icon(Icons.add),
                  label: const Text('Agregar producto'),
                ),
              ),
              const SizedBox(height: 12),
              ...widget.store.products.map(
                (product) => ListTile(
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFFF0E8E3),
                    child: Icon(
                      product.iconData,
                      color: const Color(0xFF835B47),
                    ),
                  ),
                  title: Text(product.name),
                  subtitle: Text(
                    '${product.category} • Stock ${product.stock} • Mín ${product.minStock}',
                  ),
                  trailing: Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(currency.format(product.price)),
                      IconButton(
                        onPressed: () => _showProductDialog(initial: product),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        onPressed: () => widget.store.deleteProduct(product.id),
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

  Widget _sales() {
    final currency = NumberFormat.currency(locale: 'es_MX', symbol: r'$');
    final subtotal = draft.items.fold<double>(
      0,
      (sum, item) => sum + item.total,
    );
    final discount = double.tryParse(discountController.text) ?? 0;
    final total = (subtotal - discount).clamp(0, 9999999);
    return _page(
      'Ventas',
      'Caja e historial reciente',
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
                        DropdownButtonFormField<Product>(
                          initialValue: selectedProduct,
                          items: widget.store.products
                              .map(
                                (p) => DropdownMenuItem(
                                  value: p,
                                  child: Text(
                                    '${p.name} • ${currency.format(p.price)} • Stock ${p.stock}',
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (value) =>
                              setState(() => selectedProduct = value),
                          decoration: _input('Producto'),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: quantityController,
                          keyboardType: TextInputType.number,
                          decoration: _input('Cantidad'),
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
                                    setState(() {});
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
                        if (widget.store.sales.isEmpty)
                          const Text('Sin ventas todavía.')
                        else
                          ...widget.store.sales
                              .take(8)
                              .map(
                                (sale) => ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(
                                    '${sale.items.length} artículos • ${sale.paymentMethod}',
                                  ),
                                  subtitle: Text(
                                    DateFormat(
                                      'dd/MM/yyyy HH:mm',
                                    ).format(sale.createdAt),
                                  ),
                                  trailing: Text(currency.format(sale.total)),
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
            width: vertical ? double.infinity : 340,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Resumen',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (draft.items.isEmpty)
                      const Text('Tu carrito está vacío. Hermoso, pero inútil.')
                    else
                      ...draft.items.asMap().entries.map(
                        (e) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(e.value.name),
                          subtitle: Text(
                            '${e.value.quantity} x ${currency.format(e.value.price)}',
                          ),
                          trailing: IconButton(
                            onPressed: () {
                              draft.removeAt(e.key);
                              setState(() {});
                            },
                            icon: const Icon(Icons.close),
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: discountController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: _input('Descuento'),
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
                          setState(() => paymentMethod = value ?? 'Tarjeta'),
                      decoration: _input('Pago'),
                    ),
                    const SizedBox(height: 16),
                    _summary('Subtotal', currency.format(subtotal)),
                    _summary('Total', currency.format(total), bold: true),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: draft.items.isEmpty
                          ? null
                          : () async {
                              await widget.store.registerSale(
                                items: draft.items,
                                paymentMethod: paymentMethod,
                                discount: discount,
                              );
                              draft.clear();
                              setState(() {});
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

  Widget _orders() {
    final currency = NumberFormat.currency(locale: 'es_MX', symbol: r'$');
    return _page(
      'Pedidos',
      'Gestión de entregas',
      Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: widget.store.customers.isEmpty
                      ? null
                      : () => _showOrderDialog(),
                  icon: const Icon(Icons.add),
                  label: const Text('Nuevo pedido'),
                ),
              ),
              const SizedBox(height: 12),
              ...widget.store.orders.map(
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
                        onPressed: () => _showOrderDialog(initial: order),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        onPressed: () => widget.store.deleteOrder(order.id),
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

  Widget _customers() {
    return _page(
      'Clientes',
      'Directorio editable',
      Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: () => _showCustomerDialog(),
                  icon: const Icon(Icons.add),
                  label: const Text('Agregar cliente'),
                ),
              ),
              const SizedBox(height: 12),
              ...widget.store.customers.map(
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
                        onPressed: () => _showCustomerDialog(initial: customer),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        onPressed: () =>
                            widget.store.deleteCustomer(customer.id),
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

  Widget _inventory() {
    return _page(
      'Inventario',
      'Control visual de existencias',
      Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: widget.store.products
                .map(
                  (product) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                product.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(product.category),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 180,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              minHeight: 10,
                              value: (product.stock / (product.minStock * 3))
                                  .clamp(0, 1),
                              backgroundColor: const Color(0xFFE9E3DD),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 80,
                          child: Text(
                            '${product.stock} pzs',
                            textAlign: TextAlign.end,
                            style: TextStyle(
                              color: product.stock <= product.minStock
                                  ? Colors.redAccent
                                  : Colors.black87,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
        ),
      ),
    );
  }

  Widget _reports() {
    final currency = NumberFormat.currency(locale: 'es_MX', symbol: r'$');
    final totalSales = widget.store.sales.fold<double>(
      0,
      (sum, sale) => sum + sale.total,
    );
    final avgTicket = widget.store.sales.isEmpty
        ? 0.0
        : totalSales / widget.store.sales.length;
    final top = <String, int>{};
    for (final sale in widget.store.sales) {
      for (final item in sale.items) {
        top[item.name] = (top[item.name] ?? 0) + item.quantity;
      }
    }
    final topItems = top.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return _page(
      'Reportes',
      'Resumen rápido de ventas y productos',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              _metric(
                'Ventas registradas',
                widget.store.sales.length.toString(),
                Icons.receipt_long_outlined,
              ),
              _metric(
                'Ingresos totales',
                currency.format(totalSales),
                Icons.savings_outlined,
              ),
              _metric(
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
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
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
                            title: Text(e.key),
                            trailing: Text('${e.value} pzs'),
                          ),
                        ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _page(String title, String subtitle, Widget child) =>
      SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        subtitle,
                        style: const TextStyle(color: Colors.black54),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            child,
          ],
        ),
      );

  Widget _metric(String title, String value, IconData icon) => SizedBox(
    width: 250,
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: const Color(0xFFE7F5EA),
              child: Icon(icon, color: const Color(0xFF35523B)),
            ),
            const SizedBox(height: 16),
            Text(
              value,
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(title, style: const TextStyle(color: Colors.black54)),
          ],
        ),
      ),
    ),
  );
  Widget _summary(String label, String value, {bool bold = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
          ),
        ),
      ],
    ),
  );
  InputDecoration _input(String label) => InputDecoration(
    labelText: label,
    filled: true,
    fillColor: const Color(0xFFF8F4EF),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide.none,
    ),
  );

  Future<void> _showProductDialog({Product? initial}) async {
    final name = TextEditingController(text: initial?.name ?? '');
    final category = TextEditingController(text: initial?.category ?? '');
    final price = TextEditingController(text: initial?.price.toString() ?? '');
    final stock = TextEditingController(text: initial?.stock.toString() ?? '');
    final minStock = TextEditingController(
      text: initial?.minStock.toString() ?? '5',
    );
    await showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(initial == null ? 'Nuevo producto' : 'Editar producto'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: name, decoration: _input('Nombre')),
              const SizedBox(height: 12),
              TextField(controller: category, decoration: _input('Categoría')),
              const SizedBox(height: 12),
              TextField(
                controller: price,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: _input('Precio'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: stock,
                keyboardType: TextInputType.number,
                decoration: _input('Stock'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: minStock,
                keyboardType: TextInputType.number,
                decoration: _input('Stock mínimo'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () async {
              final product = Product(
                id:
                    initial?.id ??
                    'PROD-${DateTime.now().millisecondsSinceEpoch}',
                name: name.text,
                category: category.text,
                price: double.tryParse(price.text) ?? 0,
                stock: int.tryParse(stock.text) ?? 0,
                minStock: int.tryParse(minStock.text) ?? 5,
                iconCodePoint:
                    initial?.iconCodePoint ?? Icons.local_florist.codePoint,
              );
              initial == null
                  ? await widget.store.addProduct(product)
                  : await widget.store.updateProduct(product);
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  Future<void> _showCustomerDialog({Customer? initial}) async {
    final name = TextEditingController(text: initial?.name ?? '');
    final phone = TextEditingController(text: initial?.phone ?? '');
    final city = TextEditingController(text: initial?.city ?? '');
    await showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(initial == null ? 'Nuevo cliente' : 'Editar cliente'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: name, decoration: _input('Nombre')),
              const SizedBox(height: 12),
              TextField(controller: phone, decoration: _input('Teléfono')),
              const SizedBox(height: 12),
              TextField(controller: city, decoration: _input('Ciudad')),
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
              final customer = Customer(
                id:
                    initial?.id ??
                    'CLI-${DateTime.now().millisecondsSinceEpoch}',
                name: name.text,
                phone: phone.text,
                city: city.text,
              );
              initial == null
                  ? await widget.store.addCustomer(customer)
                  : await widget.store.updateCustomer(customer);
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  Future<void> _showOrderDialog({FlowerOrder? initial}) async {
    if (widget.store.customers.isEmpty) return;
    Customer selectedCustomer = widget.store.customers.firstWhere(
      (c) => c.name == initial?.customer,
      orElse: () => widget.store.customers.first,
    );
    final description = TextEditingController(text: initial?.description ?? '');
    final total = TextEditingController(text: initial?.total.toString() ?? '');
    final advance = TextEditingController(
      text: initial?.advancePayment.toString() ?? '',
    );
    DateTime delivery =
        initial?.deliveryDate ?? DateTime.now().add(const Duration(hours: 4));
    String status = initial?.status ?? 'Confirmado';
    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: Text(initial == null ? 'Nuevo pedido' : 'Editar pedido'),
          content: SizedBox(
            width: 460,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<Customer>(
                  initialValue: selectedCustomer,
                  items: widget.store.customers
                      .map(
                        (c) => DropdownMenuItem(value: c, child: Text(c.name)),
                      )
                      .toList(),
                  onChanged: (value) => setLocal(
                    () => selectedCustomer = value ?? selectedCustomer,
                  ),
                  decoration: _input('Cliente'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: description,
                  decoration: _input('Descripción'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: total,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: _input('Total'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: advance,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: _input('Anticipo'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: status,
                  items:
                      const [
                            'Confirmado',
                            'En preparación',
                            'Listo',
                            'Entregado',
                          ]
                          .map(
                            (s) => DropdownMenuItem(value: s, child: Text(s)),
                          )
                          .toList(),
                  onChanged: (value) =>
                      setLocal(() => status = value ?? status),
                  decoration: _input('Estado'),
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Fecha de entrega'),
                  subtitle: Text(
                    DateFormat('dd/MM/yyyy HH:mm').format(delivery),
                  ),
                  trailing: OutlinedButton(
                    onPressed: () async {
                      final date = await showDatePicker(
                        context: context,
                        firstDate: DateTime.now().subtract(
                          const Duration(days: 1),
                        ),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                        initialDate: delivery,
                      );
                      if (date == null || !context.mounted) return;
                      final time = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay.fromDateTime(delivery),
                      );
                      if (time == null) return;
                      setLocal(
                        () => delivery = DateTime(
                          date.year,
                          date.month,
                          date.day,
                          time.hour,
                          time.minute,
                        ),
                      );
                    },
                    child: const Text('Elegir'),
                  ),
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
                final order = FlowerOrder(
                  id:
                      initial?.id ??
                      'PED-${DateTime.now().millisecondsSinceEpoch}',
                  customer: selectedCustomer.name,
                  deliveryDate: delivery,
                  status: status,
                  description: description.text,
                  total: double.tryParse(total.text) ?? 0,
                  advancePayment: double.tryParse(advance.text) ?? 0,
                );
                initial == null
                    ? await widget.store.addOrder(order)
                    : await widget.store.updateOrder(order);
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.selectedIndex, required this.onSelect});
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.dashboard_rounded, 'Dashboard'),
      (Icons.local_florist_rounded, 'Productos'),
      (Icons.point_of_sale_rounded, 'Ventas'),
      (Icons.assignment_rounded, 'Pedidos'),
      (Icons.people_rounded, 'Clientes'),
      (Icons.inventory_2_rounded, 'Inventario'),
      (Icons.bar_chart_rounded, 'Reportes'),
    ];
    return Container(
      width: 260,
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFFCFBF8),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor: Color(0xFFE8F0E8),
              child: Icon(Icons.local_florist, color: Color(0xFF4A6B50)),
            ),
            title: Text(
              'Florería POS',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text('Más ordenada, menos caos'),
          ),
          const SizedBox(height: 20),
          ...List.generate(items.length, (index) {
            final item = items[index];
            final selected = index == selectedIndex;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => onSelect(index),
                child: Ink(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? const Color(0xFF6D9773)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        item.$1,
                        color: selected
                            ? Colors.white
                            : const Color(0xFF53715A),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        item.$2,
                        style: TextStyle(
                          color: selected
                              ? Colors.white
                              : const Color(0xFF314235),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF1E6),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Ya hay reportes y el código dejó de vivir pegado con cinta en main.dart.',
            ),
          ),
        ],
      ),
    );
  }
}
