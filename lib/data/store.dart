import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'models.dart';

class PosStore extends ChangeNotifier {
  PosStore({
    required this.database,
    required this.products,
    required this.customers,
    required this.orders,
    required this.sales,
  });

  static const _table = 'app_state';
  static const _productsKey = 'products';
  static const _customersKey = 'customers';
  static const _ordersKey = 'orders';
  static const _salesKey = 'sales';

  final Database database;
  final List<Product> products;
  final List<Customer> customers;
  final List<FlowerOrder> orders;
  final List<SaleRecord> sales;

  static Future<PosStore> load() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    final dir = await getApplicationSupportDirectory();
    final dbPath = p.join(dir.path, 'floreria_pos.db');
    final database = await databaseFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute(
            'CREATE TABLE $_table (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
          );
        },
      ),
    );

    final productsRaw = await _getValue(database, _productsKey);
    final customersRaw = await _getValue(database, _customersKey);
    final ordersRaw = await _getValue(database, _ordersKey);
    final salesRaw = await _getValue(database, _salesKey);

    final store = PosStore(
      database: database,
      products: _decodeList(productsRaw, Product.fromJson, Product.demo),
      customers: _decodeList(customersRaw, Customer.fromJson, Customer.demo),
      orders: _decodeList(ordersRaw, FlowerOrder.fromJson, FlowerOrder.demo),
      sales: _decodeList(salesRaw, SaleRecord.fromJson, <SaleRecord>[]),
    );

    if (productsRaw == null &&
        customersRaw == null &&
        ordersRaw == null &&
        salesRaw == null) {
      await store._persist();
    }

    return store;
  }

  static Future<String?> _getValue(Database db, String key) async {
    final rows = await db.query(
      _table,
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String;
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

  Future<void> _putValue(String key, String value) async {
    await database.insert(_table, {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> _persist() async {
    await _putValue(
      _productsKey,
      jsonEncode(products.map((e) => e.toJson()).toList()),
    );
    await _putValue(
      _customersKey,
      jsonEncode(customers.map((e) => e.toJson()).toList()),
    );
    await _putValue(
      _ordersKey,
      jsonEncode(orders.map((e) => e.toJson()).toList()),
    );
    await _putValue(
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

  Future<void> close() async {
    await database.close();
  }
}
