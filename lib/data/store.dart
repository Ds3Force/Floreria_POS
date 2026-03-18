import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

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
    return PosStore(
      prefs: prefs,
      products: _decodeList(
        prefs.getString(_productsKey),
        Product.fromJson,
        Product.demo,
      ),
      customers: _decodeList(
        prefs.getString(_customersKey),
        Customer.fromJson,
        Customer.demo,
      ),
      orders: _decodeList(
        prefs.getString(_ordersKey),
        FlowerOrder.fromJson,
        FlowerOrder.demo,
      ),
      sales: _decodeList(
        prefs.getString(_salesKey),
        SaleRecord.fromJson,
        <SaleRecord>[],
      ),
    );
  }

  static List<T> _decodeList<T>(
    String? raw,
    T Function(Map<String, dynamic>) fromJson,
    List<T> fallback,
  ) {
    if (raw == null || raw.isEmpty) return [...fallback];
    return (jsonDecode(raw) as List)
        .map((item) => fromJson(Map<String, dynamic>.from(item)))
        .toList();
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
    final i = products.indexWhere((e) => e.id == product.id);
    if (i < 0) return;
    products[i] = product;
    await _persist();
    notifyListeners();
  }

  Future<void> deleteProduct(String id) async {
    products.removeWhere((e) => e.id == id);
    await _persist();
    notifyListeners();
  }

  Future<void> addCustomer(Customer customer) async {
    customers.insert(0, customer);
    await _persist();
    notifyListeners();
  }

  Future<void> updateCustomer(Customer customer) async {
    final i = customers.indexWhere((e) => e.id == customer.id);
    if (i < 0) return;
    customers[i] = customer;
    await _persist();
    notifyListeners();
  }

  Future<void> deleteCustomer(String id) async {
    customers.removeWhere((e) => e.id == id);
    await _persist();
    notifyListeners();
  }

  Future<void> addOrder(FlowerOrder order) async {
    orders.insert(0, order);
    await _persist();
    notifyListeners();
  }

  Future<void> updateOrder(FlowerOrder order) async {
    final i = orders.indexWhere((e) => e.id == order.id);
    if (i < 0) return;
    orders[i] = order;
    await _persist();
    notifyListeners();
  }

  Future<void> deleteOrder(String id) async {
    orders.removeWhere((e) => e.id == id);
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
