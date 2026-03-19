import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/models.dart';
import '../data/store.dart';
import 'dashboard/dashboard_view.dart';
import 'sales/sales_view.dart';
import 'products/products_view.dart';
import 'orders/orders_view.dart';
import 'customers/customers_view.dart';
import 'reports/reports_view.dart';
import 'widgets/sidebar.dart';
import 'widgets/ui_bits.dart';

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
  String productQuery = '';
  String customerQuery = '';
  String orderQuery = '';
  String productCategoryFilter = 'Todas';
  String orderStatusFilter = 'Todos';
  final quantityController = TextEditingController(text: '1');
  final discountController = TextEditingController(text: '0');
  String paymentMethod = 'Tarjeta';
  DateTimeRange? reportRange;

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
      DashboardView(store: widget.store),
      ProductsView(
        store: widget.store,
        productQuery: productQuery,
        productCategoryFilter: productCategoryFilter,
        onQueryChanged: (value) => setState(() => productQuery = value),
        onCategoryChanged: (value) =>
            setState(() => productCategoryFilter = value),
        onAdd: () => _showProductDialog(),
        onEdit: (product) => _showProductDialog(initial: product),
      ),
      SalesView(
        store: widget.store,
        draft: draft,
        selectedProduct: selectedProduct,
        quantityController: quantityController,
        discountController: discountController,
        paymentMethod: paymentMethod,
        onSelectedProductChanged: (value) =>
            setState(() => selectedProduct = value),
        onPaymentMethodChanged: (value) =>
            setState(() => paymentMethod = value),
        onDraftChanged: () => setState(() {}),
      ),
      OrdersView(
        store: widget.store,
        orderQuery: orderQuery,
        orderStatusFilter: orderStatusFilter,
        onQueryChanged: (value) => setState(() => orderQuery = value),
        onStatusChanged: (value) => setState(() => orderStatusFilter = value),
        onAdd: () => _showOrderDialog(),
        onEdit: (order) => _showOrderDialog(initial: order),
      ),
      CustomersView(
        store: widget.store,
        customerQuery: customerQuery,
        onQueryChanged: (value) => setState(() => customerQuery = value),
        onAdd: () => _showCustomerDialog(),
        onEdit: (customer) => _showCustomerDialog(initial: customer),
      ),
      _inventory(),
      ReportsView(
        store: widget.store,
        reportRange: reportRange,
        onPickRange: () async {
          final picked = await showDateRangePicker(
            context: context,
            firstDate: DateTime(2024),
            lastDate: DateTime.now().add(const Duration(days: 365)),
            initialDateRange: reportRange,
          );
          if (picked != null) setState(() => reportRange = picked);
        },
        onClearRange: () => setState(() => reportRange = null),
      ),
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
                PosSidebar(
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

  Widget _inventory() {
    return buildPageScaffold(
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

  bool _validateText(String value, {int min = 1}) => value.trim().length >= min;
  bool _validateMoney(String value) => (double.tryParse(value) ?? -1) >= 0;
  bool _validateInt(String value, {int min = 0}) =>
      (int.tryParse(value) ?? min - 1) >= min;

  Future<void> _showProductDialog({Product? initial}) async {
    final name = TextEditingController(text: initial?.name ?? '');
    final category = TextEditingController(text: initial?.category ?? '');
    final price = TextEditingController(text: initial?.price.toString() ?? '');
    final stock = TextEditingController(text: initial?.stock.toString() ?? '');
    final minStock = TextEditingController(
      text: initial?.minStock.toString() ?? '5',
    );
    String? error;

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: Text(initial == null ? 'Nuevo producto' : 'Editar producto'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: name, decoration: buildInput('Nombre')),
                const SizedBox(height: 12),
                TextField(
                  controller: category,
                  decoration: buildInput('Categoría'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: price,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: buildInput('Precio'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: stock,
                  keyboardType: TextInputType.number,
                  decoration: buildInput('Stock'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: minStock,
                  keyboardType: TextInputType.number,
                  decoration: buildInput('Stock mínimo'),
                ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      error!,
                      style: const TextStyle(color: Colors.redAccent),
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
                if (!_validateText(name.text, min: 2)) {
                  return setLocal(
                    () => error = 'Ponle un nombre válido al producto.',
                  );
                }
                if (!_validateText(category.text, min: 2)) {
                  return setLocal(
                    () =>
                        error = 'La categoría necesita al menos 2 caracteres.',
                  );
                }
                if (!_validateMoney(price.text)) {
                  return setLocal(
                    () => error = 'El precio debe ser un número válido.',
                  );
                }
                if (!_validateInt(stock.text)) {
                  return setLocal(() => error = 'El stock debe ser 0 o mayor.');
                }
                if (!_validateInt(minStock.text)) {
                  return setLocal(
                    () => error = 'El stock mínimo debe ser 0 o mayor.',
                  );
                }
                final product = Product(
                  id:
                      initial?.id ??
                      'PROD-${DateTime.now().millisecondsSinceEpoch}',
                  name: name.text.trim(),
                  category: category.text.trim(),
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
      ),
    );
  }

  Future<void> _showCustomerDialog({Customer? initial}) async {
    final name = TextEditingController(text: initial?.name ?? '');
    final phone = TextEditingController(text: initial?.phone ?? '');
    final city = TextEditingController(text: initial?.city ?? '');
    String? error;

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: Text(initial == null ? 'Nuevo cliente' : 'Editar cliente'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: name, decoration: buildInput('Nombre')),
                const SizedBox(height: 12),
                TextField(
                  controller: phone,
                  decoration: buildInput('Teléfono'),
                ),
                const SizedBox(height: 12),
                TextField(controller: city, decoration: buildInput('Ciudad')),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      error!,
                      style: const TextStyle(color: Colors.redAccent),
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
                if (!_validateText(name.text, min: 2)) {
                  return setLocal(
                    () => error = 'Ponle un nombre válido al cliente.',
                  );
                }
                if (!_validateText(phone.text, min: 8)) {
                  return setLocal(
                    () => error = 'El teléfono se ve demasiado corto.',
                  );
                }
                if (!_validateText(city.text, min: 2)) {
                  return setLocal(
                    () => error = 'La ciudad necesita al menos 2 caracteres.',
                  );
                }
                final customer = Customer(
                  id:
                      initial?.id ??
                      'CLI-${DateTime.now().millisecondsSinceEpoch}',
                  name: name.text.trim(),
                  phone: phone.text.trim(),
                  city: city.text.trim(),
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
    String? error;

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
                  decoration: buildInput('Cliente'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: description,
                  decoration: buildInput('Descripción'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: total,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: buildInput('Total'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: advance,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: buildInput('Anticipo'),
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
                  decoration: buildInput('Estado'),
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
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      error!,
                      style: const TextStyle(color: Colors.redAccent),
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
                if (!_validateText(description.text, min: 4)) {
                  return setLocal(
                    () => error = 'Describe mejor el arreglo o pedido.',
                  );
                }
                if (!_validateMoney(total.text)) {
                  return setLocal(() => error = 'El total debe ser válido.');
                }
                if (!_validateMoney(advance.text)) {
                  return setLocal(() => error = 'El anticipo debe ser válido.');
                }
                final order = FlowerOrder(
                  id:
                      initial?.id ??
                      'PED-${DateTime.now().millisecondsSinceEpoch}',
                  customer: selectedCustomer.name,
                  deliveryDate: delivery,
                  status: status,
                  description: description.text.trim(),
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
