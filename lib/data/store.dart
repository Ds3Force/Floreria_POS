import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'models.dart';

class StockMovement {
  const StockMovement({
    required this.id,
    required this.productId,
    required this.productName,
    required this.kind,
    required this.quantity,
    required this.note,
    required this.createdAt,
  });

  final int id;
  final String productId;
  final String productName;
  final String kind;
  final int quantity;
  final String note;
  final DateTime createdAt;
}

class CashClosure {
  const CashClosure({
    required this.id,
    required this.startAt,
    required this.endAt,
    required this.totalSales,
    required this.salesCount,
    required this.note,
    required this.createdAt,
  });

  final int id;
  final DateTime startAt;
  final DateTime endAt;
  final double totalSales;
  final int salesCount;
  final String note;
  final DateTime createdAt;
}

class PosStore extends ChangeNotifier {
  PosStore({
    required this.database,
    required this.products,
    required this.customers,
    required this.orders,
    required this.sales,
  });

  static const _legacyTable = 'app_state';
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
        version: 4,
        onCreate: (db, version) async {
          await _createSchema(db);
          await _seedDefaultsIfEmpty(db);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          await _createSchema(db);
          if (oldVersion < 2) {
            await _migrateLegacyIfNeeded(db);
            await db.execute('DROP TABLE IF EXISTS $_legacyTable');
          }
          if (oldVersion < 3) {
            await _ensureSalesCustomerColumn(db);
          }
          if (oldVersion < 4) {
            await db.execute(
              'CREATE TABLE IF NOT EXISTS stock_movements (id INTEGER PRIMARY KEY AUTOINCREMENT, product_id TEXT NOT NULL, product_name TEXT NOT NULL, kind TEXT NOT NULL, quantity INTEGER NOT NULL, note TEXT NOT NULL, created_at TEXT NOT NULL)',
            );
            await db.execute(
              'CREATE TABLE IF NOT EXISTS cash_closures (id INTEGER PRIMARY KEY AUTOINCREMENT, start_at TEXT NOT NULL, end_at TEXT NOT NULL, total_sales REAL NOT NULL, sales_count INTEGER NOT NULL, note TEXT NOT NULL, created_at TEXT NOT NULL)',
            );
          }
          await _seedDefaultsIfEmpty(db);
        },
      ),
    );

    await _createSchema(database);
    await _ensureSalesCustomerColumn(database);
    await _migrateLegacyIfNeeded(database);
    await _seedDefaultsIfEmpty(database);

    return PosStore(
      database: database,
      products: await _loadProducts(database),
      customers: await _loadCustomers(database),
      orders: await _loadOrders(database),
      sales: await _loadSales(database),
    );
  }

  static Future<void> _createSchema(DatabaseExecutor db) async {
    await db.execute(
      'CREATE TABLE IF NOT EXISTS products (id TEXT PRIMARY KEY, name TEXT NOT NULL, category TEXT NOT NULL, price REAL NOT NULL, stock INTEGER NOT NULL, min_stock INTEGER NOT NULL, icon_code_point INTEGER NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS customers (id TEXT PRIMARY KEY, name TEXT NOT NULL, phone TEXT NOT NULL, city TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS orders (id TEXT PRIMARY KEY, customer TEXT NOT NULL, delivery_date TEXT NOT NULL, status TEXT NOT NULL, description TEXT NOT NULL, total REAL NOT NULL, advance_payment REAL NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS sales (id TEXT PRIMARY KEY, created_at TEXT NOT NULL, payment_method TEXT NOT NULL, discount REAL NOT NULL, subtotal REAL NOT NULL, total REAL NOT NULL, customer_name TEXT)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS sale_items (id INTEGER PRIMARY KEY AUTOINCREMENT, sale_id TEXT NOT NULL, product_id TEXT NOT NULL, name TEXT NOT NULL, quantity INTEGER NOT NULL, price REAL NOT NULL, FOREIGN KEY (sale_id) REFERENCES sales(id) ON DELETE CASCADE)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS stock_movements (id INTEGER PRIMARY KEY AUTOINCREMENT, product_id TEXT NOT NULL, product_name TEXT NOT NULL, kind TEXT NOT NULL, quantity INTEGER NOT NULL, note TEXT NOT NULL, created_at TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS cash_closures (id INTEGER PRIMARY KEY AUTOINCREMENT, start_at TEXT NOT NULL, end_at TEXT NOT NULL, total_sales REAL NOT NULL, sales_count INTEGER NOT NULL, note TEXT NOT NULL, created_at TEXT NOT NULL)',
    );
  }

  static Future<void> _ensureSalesCustomerColumn(DatabaseExecutor db) async {
    final columns = await db.rawQuery('PRAGMA table_info(sales)');
    final hasCustomer = columns.any((c) => c['name'] == 'customer_name');
    if (!hasCustomer) {
      await db.execute('ALTER TABLE sales ADD COLUMN customer_name TEXT');
    }
  }

  static int? _firstIntValue(List<Map<String, Object?>> rows) {
    if (rows.isEmpty) return null;
    final value = rows.first.values.first;
    return value is int ? value : (value as num?)?.toInt();
  }

  static Future<void> _seedDefaultsIfEmpty(Database db) async {
    final count =
        _firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM products')) ?? 0;
    if (count > 0) return;
    final batch = db.batch();
    for (final product in Product.demo) {
      batch.insert('products', _productMap(product));
    }
    for (final customer in Customer.demo) {
      batch.insert('customers', _customerMap(customer));
    }
    for (final order in FlowerOrder.demo) {
      batch.insert('orders', _orderMap(order));
    }
    await batch.commit(noResult: true);
  }

  static Future<void> _migrateLegacyIfNeeded(Database db) async {
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name=?",
      [_legacyTable],
    );
    if (tables.isEmpty) return;
    final productsCount =
        _firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM products')) ?? 0;
    final customersCount =
        _firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM customers')) ??
        0;
    final ordersCount =
        _firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM orders')) ?? 0;
    final salesCount =
        _firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM sales')) ?? 0;
    if (productsCount + customersCount + ordersCount + salesCount > 0) return;

    final productsRaw = await _getLegacyValue(db, _productsKey);
    final customersRaw = await _getLegacyValue(db, _customersKey);
    final ordersRaw = await _getLegacyValue(db, _ordersKey);
    final salesRaw = await _getLegacyValue(db, _salesKey);

    final products = _decodeList(productsRaw, Product.fromJson, Product.demo);
    final customers = _decodeList(
      customersRaw,
      Customer.fromJson,
      Customer.demo,
    );
    final orders = _decodeList(
      ordersRaw,
      FlowerOrder.fromJson,
      FlowerOrder.demo,
    );
    final sales = _decodeList(salesRaw, SaleRecord.fromJson, <SaleRecord>[]);

    final batch = db.batch();
    for (final product in products) {
      batch.insert(
        'products',
        _productMap(product),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    for (final customer in customers) {
      batch.insert(
        'customers',
        _customerMap(customer),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    for (final order in orders) {
      batch.insert(
        'orders',
        _orderMap(order),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    for (final sale in sales) {
      batch.insert(
        'sales',
        _saleMap(sale),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      for (final item in sale.items) {
        batch.insert('sale_items', _saleItemMap(sale.id, item));
      }
    }
    await batch.commit(noResult: true);
  }

  static Future<String?> _getLegacyValue(Database db, String key) async {
    final rows = await db.query(
      _legacyTable,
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

  static Map<String, Object?> _productMap(Product p) => {
    'id': p.id,
    'name': p.name,
    'category': p.category,
    'price': p.price,
    'stock': p.stock,
    'min_stock': p.minStock,
    'icon_code_point': p.iconCodePoint,
  };
  static Map<String, Object?> _customerMap(Customer c) => {
    'id': c.id,
    'name': c.name,
    'phone': c.phone,
    'city': c.city,
  };
  static Map<String, Object?> _orderMap(FlowerOrder o) => {
    'id': o.id,
    'customer': o.customer,
    'delivery_date': o.deliveryDate.toIso8601String(),
    'status': o.status,
    'description': o.description,
    'total': o.total,
    'advance_payment': o.advancePayment,
  };
  static Map<String, Object?> _saleMap(SaleRecord s) => {
    'id': s.id,
    'created_at': s.createdAt.toIso8601String(),
    'payment_method': s.paymentMethod,
    'discount': s.discount,
    'subtotal': s.subtotal,
    'total': s.total,
    'customer_name': s.customerName,
    'reference': s.reference,
  };
  static Map<String, Object?> _saleItemMap(String saleId, CartItem i) => {
    'sale_id': saleId,
    'product_id': i.productId,
    'name': i.name,
    'quantity': i.quantity,
    'price': i.price,
  };

  static Future<List<Product>> _loadProducts(Database db) async {
    final rows = await db.query('products', orderBy: 'name ASC');
    return rows
        .map(
          (r) => Product(
            id: r['id'] as String,
            name: r['name'] as String,
            category: r['category'] as String,
            price: (r['price'] as num).toDouble(),
            stock: r['stock'] as int,
            minStock: r['min_stock'] as int,
            iconCodePoint: r['icon_code_point'] as int,
          ),
        )
        .toList();
  }

  static Future<List<Customer>> _loadCustomers(Database db) async {
    final rows = await db.query('customers', orderBy: 'name ASC');
    return rows
        .map(
          (r) => Customer(
            id: r['id'] as String,
            name: r['name'] as String,
            phone: r['phone'] as String,
            city: r['city'] as String,
          ),
        )
        .toList();
  }

  static Future<List<FlowerOrder>> _loadOrders(Database db) async {
    final rows = await db.query('orders', orderBy: 'delivery_date DESC');
    return rows
        .map(
          (r) => FlowerOrder(
            id: r['id'] as String,
            customer: r['customer'] as String,
            deliveryDate: DateTime.parse(r['delivery_date'] as String),
            status: r['status'] as String,
            description: r['description'] as String,
            total: (r['total'] as num).toDouble(),
            advancePayment: (r['advance_payment'] as num).toDouble(),
          ),
        )
        .toList();
  }

  static Future<List<SaleRecord>> _loadSales(Database db) async {
    final salesRows = await db.query('sales', orderBy: 'created_at DESC');
    final itemRows = await db.query('sale_items', orderBy: 'id ASC');
    final itemsBySale = <String, List<CartItem>>{};
    for (final r in itemRows) {
      final saleId = r['sale_id'] as String;
      (itemsBySale[saleId] ??= []).add(
        CartItem(
          productId: r['product_id'] as String,
          name: r['name'] as String,
          quantity: r['quantity'] as int,
          price: (r['price'] as num).toDouble(),
        ),
      );
    }
    return salesRows
        .map(
          (r) => SaleRecord(
            id: r['id'] as String,
            createdAt: DateTime.parse(r['created_at'] as String),
            paymentMethod: r['payment_method'] as String,
            discount: (r['discount'] as num).toDouble(),
            subtotal: (r['subtotal'] as num).toDouble(),
            total: (r['total'] as num).toDouble(),
            items: itemsBySale[r['id'] as String] ?? const [],
            customerName: r['customer_name'] as String?,
            reference: r['reference'] as String?,
          ),
        )
        .toList();
  }

  Future<List<StockMovement>> stockMovements({int limit = 30}) async {
    final rows = await database.query(
      'stock_movements',
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return rows
        .map(
          (r) => StockMovement(
            id: r['id'] as int,
            productId: r['product_id'] as String,
            productName: r['product_name'] as String,
            kind: r['kind'] as String,
            quantity: r['quantity'] as int,
            note: r['note'] as String,
            createdAt: DateTime.parse(r['created_at'] as String),
          ),
        )
        .toList();
  }

  Future<void> createCashClosure({
    required DateTime start,
    required DateTime end,
    String note = '',
  }) async {
    final total = await salesTotalForRange(start: start, end: end);
    final count = await salesCountForRange(start: start, end: end);
    await database.insert('cash_closures', {
      'start_at': start.toIso8601String(),
      'end_at': end.toIso8601String(),
      'total_sales': total,
      'sales_count': count,
      'note': note,
      'created_at': DateTime.now().toIso8601String(),
    });
    notifyListeners();
  }

  Future<List<CashClosure>> cashClosures({int limit = 20}) async {
    final rows = await database.query(
      'cash_closures',
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return rows
        .map(
          (r) => CashClosure(
            id: r['id'] as int,
            startAt: DateTime.parse(r['start_at'] as String),
            endAt: DateTime.parse(r['end_at'] as String),
            totalSales: (r['total_sales'] as num).toDouble(),
            salesCount: r['sales_count'] as int,
            note: r['note'] as String,
            createdAt: DateTime.parse(r['created_at'] as String),
          ),
        )
        .toList();
  }

  Future<void> adjustStock({
    required Product product,
    required int quantity,
    required String kind,
    required String note,
  }) async {
    await database.transaction((txn) async {
      final delta = kind == 'salida' || kind == 'merma' ? -quantity : quantity;
      final newStock = (product.stock + delta).clamp(0, 999999);
      await txn.update(
        'products',
        {'stock': newStock},
        where: 'id = ?',
        whereArgs: [product.id],
      );
      await txn.insert('stock_movements', {
        'product_id': product.id,
        'product_name': product.name,
        'kind': kind,
        'quantity': quantity,
        'note': note,
        'created_at': DateTime.now().toIso8601String(),
      });
    });
    await _reloadAll();
    notifyListeners();
  }

  Future<void> _reloadAll() async {
    products
      ..clear()
      ..addAll(await _loadProducts(database));
    customers
      ..clear()
      ..addAll(await _loadCustomers(database));
    orders
      ..clear()
      ..addAll(await _loadOrders(database));
    sales
      ..clear()
      ..addAll(await _loadSales(database));
  }

  Future<void> addProduct(Product product) async {
    await database.insert(
      'products',
      _productMap(product),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await _reloadAll();
    notifyListeners();
  }

  Future<void> updateProduct(Product product) async {
    await database.update(
      'products',
      _productMap(product),
      where: 'id = ?',
      whereArgs: [product.id],
    );
    await _reloadAll();
    notifyListeners();
  }

  Future<void> deleteProduct(String id) async {
    await database.delete('products', where: 'id = ?', whereArgs: [id]);
    await _reloadAll();
    notifyListeners();
  }

  Future<void> addCustomer(Customer customer) async {
    await database.insert(
      'customers',
      _customerMap(customer),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await _reloadAll();
    notifyListeners();
  }

  Future<void> updateCustomer(Customer customer) async {
    await database.update(
      'customers',
      _customerMap(customer),
      where: 'id = ?',
      whereArgs: [customer.id],
    );
    await _reloadAll();
    notifyListeners();
  }

  Future<void> deleteCustomer(String id) async {
    await database.delete('customers', where: 'id = ?', whereArgs: [id]);
    await _reloadAll();
    notifyListeners();
  }

  Future<void> addOrder(FlowerOrder order) async {
    await database.insert(
      'orders',
      _orderMap(order),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await _reloadAll();
    notifyListeners();
  }

  Future<void> updateOrder(FlowerOrder order) async {
    await database.update(
      'orders',
      _orderMap(order),
      where: 'id = ?',
      whereArgs: [order.id],
    );
    await _reloadAll();
    notifyListeners();
  }

  Future<void> deleteOrder(String id) async {
    await database.delete('orders', where: 'id = ?', whereArgs: [id]);
    await _reloadAll();
    notifyListeners();
  }

  Future<void> registerSale({
    required List<CartItem> items,
    required String paymentMethod,
    required double discount,
    String? customerName,
  }) async {
    await database.transaction((txn) async {
      for (final item in items) {
        final rows = await txn.query(
          'products',
          columns: ['stock'],
          where: 'id = ?',
          whereArgs: [item.productId],
          limit: 1,
        );
        if (rows.isNotEmpty) {
          final stock = rows.first['stock'] as int;
          final newStock = (stock - item.quantity).clamp(0, 99999);
          await txn.update(
            'products',
            {'stock': newStock},
            where: 'id = ?',
            whereArgs: [item.productId],
          );
          await txn.insert('stock_movements', {
            'product_id': item.productId,
            'product_name': item.name,
            'kind': 'venta',
            'quantity': item.quantity,
            'note': customerName?.isNotEmpty == true
                ? 'Venta a $customerName'
                : 'Venta general',
            'created_at': DateTime.now().toIso8601String(),
          });
        }
      }
      final subtotal = items.fold<double>(0, (sum, item) => sum + item.total);
      final sale = SaleRecord(
        id: 'SALE-${DateTime.now().millisecondsSinceEpoch}',
        createdAt: DateTime.now(),
        paymentMethod: paymentMethod,
        discount: discount,
        subtotal: subtotal,
        total: (subtotal - discount).clamp(0, 9999999),
        items: items.map((e) => e.copyWith()).toList(),
        customerName: customerName,
      );
      await txn.insert(
        'sales',
        _saleMap(sale),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      for (final item in sale.items) {
        await txn.insert('sale_items', _saleItemMap(sale.id, item));
      }
    });
    await _reloadAll();
    notifyListeners();
  }

  Future<double> salesTotalForRange({DateTime? start, DateTime? end}) async {
    final where = <String>[];
    final args = <Object?>[];
    if (start != null) {
      where.add('created_at >= ?');
      args.add(start.toIso8601String());
    }
    if (end != null) {
      where.add('created_at <= ?');
      args.add(end.toIso8601String());
    }
    final rows = await database.query(
      'sales',
      columns: ['SUM(total) AS total_sum'],
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
    );
    final value = rows.first['total_sum'];
    return (value as num?)?.toDouble() ?? 0;
  }

  Future<int> salesCountForRange({DateTime? start, DateTime? end}) async {
    final where = <String>[];
    final args = <Object?>[];
    if (start != null) {
      where.add('created_at >= ?');
      args.add(start.toIso8601String());
    }
    if (end != null) {
      where.add('created_at <= ?');
      args.add(end.toIso8601String());
    }
    final rows = await database.query(
      'sales',
      columns: ['COUNT(*) AS sales_count'],
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
    );
    return _firstIntValue(rows) ?? 0;
  }

  Future<List<Map<String, Object?>>> topProducts({
    int limit = 8,
    DateTime? start,
    DateTime? end,
  }) async {
    final conditions = <String>[];
    final args = <Object?>[];
    if (start != null) {
      conditions.add('s.created_at >= ?');
      args.add(start.toIso8601String());
    }
    if (end != null) {
      conditions.add('s.created_at <= ?');
      args.add(end.toIso8601String());
    }
    final whereSql = conditions.isEmpty
        ? ''
        : 'WHERE ${conditions.join(' AND ')}';
    return database.rawQuery(
      'SELECT si.name AS name, SUM(si.quantity) AS quantity FROM sale_items si INNER JOIN sales s ON s.id = si.sale_id $whereSql GROUP BY si.name ORDER BY quantity DESC, si.name ASC LIMIT ?',
      [...args, limit],
    );
  }

  Future<List<Map<String, Object?>>> topCustomers({
    int limit = 5,
    DateTime? start,
    DateTime? end,
  }) async {
    final conditions = <String>[
      "customer_name IS NOT NULL",
      "TRIM(customer_name) != ''",
    ];
    final args = <Object?>[];
    if (start != null) {
      conditions.add('created_at >= ?');
      args.add(start.toIso8601String());
    }
    if (end != null) {
      conditions.add('created_at <= ?');
      args.add(end.toIso8601String());
    }
    return database.query(
      'sales',
      columns: [
        'customer_name',
        'COUNT(*) AS visits',
        'SUM(total) AS total_spent',
      ],
      where: conditions.join(' AND '),
      whereArgs: args,
      groupBy: 'customer_name',
      orderBy: 'total_spent DESC',
      limit: limit,
    );
  }

  Future<Map<String, Object?>> cashSummary({
    DateTime? start,
    DateTime? end,
  }) async {
    final where = <String>[];
    final args = <Object?>[];
    if (start != null) {
      where.add('created_at >= ?');
      args.add(start.toIso8601String());
    }
    if (end != null) {
      where.add('created_at <= ?');
      args.add(end.toIso8601String());
    }
    final whereSql = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    final rows = await database.rawQuery(
      'SELECT payment_method, COUNT(*) AS count_sales, SUM(total) AS total_amount FROM sales $whereSql GROUP BY payment_method ORDER BY total_amount DESC',
      args,
    );
    final totalRows = await database.rawQuery(
      'SELECT SUM(total) AS grand_total FROM sales $whereSql',
      args,
    );
    return {
      'payments': rows,
      'grandTotal': (totalRows.first['grand_total'] as num?)?.toDouble() ?? 0,
    };
  }

  Future<Map<String, Object?>> inventoryInsights() async {
    final lowStockRows = await database.rawQuery(
      'SELECT COUNT(*) AS low_stock FROM products WHERE stock <= min_stock',
    );
    final movementsRows = await database.rawQuery(
      "SELECT COUNT(*) AS shrink_count, COALESCE(SUM(quantity), 0) AS shrink_units FROM stock_movements WHERE kind = 'merma'",
    );
    return {
      'lowStock': _firstIntValue(lowStockRows) ?? 0,
      'shrinkCount':
          _firstIntValue([
            {'x': movementsRows.first['shrink_count']},
          ]) ??
          0,
      'shrinkUnits':
          (movementsRows.first['shrink_units'] as num?)?.toInt() ?? 0,
    };
  }

  Future<Map<String, Object?>> dashboardStats() async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    final salesToday = await salesTotalForRange(
      start: startOfDay,
      end: endOfDay,
    );
    final salesTodayCount = await salesCountForRange(
      start: startOfDay,
      end: endOfDay,
    );
    final inventoryRows = await database.rawQuery(
      'SELECT SUM(price * stock) AS inventory_value FROM products',
    );
    final lowStockRows = await database.rawQuery(
      'SELECT COUNT(*) AS low_stock FROM products WHERE stock <= min_stock',
    );
    final activeOrdersRows = await database.rawQuery(
      "SELECT COUNT(*) AS active_orders FROM orders WHERE status != 'Entregado'",
    );
    final todayCash = await cashSummary(start: startOfDay, end: endOfDay);
    return {
      'salesToday': salesToday,
      'salesTodayCount': salesTodayCount,
      'inventoryValue':
          (inventoryRows.first['inventory_value'] as num?)?.toDouble() ?? 0,
      'lowStock': _firstIntValue(lowStockRows) ?? 0,
      'activeOrders': _firstIntValue(activeOrdersRows) ?? 0,
      'cashToday': todayCash,
    };
  }

  String buildTicketText({
    required List<CartItem> items,
    required String paymentMethod,
    required double discount,
    DateTime? date,
    String? customerName,
    String? reference,
  }) {
    final when = date ?? DateTime.now();
    final subtotal = items.fold<double>(0, (sum, item) => sum + item.total);
    final total = (subtotal - discount).clamp(0, 9999999);
    final lines = <String>[
      '        FLORERÍA POS        ',
      '============================',
      'Fecha: ${when.day.toString().padLeft(2, '0')}/${when.month.toString().padLeft(2, '0')}/${when.year} ${when.hour.toString().padLeft(2, '0')}:${when.minute.toString().padLeft(2, '0')}',
      'Folio: ${reference ?? 'PENDIENTE'}',
      if (customerName != null && customerName.trim().isNotEmpty)
        'Cliente: $customerName',
      '----------------------------',
      ...items.expand(
        (item) => [
          item.name,
          '  ${item.quantity} x ${item.price.toStringAsFixed(2)} = ${item.total.toStringAsFixed(2)}',
        ],
      ),
      '----------------------------',
      'Subtotal : ${subtotal.toStringAsFixed(2)}',
      'Descuento: ${discount.toStringAsFixed(2)}',
      'TOTAL    : ${total.toStringAsFixed(2)}',
      'Pago     : $paymentMethod',
      '============================',
      'Gracias por tu compra',
    ];
    return lines.join('\n');
  }

  Future<String> exportTicketToFile({
    required List<CartItem> items,
    required String paymentMethod,
    required double discount,
    String? customerName,
    String? reference,
  }) async {
    final dir = await getApplicationDocumentsDirectory();
    final fileName = 'ticket-${DateTime.now().millisecondsSinceEpoch}.txt';
    final filePath = p.join(dir.path, fileName);
    final file = await File(filePath).create(recursive: true);
    await file.writeAsString(
      buildTicketText(
        items: items,
        paymentMethod: paymentMethod,
        discount: discount,
        customerName: customerName,
        reference: reference,
      ),
    );
    return filePath;
  }

  Future<void> close() async {
    await database.close();
  }
}
