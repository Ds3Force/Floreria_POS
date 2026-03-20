import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/store.dart';
import 'customers/customers_view.dart';
import 'dashboard/dashboard_view.dart';
import 'dialogs/customer_dialog.dart';
import 'dialogs/order_dialog.dart';
import 'dialogs/product_dialog.dart';
import 'inventory/inventory_view.dart';
import 'orders/orders_view.dart';
import 'products/products_view.dart';
import 'reports/reports_view.dart';
import 'sales/sales_view.dart';
import 'widgets/sidebar.dart';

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
  String salesQuery = '';
  String salesPaymentFilter = 'Todos';
  DateTimeRange? salesDateRange;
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
        onAdd: () => showProductDialog(context, widget.store),
        onEdit: (product) =>
            showProductDialog(context, widget.store, initial: product),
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
        salesQuery: salesQuery,
        salesPaymentFilter: salesPaymentFilter,
        salesDateRange: salesDateRange,
        onSalesQueryChanged: (value) => setState(() => salesQuery = value),
        onSalesPaymentFilterChanged: (value) =>
            setState(() => salesPaymentFilter = value),
        onPickSalesDateRange: () async {
          final picked = await showDateRangePicker(
            context: context,
            firstDate: DateTime(2024),
            lastDate: DateTime.now().add(const Duration(days: 365)),
            initialDateRange: salesDateRange,
          );
          if (picked != null) setState(() => salesDateRange = picked);
        },
        onClearSalesDateRange: () => setState(() => salesDateRange = null),
      ),
      OrdersView(
        store: widget.store,
        orderQuery: orderQuery,
        orderStatusFilter: orderStatusFilter,
        onQueryChanged: (value) => setState(() => orderQuery = value),
        onStatusChanged: (value) => setState(() => orderStatusFilter = value),
        onAdd: () => showOrderDialog(context, widget.store),
        onEdit: (order) =>
            showOrderDialog(context, widget.store, initial: order),
      ),
      CustomersView(
        store: widget.store,
        customerQuery: customerQuery,
        onQueryChanged: (value) => setState(() => customerQuery = value),
        onAdd: () => showCustomerDialog(context, widget.store),
        onEdit: (customer) =>
            showCustomerDialog(context, widget.store, initial: customer),
      ),
      InventoryView(store: widget.store),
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
}
