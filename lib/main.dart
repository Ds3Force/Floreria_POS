import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await PosStore.load();
  runApp(FloreriaPosApp(store: store));
}

class FloreriaPosApp extends StatelessWidget {
  const FloreriaPosApp({super.key, required this.store});

  final PosStore store;

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF6D9773),
      brightness: Brightness.light,
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Florería POS',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: const Color(0xFFF6F1EB),
        textTheme: GoogleFonts.poppinsTextTheme(),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
        ),
      ),
      home: PosShell(store: store),
    );
  }
}

class PosStore extends ChangeNotifier {
  PosStore({
    required this.prefs,
    required this.products,
    required this.customers,
    required this.orders,
    required this.sales,
  });

  static const _productsKey = 'products';
  static const _customersKey = 'customers';
  static const _ordersKey = 'orders';
  static const _salesKey = 'sales';

  final SharedPreferences prefs;
  final List<Product> products;
  final List<Customer> customers;
  final List<FlowerOrder> orders;
  final List<SaleRecord> sales;

  static Future<PosStore> load() async {
    final prefs = await SharedPreferences.getInstance();
    final products = _decodeList(
      prefs.getString(_productsKey),
      Product.fromJson,
      Product.demo,
    );
    final customers = _decodeList(
      prefs.getString(_customersKey),
      Customer.fromJson,
      Customer.demo,
    );
    final orders = _decodeList(
      prefs.getString(_ordersKey),
      FlowerOrder.fromJson,
      FlowerOrder.demo,
    );
    final sales = _decodeList(
      prefs.getString(_salesKey),
      SaleRecord.fromJson,
      <SaleRecord>[],
    );

    return PosStore(
      prefs: prefs,
      products: products,
      customers: customers,
      orders: orders,
      sales: sales,
    );
  }

  static List<T> _decodeList<T>(
    String? raw,
    T Function(Map<String, dynamic>) fromJson,
    List<T> fallback,
  ) {
    if (raw == null || raw.isEmpty) return [...fallback];
    final decoded = (jsonDecode(raw) as List)
        .map((item) => fromJson(Map<String, dynamic>.from(item)))
        .toList();
    return decoded;
  }

  Future<void> _persist() async {
    await prefs.setString(
      _productsKey,
      jsonEncode(products.map((e) => e.toJson()).toList()),
    );
    await prefs.setString(
      _customersKey,
      jsonEncode(customers.map((e) => e.toJson()).toList()),
    );
    await prefs.setString(
      _ordersKey,
      jsonEncode(orders.map((e) => e.toJson()).toList()),
    );
    await prefs.setString(
      _salesKey,
      jsonEncode(sales.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> addProduct(Product product) async {
    products.insert(0, product);
    await _persist();
    notifyListeners();
  }

  Future<void> updateProduct(Product product) async {
    final index = products.indexWhere((item) => item.id == product.id);
    if (index < 0) return;
    products[index] = product;
    await _persist();
    notifyListeners();
  }

  Future<void> deleteProduct(String id) async {
    products.removeWhere((item) => item.id == id);
    await _persist();
    notifyListeners();
  }

  Future<void> addCustomer(Customer customer) async {
    customers.insert(0, customer);
    await _persist();
    notifyListeners();
  }

  Future<void> updateCustomer(Customer customer) async {
    final index = customers.indexWhere((item) => item.id == customer.id);
    if (index < 0) return;
    customers[index] = customer;
    await _persist();
    notifyListeners();
  }

  Future<void> deleteCustomer(String id) async {
    customers.removeWhere((item) => item.id == id);
    await _persist();
    notifyListeners();
  }

  Future<void> addOrder(FlowerOrder order) async {
    orders.insert(0, order);
    await _persist();
    notifyListeners();
  }

  Future<void> updateOrder(FlowerOrder order) async {
    final index = orders.indexWhere((item) => item.id == order.id);
    if (index < 0) return;
    orders[index] = order;
    await _persist();
    notifyListeners();
  }

  Future<void> deleteOrder(String id) async {
    orders.removeWhere((item) => item.id == id);
    await _persist();
    notifyListeners();
  }

  Future<void> registerSale({
    required List<CartItem> items,
    required String paymentMethod,
    required double discount,
  }) async {
    for (final item in items) {
      final index = products.indexWhere((p) => p.id == item.productId);
      if (index >= 0) {
        final current = products[index];
        products[index] = current.copyWith(
          stock: (current.stock - item.quantity).clamp(0, 99999),
        );
      }
    }

    final subtotal = items.fold<double>(0, (sum, item) => sum + item.total);
    sales.insert(
      0,
      SaleRecord(
        id: 'SALE-${DateTime.now().millisecondsSinceEpoch}',
        createdAt: DateTime.now(),
        paymentMethod: paymentMethod,
        discount: discount,
        subtotal: subtotal,
        total: (subtotal - discount).clamp(0, 9999999),
        items: items.map((e) => e.copyWith()).toList(),
      ),
    );

    await _persist();
    notifyListeners();
  }
}

class PosShell extends StatefulWidget {
  const PosShell({super.key, required this.store});

  final PosStore store;

  @override
  State<PosShell> createState() => _PosShellState();
}

class _PosShellState extends State<PosShell> {
  int selectedIndex = 0;
  late final SalesDraft draft;

  @override
  void initState() {
    super.initState();
    draft = SalesDraft();
    widget.store.addListener(_refresh);
  }

  @override
  void dispose() {
    widget.store.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final pages = [
      DashboardPage(store: store),
      ProductsPage(store: store),
      SalesPage(store: store, draft: draft),
      OrdersPage(store: store),
      CustomersPage(store: store),
      InventoryPage(store: store),
    ];

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isCompact = constraints.maxWidth < 960;

            if (isCompact) {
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
}

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key, required this.store});

  final PosStore store;

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'es_MX', symbol: r'$');
    final lowStock = store.products.where((p) => p.stock <= p.minStock).length;
    final totalInventoryValue = store.products.fold<double>(
      0,
      (sum, p) => sum + (p.price * p.stock),
    );
    final salesToday = store.sales
        .where((sale) {
          final now = DateTime.now();
          return sale.createdAt.year == now.year &&
              sale.createdAt.month == now.month &&
              sale.createdAt.day == now.day;
        })
        .fold<double>(0, (sum, sale) => sum + sale.total);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _PageHeader(
            title: 'Dashboard',
            subtitle: 'Resumen del negocio con datos guardados localmente',
            actionLabel: 'Vista general',
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              MetricCard(
                title: 'Ventas de hoy',
                value: currency.format(salesToday),
                icon: Icons.attach_money_rounded,
                color: const Color(0xFFE7F5EA),
              ),
              MetricCard(
                title: 'Pedidos activos',
                value: store.orders.length.toString(),
                icon: Icons.assignment_turned_in_rounded,
                color: const Color(0xFFFFF3DE),
              ),
              MetricCard(
                title: 'Stock bajo',
                value: lowStock.toString(),
                icon: Icons.warning_amber_rounded,
                color: const Color(0xFFFFE7E3),
              ),
              MetricCard(
                title: 'Valor inventario',
                value: currency.format(totalInventoryValue),
                icon: Icons.payments_outlined,
                color: const Color(0xFFE8EEFF),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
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
                        if (store.sales.isEmpty)
                          const Text('Todavía no hay ventas registradas.')
                        else
                          ...store.sales
                              .take(5)
                              .map(
                                (sale) => ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(
                                    '${sale.items.length} productos • ${sale.paymentMethod}',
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
              const SizedBox(width: 16),
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Resumen rápido',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _SummaryRow(
                          label: 'Clientes registrados',
                          value: store.customers.length.toString(),
                        ),
                        _SummaryRow(
                          label: 'Ventas registradas',
                          value: store.sales.length.toString(),
                        ),
                        _SummaryRow(
                          label: 'Producto más escaso',
                          value: _lowestStockLabel([...store.products]),
                        ),
                        const _SummaryRow(
                          label: 'Persistencia',
                          value: 'Local en este dispositivo',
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
  }

  String _lowestStockLabel(List<Product> products) {
    if (products.isEmpty) return 'Sin productos';
    products.sort((a, b) => a.stock.compareTo(b.stock));
    return '${products.first.name} (${products.first.stock})';
  }
}

class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key, required this.store});
  final PosStore store;

  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'es_MX', symbol: r'$');
    final products = widget.store.products.where((product) {
      final q = query.toLowerCase();
      return product.name.toLowerCase().contains(q) ||
          product.category.toLowerCase().contains(q);
    }).toList();

    return _SectionScaffold(
      title: 'Productos',
      subtitle: 'CRUD completo con guardado local',
      actionLabel: 'Agregar producto',
      onAction: () => showDialog(
        context: context,
        builder: (_) => ProductDialog(onSave: widget.store.addProduct),
      ),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              _Toolbar(
                placeholder: 'Buscar producto...',
                onChanged: (value) => setState(() => query = value),
              ),
              const SizedBox(height: 16),
              ...products.map(
                (product) => ListTile(
                  contentPadding: const EdgeInsets.symmetric(vertical: 6),
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFFF0E8E3),
                    child: Icon(
                      product.iconData,
                      color: const Color(0xFF835B47),
                    ),
                  ),
                  title: Text(
                    product.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${product.category} • Stock: ${product.stock} • Mínimo: ${product.minStock}',
                  ),
                  trailing: Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        currency.format(product.price),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      IconButton(
                        tooltip: 'Editar',
                        onPressed: () => showDialog(
                          context: context,
                          builder: (_) => ProductDialog(
                            initial: product,
                            onSave: widget.store.updateProduct,
                          ),
                        ),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        tooltip: 'Eliminar',
                        onPressed: () => _confirmDelete(
                          context,
                          'producto',
                          product.name,
                          () => widget.store.deleteProduct(product.id),
                        ),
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

class SalesPage extends StatefulWidget {
  const SalesPage({super.key, required this.store, required this.draft});
  final PosStore store;
  final SalesDraft draft;

  @override
  State<SalesPage> createState() => _SalesPageState();
}

class _SalesPageState extends State<SalesPage> {
  Product? selectedProduct;
  final quantityController = TextEditingController(text: '1');
  final discountController = TextEditingController(text: '0');
  String paymentMethod = 'Tarjeta';

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'es_MX', symbol: r'$');
    final subtotal = widget.draft.items.fold<double>(
      0,
      (sum, item) => sum + item.total,
    );
    final discount = double.tryParse(discountController.text) ?? 0;
    final total = (subtotal - discount).clamp(0, 9999999);

    return _SectionScaffold(
      title: 'Punto de venta',
      subtitle: 'Venta real con descuento de inventario e historial',
      actionLabel: 'Cobrar',
      onAction: widget.draft.items.isEmpty
          ? null
          : () async {
              await widget.store.registerSale(
                items: widget.draft.items,
                paymentMethod: paymentMethod,
                discount: discount,
              );
              widget.draft.clear();
              setState(() {});
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Venta registrada y stock actualizado.'),
                  ),
                );
              }
            },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final vertical = constraints.maxWidth < 1100;
          final saleBuilder = [
            Expanded(
              child: Column(
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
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
                          const SizedBox(height: 16),
                          DropdownButtonFormField<Product>(
                            initialValue: selectedProduct,
                            items: widget.store.products
                                .map(
                                  (product) => DropdownMenuItem(
                                    value: product,
                                    child: Text(
                                      '${product.name} • ${currency.format(product.price)} • Stock ${product.stock}',
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) =>
                                setState(() => selectedProduct = value),
                            decoration: _inputDecoration('Producto'),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: quantityController,
                            keyboardType: TextInputType.number,
                            decoration: _inputDecoration('Cantidad'),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: selectedProduct == null
                                ? null
                                : () {
                                    final qty =
                                        int.tryParse(quantityController.text) ??
                                        1;
                                    if (qty <= 0) return;
                                    widget.draft.addProduct(
                                      selectedProduct!,
                                      qty,
                                    );
                                    setState(() {});
                                  },
                            icon: const Icon(Icons.add_shopping_cart),
                            label: const Text('Agregar al carrito'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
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
                          if (widget.store.sales.isEmpty)
                            const Text('Sin ventas todavía.')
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
                ],
              ),
            ),
            SizedBox(width: vertical ? 0 : 16, height: vertical ? 16 : 0),
            SizedBox(
              width: vertical ? double.infinity : 340,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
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
                      if (widget.draft.items.isEmpty)
                        const Text(
                          'Tu carrito está vacío. Muy zen, pero no factura.',
                        )
                      else
                        ...widget.draft.items.asMap().entries.map(
                          (entry) => ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text(entry.value.name),
                            subtitle: Text(
                              '${entry.value.quantity} x ${currency.format(entry.value.price)}',
                            ),
                            trailing: IconButton(
                              onPressed: () {
                                widget.draft.removeAt(entry.key);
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
                        decoration: _inputDecoration('Descuento'),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: paymentMethod,
                        decoration: _inputDecoration('Método de pago'),
                        items: const ['Tarjeta', 'Efectivo', 'Transferencia']
                            .map(
                              (method) => DropdownMenuItem(
                                value: method,
                                child: Text(method),
                              ),
                            )
                            .toList(),
                        onChanged: (value) =>
                            setState(() => paymentMethod = value ?? 'Tarjeta'),
                      ),
                      const SizedBox(height: 16),
                      _SummaryRow(
                        label: 'Subtotal',
                        value: currency.format(subtotal),
                      ),
                      _SummaryRow(
                        label: 'Total',
                        value: currency.format(total),
                        emphasized: true,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ];

          return vertical
              ? Column(children: saleBuilder)
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: saleBuilder,
                );
        },
      ),
    );
  }
}

class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key, required this.store});
  final PosStore store;

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'es_MX', symbol: r'$');
    return _SectionScaffold(
      title: 'Pedidos',
      subtitle: 'Pedidos persistentes con anticipo y fecha de entrega',
      actionLabel: 'Nuevo pedido',
      onAction: store.customers.isEmpty
          ? null
          : () => showDialog(
              context: context,
              builder: (_) => OrderDialog(
                customers: store.customers,
                onSave: store.addOrder,
              ),
            ),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: store.orders.isEmpty
              ? const Text('Sin pedidos todavía.')
              : Column(
                  children: store.orders
                      .map(
                        (order) => Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFAF8F5),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${order.id} • ${order.customer}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(order.description),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Entrega: ${DateFormat('dd/MM/yyyy HH:mm').format(order.deliveryDate)}',
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Chip(label: Text(order.status)),
                                  Text(
                                    'Anticipo: ${currency.format(order.advancePayment)}',
                                  ),
                                  Text(
                                    'Total: ${currency.format(order.total)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        onPressed: () => showDialog(
                                          context: context,
                                          builder: (_) => OrderDialog(
                                            customers: store.customers,
                                            initial: order,
                                            onSave: store.updateOrder,
                                          ),
                                        ),
                                        icon: const Icon(Icons.edit_outlined),
                                      ),
                                      IconButton(
                                        onPressed: () => _confirmDelete(
                                          context,
                                          'pedido',
                                          order.id,
                                          () => store.deleteOrder(order.id),
                                        ),
                                        icon: const Icon(Icons.delete_outline),
                                      ),
                                    ],
                                  ),
                                ],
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
}

class CustomersPage extends StatefulWidget {
  const CustomersPage({super.key, required this.store});
  final PosStore store;

  @override
  State<CustomersPage> createState() => _CustomersPageState();
}

class _CustomersPageState extends State<CustomersPage> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final customers = widget.store.customers.where((customer) {
      final q = query.toLowerCase();
      return customer.name.toLowerCase().contains(q) ||
          customer.city.toLowerCase().contains(q) ||
          customer.phone.contains(q);
    }).toList();

    return _SectionScaffold(
      title: 'Clientes',
      subtitle: 'Directorio con guardado local',
      actionLabel: 'Agregar cliente',
      onAction: () => showDialog(
        context: context,
        builder: (_) => CustomerDialog(onSave: widget.store.addCustomer),
      ),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              _Toolbar(
                placeholder: 'Buscar cliente...',
                onChanged: (value) => setState(() => query = value),
              ),
              const SizedBox(height: 16),
              ...customers.map(
                (customer) => ListTile(
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFFE7F0EA),
                    child: Text(customer.name.characters.first),
                  ),
                  title: Text(
                    customer.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text('${customer.phone} • ${customer.city}'),
                  trailing: Wrap(
                    spacing: 4,
                    children: [
                      IconButton(
                        onPressed: () => showDialog(
                          context: context,
                          builder: (_) => CustomerDialog(
                            initial: customer,
                            onSave: widget.store.updateCustomer,
                          ),
                        ),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        onPressed: () => _confirmDelete(
                          context,
                          'cliente',
                          customer.name,
                          () => widget.store.deleteCustomer(customer.id),
                        ),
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

class InventoryPage extends StatelessWidget {
  const InventoryPage({super.key, required this.store});
  final PosStore store;

  @override
  Widget build(BuildContext context) {
    return _SectionScaffold(
      title: 'Inventario',
      subtitle: 'Control visual basado en stock real',
      actionLabel: 'Ver alerta',
      onAction: () {},
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: store.products
                .map(
                  (product) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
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
                          width: 84,
                          child: Text(
                            '${product.stock} pzs',
                            textAlign: TextAlign.end,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: product.stock <= product.minStock
                                  ? Colors.redAccent
                                  : Colors.black87,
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
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F0E8),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.local_florist,
                  color: Color(0xFF4A6B50),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Florería POS',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text('Ahora sí guarda datos y deja editar'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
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
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tip del día',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 6),
                Text(
                  'Ya puedes registrar, editar y borrar datos sin que se evaporen al cerrar.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionScaffold extends StatelessWidget {
  const _SectionScaffold({
    required this.title,
    required this.subtitle,
    required this.child,
    this.actionLabel = 'Agregar',
    this.onAction,
  });
  final String title;
  final String subtitle;
  final Widget child;
  final String actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PageHeader(
            title: title,
            subtitle: subtitle,
            actionLabel: actionLabel,
            onAction: onAction,
          ),
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }
}

class _PageHeader extends StatelessWidget {
  const _PageHeader({
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    this.onAction,
  });
  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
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
              Text(subtitle, style: const TextStyle(color: Colors.black54)),
            ],
          ),
        ),
        FilledButton.icon(
          onPressed: onAction,
          icon: const Icon(Icons.add),
          label: Text(actionLabel),
        ),
      ],
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({required this.placeholder, required this.onChanged});
  final String placeholder;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: placeholder,
        prefixIcon: const Icon(Icons.search),
        filled: true,
        fillColor: const Color(0xFFF8F4EF),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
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
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.emphasized = false,
  });
  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: emphasized ? 18 : 14,
      fontWeight: emphasized ? FontWeight.w800 : FontWeight.w500,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Text(label, style: style),
          const Spacer(),
          Text(value, style: style),
        ],
      ),
    );
  }
}

InputDecoration _inputDecoration(String label) => InputDecoration(
  labelText: label,
  filled: true,
  fillColor: const Color(0xFFF8F4EF),
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(18),
    borderSide: BorderSide.none,
  ),
);

Future<void> _confirmDelete(
  BuildContext context,
  String type,
  String name,
  Future<void> Function() onConfirm,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text('Confirmar eliminación'),
      content: Text('¿Eliminar $type "$name"?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Eliminar'),
        ),
      ],
    ),
  );

  if (confirmed == true) {
    await onConfirm();
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('$type eliminado.')));
    }
  }
}

class ProductDialog extends StatefulWidget {
  const ProductDialog({super.key, this.initial, required this.onSave});
  final Product? initial;
  final Future<void> Function(Product product) onSave;

  @override
  State<ProductDialog> createState() => _ProductDialogState();
}

class _ProductDialogState extends State<ProductDialog> {
  late final TextEditingController name;
  late final TextEditingController category;
  late final TextEditingController price;
  late final TextEditingController stock;
  late final TextEditingController minStock;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    name = TextEditingController(text: initial?.name ?? '');
    category = TextEditingController(text: initial?.category ?? '');
    price = TextEditingController(text: initial?.price.toString() ?? '');
    stock = TextEditingController(text: initial?.stock.toString() ?? '');
    minStock = TextEditingController(text: initial?.minStock.toString() ?? '5');
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.initial == null ? 'Nuevo producto' : 'Editar producto',
      ),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: name, decoration: _inputDecoration('Nombre')),
            const SizedBox(height: 12),
            TextField(
              controller: category,
              decoration: _inputDecoration('Categoría'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: price,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: _inputDecoration('Precio'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: stock,
              keyboardType: TextInputType.number,
              decoration: _inputDecoration('Stock inicial'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: minStock,
              keyboardType: TextInputType.number,
              decoration: _inputDecoration('Stock mínimo'),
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
            await widget.onSave(
              Product(
                id:
                    widget.initial?.id ??
                    'PROD-${DateTime.now().millisecondsSinceEpoch}',
                name: name.text,
                category: category.text,
                price: double.tryParse(price.text) ?? 0,
                stock: int.tryParse(stock.text) ?? 0,
                minStock: int.tryParse(minStock.text) ?? 5,
                iconCodePoint:
                    widget.initial?.iconCodePoint ??
                    Icons.local_florist.codePoint,
              ),
            );
            if (context.mounted) Navigator.pop(context);
          },
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

class CustomerDialog extends StatefulWidget {
  const CustomerDialog({super.key, this.initial, required this.onSave});
  final Customer? initial;
  final Future<void> Function(Customer customer) onSave;

  @override
  State<CustomerDialog> createState() => _CustomerDialogState();
}

class _CustomerDialogState extends State<CustomerDialog> {
  late final TextEditingController name;
  late final TextEditingController phone;
  late final TextEditingController city;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    name = TextEditingController(text: initial?.name ?? '');
    phone = TextEditingController(text: initial?.phone ?? '');
    city = TextEditingController(text: initial?.city ?? '');
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.initial == null ? 'Nuevo cliente' : 'Editar cliente'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: name, decoration: _inputDecoration('Nombre')),
            const SizedBox(height: 12),
            TextField(
              controller: phone,
              decoration: _inputDecoration('Teléfono'),
            ),
            const SizedBox(height: 12),
            TextField(controller: city, decoration: _inputDecoration('Ciudad')),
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
            await widget.onSave(
              Customer(
                id:
                    widget.initial?.id ??
                    'CLI-${DateTime.now().millisecondsSinceEpoch}',
                name: name.text,
                phone: phone.text,
                city: city.text,
              ),
            );
            if (context.mounted) Navigator.pop(context);
          },
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

class OrderDialog extends StatefulWidget {
  const OrderDialog({
    super.key,
    required this.customers,
    this.initial,
    required this.onSave,
  });
  final List<Customer> customers;
  final FlowerOrder? initial;
  final Future<void> Function(FlowerOrder order) onSave;

  @override
  State<OrderDialog> createState() => _OrderDialogState();
}

class _OrderDialogState extends State<OrderDialog> {
  Customer? customer;
  late final TextEditingController description;
  late final TextEditingController total;
  late final TextEditingController advance;
  late DateTime delivery;
  late String status;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    customer = widget.customers.firstWhere(
      (c) => c.name == initial?.customer,
      orElse: () => widget.customers.first,
    );
    description = TextEditingController(text: initial?.description ?? '');
    total = TextEditingController(text: initial?.total.toString() ?? '');
    advance = TextEditingController(
      text: initial?.advancePayment.toString() ?? '',
    );
    delivery =
        initial?.deliveryDate ?? DateTime.now().add(const Duration(hours: 4));
    status = initial?.status ?? 'Confirmado';
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.initial == null ? 'Nuevo pedido' : 'Editar pedido'),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<Customer>(
              initialValue: customer,
              items: widget.customers
                  .map((c) => DropdownMenuItem(value: c, child: Text(c.name)))
                  .toList(),
              onChanged: (value) => setState(() => customer = value),
              decoration: _inputDecoration('Cliente'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: description,
              decoration: _inputDecoration('Descripción del arreglo'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: total,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: _inputDecoration('Total'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: advance,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: _inputDecoration('Anticipo'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: status,
              items: const [
                'Confirmado',
                'En preparación',
                'Listo',
                'Entregado',
              ].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (value) =>
                  setState(() => status = value ?? 'Confirmado'),
              decoration: _inputDecoration('Estado'),
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Fecha de entrega'),
              subtitle: Text(DateFormat('dd/MM/yyyy HH:mm').format(delivery)),
              trailing: OutlinedButton(
                onPressed: () async {
                  final date = await showDatePicker(
                    context: context,
                    firstDate: DateTime.now().subtract(const Duration(days: 1)),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                    initialDate: delivery,
                  );
                  if (date == null || !context.mounted) return;
                  final time = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay.fromDateTime(delivery),
                  );
                  if (time == null) return;
                  setState(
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
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: customer == null
              ? null
              : () async {
                  await widget.onSave(
                    FlowerOrder(
                      id:
                          widget.initial?.id ??
                          'PED-${DateTime.now().millisecondsSinceEpoch}',
                      customer: customer!.name,
                      deliveryDate: delivery,
                      status: status,
                      description: description.text,
                      total: double.tryParse(total.text) ?? 0,
                      advancePayment: double.tryParse(advance.text) ?? 0,
                    ),
                  );
                  if (context.mounted) Navigator.pop(context);
                },
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

class SalesDraft {
  final List<CartItem> items = [];

  void addProduct(Product product, int quantity) {
    final index = items.indexWhere((item) => item.productId == product.id);
    if (index >= 0) {
      final current = items[index];
      items[index] = current.copyWith(quantity: current.quantity + quantity);
    } else {
      items.add(
        CartItem(
          productId: product.id,
          name: product.name,
          quantity: quantity,
          price: product.price,
        ),
      );
    }
  }

  void removeAt(int index) {
    if (index < 0 || index >= items.length) return;
    items.removeAt(index);
  }

  void clear() => items.clear();
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.stock,
    required this.minStock,
    required this.iconCodePoint,
  });
  final String id;
  final String name;
  final String category;
  final double price;
  final int stock;
  final int minStock;
  final int iconCodePoint;

  IconData get iconData => IconData(iconCodePoint, fontFamily: 'MaterialIcons');

  Product copyWith({
    String? id,
    String? name,
    String? category,
    double? price,
    int? stock,
    int? minStock,
    int? iconCodePoint,
  }) => Product(
    id: id ?? this.id,
    name: name ?? this.name,
    category: category ?? this.category,
    price: price ?? this.price,
    stock: stock ?? this.stock,
    minStock: minStock ?? this.minStock,
    iconCodePoint: iconCodePoint ?? this.iconCodePoint,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'category': category,
    'price': price,
    'stock': stock,
    'minStock': minStock,
    'iconCodePoint': iconCodePoint,
  };

  factory Product.fromJson(Map<String, dynamic> json) => Product(
    id: json['id'],
    name: json['name'],
    category: json['category'],
    price: (json['price'] as num).toDouble(),
    stock: json['stock'],
    minStock: json['minStock'] ?? 5,
    iconCodePoint: json['iconCodePoint'] ?? Icons.local_florist.codePoint,
  );

  static List<Product> demo = [
    Product(
      id: 'P1',
      name: 'Rosas rojas',
      category: 'Ramos',
      price: 350,
      stock: 12,
      minStock: 5,
      iconCodePoint: Icons.local_florist.codePoint,
    ),
    Product(
      id: 'P2',
      name: 'Tulipanes pastel',
      category: 'Temporada',
      price: 420,
      stock: 8,
      minStock: 4,
      iconCodePoint: Icons.filter_vintage.codePoint,
    ),
    Product(
      id: 'P3',
      name: 'Orquídea blanca',
      category: 'Maceta',
      price: 560,
      stock: 4,
      minStock: 3,
      iconCodePoint: Icons.spa.codePoint,
    ),
  ];
}

class Customer {
  const Customer({
    required this.id,
    required this.name,
    required this.phone,
    required this.city,
  });
  final String id;
  final String name;
  final String phone;
  final String city;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'phone': phone,
    'city': city,
  };

  factory Customer.fromJson(Map<String, dynamic> json) => Customer(
    id: json['id'],
    name: json['name'],
    phone: json['phone'],
    city: json['city'],
  );

  static List<Customer> demo = [
    const Customer(
      id: 'C1',
      name: 'Mariana López',
      phone: '8112345678',
      city: 'San Pedro',
    ),
    const Customer(
      id: 'C2',
      name: 'Carlos Pérez',
      phone: '8119876543',
      city: 'Monterrey',
    ),
  ];
}

class FlowerOrder {
  const FlowerOrder({
    required this.id,
    required this.customer,
    required this.deliveryDate,
    required this.status,
    required this.description,
    required this.total,
    required this.advancePayment,
  });
  final String id;
  final String customer;
  final DateTime deliveryDate;
  final String status;
  final String description;
  final double total;
  final double advancePayment;

  Map<String, dynamic> toJson() => {
    'id': id,
    'customer': customer,
    'deliveryDate': deliveryDate.toIso8601String(),
    'status': status,
    'description': description,
    'total': total,
    'advancePayment': advancePayment,
  };

  factory FlowerOrder.fromJson(Map<String, dynamic> json) => FlowerOrder(
    id: json['id'],
    customer: json['customer'],
    deliveryDate: DateTime.parse(json['deliveryDate']),
    status: json['status'],
    description: json['description'],
    total: (json['total'] as num).toDouble(),
    advancePayment: (json['advancePayment'] as num).toDouble(),
  );

  static List<FlowerOrder> demo = [
    FlowerOrder(
      id: 'PED-1042',
      customer: 'Mariana López',
      deliveryDate: DateTime.now().add(const Duration(hours: 3)),
      status: 'En preparación',
      description: 'Bouquet romántico con rosas y lillies',
      total: 850,
      advancePayment: 400,
    ),
  ];
}

class CartItem {
  const CartItem({
    required this.productId,
    required this.name,
    required this.quantity,
    required this.price,
  });
  final String productId;
  final String name;
  final int quantity;
  final double price;

  CartItem copyWith({
    String? productId,
    String? name,
    int? quantity,
    double? price,
  }) => CartItem(
    productId: productId ?? this.productId,
    name: name ?? this.name,
    quantity: quantity ?? this.quantity,
    price: price ?? this.price,
  );

  Map<String, dynamic> toJson() => {
    'productId': productId,
    'name': name,
    'quantity': quantity,
    'price': price,
  };

  factory CartItem.fromJson(Map<String, dynamic> json) => CartItem(
    productId: json['productId'],
    name: json['name'],
    quantity: json['quantity'],
    price: (json['price'] as num).toDouble(),
  );

  double get total => quantity * price;
}

class SaleRecord {
  const SaleRecord({
    required this.id,
    required this.createdAt,
    required this.paymentMethod,
    required this.discount,
    required this.subtotal,
    required this.total,
    required this.items,
  });

  final String id;
  final DateTime createdAt;
  final String paymentMethod;
  final double discount;
  final double subtotal;
  final double total;
  final List<CartItem> items;

  Map<String, dynamic> toJson() => {
    'id': id,
    'createdAt': createdAt.toIso8601String(),
    'paymentMethod': paymentMethod,
    'discount': discount,
    'subtotal': subtotal,
    'total': total,
    'items': items.map((e) => e.toJson()).toList(),
  };

  factory SaleRecord.fromJson(Map<String, dynamic> json) => SaleRecord(
    id: json['id'],
    createdAt: DateTime.parse(json['createdAt']),
    paymentMethod: json['paymentMethod'],
    discount: (json['discount'] as num).toDouble(),
    subtotal: (json['subtotal'] as num).toDouble(),
    total: (json['total'] as num).toDouble(),
    items: (json['items'] as List)
        .map((item) => CartItem.fromJson(Map<String, dynamic>.from(item)))
        .toList(),
  );
}
