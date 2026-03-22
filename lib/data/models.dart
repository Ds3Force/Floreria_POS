import 'package:flutter/material.dart';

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

class Cashier {
  const Cashier({
    required this.id,
    required this.name,
    this.role = 'Cajero',
    this.active = true,
  });
  final String id;
  final String name;
  final String role;
  final bool active;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'role': role,
    'active': active,
  };
  factory Cashier.fromJson(Map<String, dynamic> json) => Cashier(
    id: json['id'],
    name: json['name'],
    role: json['role'] ?? 'Cajero',
    active: json['active'] ?? true,
  );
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
    this.customerName,
    this.reference,
    this.note,
    this.cashierName,
  });
  final String id;
  final DateTime createdAt;
  final String paymentMethod;
  final double discount;
  final double subtotal;
  final double total;
  final List<CartItem> items;
  final String? customerName;
  final String? reference;
  final String? note;
  final String? cashierName;

  Map<String, dynamic> toJson() => {
    'id': id,
    'createdAt': createdAt.toIso8601String(),
    'paymentMethod': paymentMethod,
    'discount': discount,
    'subtotal': subtotal,
    'total': total,
    'items': items.map((e) => e.toJson()).toList(),
    'customerName': customerName,
    'reference': reference,
    'note': note,
    'cashierName': cashierName,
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
    customerName: json['customerName'],
    reference: json['reference'],
    note: json['note'],
    cashierName: json['cashierName'],
  );
}

class SalesDraft {
  final List<CartItem> items = [];
  Customer? customer;
  String note = '';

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

  void clear() {
    items.clear();
    customer = null;
    note = '';
  }
}
