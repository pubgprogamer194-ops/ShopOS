import 'dart:math';

String newId(String prefix) {
  final rand = Random().nextInt(1679616).toRadixString(36).padLeft(4, '0');
  return '$prefix-${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}$rand';
}

class Product {
  final String id;
  String name;
  String barcode;
  String serial;
  double price;
  double cost;
  int stock;
  String category;
  int reorderAt;
  final DateTime createdAt;

  Product({
    required this.id,
    required this.name,
    this.barcode = '',
    this.serial = '',
    required this.price,
    this.cost = 0,
    this.stock = 0,
    this.category = 'General',
    this.reorderAt = 3,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  bool get low => stock <= reorderAt;
  double get margin => price <= 0 ? 0 : ((price - cost) / price) * 100;

  /// Matches a scanned or typed code against barcode, serial or name.
  bool matches(String code) {
    final q = code.trim().toLowerCase();
    if (q.isEmpty) return false;
    return barcode.toLowerCase() == q ||
        serial.toLowerCase() == q ||
        name.toLowerCase().contains(q);
  }

  Product copyWith({
    String? name,
    String? barcode,
    String? serial,
    double? price,
    double? cost,
    int? stock,
    String? category,
    int? reorderAt,
  }) {
    return Product(
      id: id,
      name: name ?? this.name,
      barcode: barcode ?? this.barcode,
      serial: serial ?? this.serial,
      price: price ?? this.price,
      cost: cost ?? this.cost,
      stock: stock ?? this.stock,
      category: category ?? this.category,
      reorderAt: reorderAt ?? this.reorderAt,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'barcode': barcode,
    'serial': serial,
    'price': price,
    'cost': cost,
    'stock': stock,
    'category': category,
    'reorderAt': reorderAt,
    'createdAt': createdAt.toIso8601String(),
  };

  static Product fromJson(Map<String, dynamic> j) => Product(
    id: j['id'] as String,
    name: j['name'] as String,
    barcode: (j['barcode'] ?? '') as String,
    serial: (j['serial'] ?? '') as String,
    price: (j['price'] as num).toDouble(),
    cost: (j['cost'] as num? ?? 0).toDouble(),
    stock: (j['stock'] as num? ?? 0).toInt(),
    category: (j['category'] ?? 'General') as String,
    reorderAt: (j['reorderAt'] as num? ?? 3).toInt(),
    createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
  );
}

class ReceiptLine {
  final String name;
  final String barcode;
  final double price;
  final int qty;

  const ReceiptLine({
    required this.name,
    this.barcode = '',
    required this.price,
    required this.qty,
  });

  double get total => price * qty;

  Map<String, dynamic> toJson() => {
    'name': name,
    'barcode': barcode,
    'price': price,
    'qty': qty,
  };

  static ReceiptLine fromJson(Map<String, dynamic> j) => ReceiptLine(
    name: j['name'] as String,
    barcode: (j['barcode'] ?? '') as String,
    price: (j['price'] as num).toDouble(),
    qty: (j['qty'] as num).toInt(),
  );
}

class Receipt {
  final String id;
  final String number;
  final List<ReceiptLine> lines;
  final double subtotal;
  final double discount;
  final double tax;
  final double total;
  final String method;
  final double cash;
  final double change;
  final double costTotal;
  final DateTime createdAt;
  final String cashierName;
  final String cashierId;
  bool refunded;

  Receipt({
    required this.id,
    required this.number,
    required this.lines,
    required this.subtotal,
    required this.discount,
    required this.tax,
    required this.total,
    required this.method,
    required this.cash,
    required this.change,
    required this.costTotal,
    required this.createdAt,
    required this.cashierName,
    required this.cashierId,
    this.refunded = false,
  });

  int get qty => lines.fold(0, (sum, l) => sum + l.qty);
  double get profit => total - tax - costTotal;

  Map<String, dynamic> toJson() => {
    'id': id,
    'number': number,
    'lines': lines.map((l) => l.toJson()).toList(),
    'subtotal': subtotal,
    'discount': discount,
    'tax': tax,
    'total': total,
    'method': method,
    'cash': cash,
    'change': change,
    'costTotal': costTotal,
    'createdAt': createdAt.toIso8601String(),
    'cashierName': cashierName,
    'cashierId': cashierId,
    'refunded': refunded,
  };

  static Receipt fromJson(Map<String, dynamic> j) => Receipt(
    id: j['id'] as String,
    number: j['number'] as String,
    lines: (j['lines'] as List).map((e) => ReceiptLine.fromJson(e as Map<String, dynamic>)).toList(),
    subtotal: (j['subtotal'] as num).toDouble(),
    discount: (j['discount'] as num? ?? 0).toDouble(),
    tax: (j['tax'] as num? ?? 0).toDouble(),
    total: (j['total'] as num).toDouble(),
    method: (j['method'] ?? 'cash') as String,
    cash: (j['cash'] as num? ?? 0).toDouble(),
    change: (j['change'] as num? ?? 0).toDouble(),
    costTotal: (j['costTotal'] as num? ?? 0).toDouble(),
    createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
    cashierName: (j['cashierName'] ?? '') as String,
    cashierId: (j['cashierId'] ?? '') as String,
    refunded: (j['refunded'] ?? false) as bool,
  );
}

class Expense {
  final String id;
  final String title;
  final double amount;
  final String category;
  final String note;
  final DateTime createdAt;
  final String byName;

  Expense({
    required this.id,
    required this.title,
    required this.amount,
    required this.category,
    this.note = '',
    required this.createdAt,
    this.byName = '',
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'amount': amount,
    'category': category,
    'note': note,
    'createdAt': createdAt.toIso8601String(),
    'byName': byName,
  };

  static Expense fromJson(Map<String, dynamic> j) => Expense(
    id: j['id'] as String,
    title: j['title'] as String,
    amount: (j['amount'] as num).toDouble(),
    category: (j['category'] ?? 'misc') as String,
    note: (j['note'] ?? '') as String,
    createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
    byName: (j['byName'] ?? '') as String,
  );
}

enum MessageKind { text, image, video, audio }

class ChatMessage {
  final String id;
  final String authorId;
  final String authorName;
  final MessageKind kind;
  final String text;
  final String mediaPath;
  final int seconds;
  final DateTime createdAt;

  ChatMessage({
    required this.id,
    required this.authorId,
    required this.authorName,
    this.kind = MessageKind.text,
    this.text = '',
    this.mediaPath = '',
    this.seconds = 0,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'id': id,
    'authorId': authorId,
    'authorName': authorName,
    'kind': kind.index,
    'text': text,
    'mediaPath': mediaPath,
    'seconds': seconds,
    'createdAt': createdAt.toIso8601String(),
  };

  static ChatMessage fromJson(Map<String, dynamic> j) => ChatMessage(
    id: j['id'] as String,
    authorId: (j['authorId'] ?? '') as String,
    authorName: (j['authorName'] ?? '') as String,
    kind: MessageKind.values[(j['kind'] as num? ?? 0).toInt().clamp(0, 3)],
    text: (j['text'] ?? '') as String,
    mediaPath: (j['mediaPath'] ?? '') as String,
    seconds: (j['seconds'] as num? ?? 0).toInt(),
    createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
  );
}

class Clip {
  final String id;
  final String camera;
  final String path;
  final int seconds;
  final int bytes;
  final DateTime createdAt;

  Clip({
    required this.id,
    required this.camera,
    required this.path,
    required this.seconds,
    required this.bytes,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'camera': camera,
    'path': path,
    'seconds': seconds,
    'bytes': bytes,
    'createdAt': createdAt.toIso8601String(),
  };

  static Clip fromJson(Map<String, dynamic> j) => Clip(
    id: j['id'] as String,
    camera: (j['camera'] ?? 'Camera') as String,
    path: j['path'] as String,
    seconds: (j['seconds'] as num? ?? 0).toInt(),
    bytes: (j['bytes'] as num? ?? 0).toInt(),
    createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
  );
}

class HeldSale {
  final String id;
  final Map<String, int> items;
  final double discount;
  final DateTime createdAt;

  HeldSale({
    required this.id,
    required this.items,
    this.discount = 0,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'id': id,
    'items': items,
    'discount': discount,
    'createdAt': createdAt.toIso8601String(),
  };

  static HeldSale fromJson(Map<String, dynamic> j) => HeldSale(
    id: j['id'] as String,
    items: (j['items'] as Map).map((k, v) => MapEntry(k as String, (v as num).toInt())),
    discount: (j['discount'] as num? ?? 0).toDouble(),
    createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
  );
}

class Account {
  final String id;
  String name;
  String email;
  String provider; // google | local
  final int hue;
  final DateTime createdAt;

  Account({
    required this.id,
    required this.name,
    this.email = '',
    this.provider = 'local',
    this.hue = 38,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'provider': provider,
    'hue': hue,
    'createdAt': createdAt.toIso8601String(),
  };

  static Account fromJson(Map<String, dynamic> j) => Account(
    id: j['id'] as String,
    name: j['name'] as String,
    email: (j['email'] ?? '') as String,
    provider: (j['provider'] ?? 'local') as String,
    hue: (j['hue'] as num? ?? 38).toInt(),
    createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
  );
}

/// A single line rendered in the current sale.
class CartLine {
  final Product product;
  int qty;
  CartLine(this.product, this.qty);
  double get total => product.price * qty;
}
