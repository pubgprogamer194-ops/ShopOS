import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'format.dart';
import 'models.dart';
import 'services/cloud.dart';
import 'services/media_store.dart';

/// Single source of truth for the shop. Everything is local-first and saved to
/// disk on every change; the cloud layer mirrors writes when configured.
class Workspace extends ChangeNotifier {
  static const _key = 'shopos.state.v1';
  static const _pinSalt = 'shopos::v1::';

  final SharedPreferences _prefs;
  Timer? _saveTimer;

  List<Product> products = [];
  List<Receipt> receipts = [];
  List<Expense> expenses = [];
  List<ChatMessage> messages = [];
  List<Clip> clips = [];
  List<HeldSale> heldSales = [];
  List<Account> accounts = [];

  String? currentAccountId;
  String shopId = newId('shop');

  bool urdu = false;
  String storeName = 'Al-Madina Store';
  String currency = 'Rs';
  String uiMode = 'auto';
  double taxRate = 0;
  bool pinEnabled = false;
  String pinHash = '';
  int autoLockMinutes = 5;
  int receiptSeq = 1;

  bool locked = false;
  Map<String, int> cart = {};
  double cartDiscount = 0;
  String cartMethod = 'cash';

  Workspace._(this._prefs);

  static Future<Workspace> load() async {
    final prefs = await SharedPreferences.getInstance();
    await MediaStore.ensure();
    await Cloud.init();
    final workspace = Workspace._(prefs);
    final raw = prefs.getString(_key);
    if (raw != null) {
      try {
        workspace._restore(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        workspace._seed();
      }
    } else {
      workspace._seed();
    }
    workspace.locked = workspace.accounts.isNotEmpty && workspace.pinEnabled && workspace.pinHash.isNotEmpty;
    Cloud.listenAuth((account) {
      workspace._attachAccount(account);
    });
    if (workspace.currentAccountId != null && Cloud.ready) {
      Cloud.subscribeChat(workspace.shopId, workspace._receiveRemoteMessage);
    }
    return workspace;
  }

  // ---------------------------------------------------------------- identity

  Account? get currentAccount {
    final id = currentAccountId;
    if (id == null) return null;
    for (final a in accounts) {
      if (a.id == id) return a;
    }
    return null;
  }

  bool get hasAccount => currentAccount != null;

  void signInLocal({required String name, String email = ''}) {
    final clean = name.trim().isEmpty ? 'Shopkeeper' : name.trim();
    final existing = _firstOrNull(accounts.where((a) => a.email.isNotEmpty && a.email == email.trim()));
    final account = existing ?? Account(id: newId('acc'), name: clean, email: email.trim(), provider: 'local');
    if (existing == null) accounts.add(account);
    currentAccountId = account.id;
    locked = false;
    _persist();
  }

  void _attachAccount(Account account) {
    final existing = _firstOrNull(
      accounts.where((a) => a.id == account.id || (a.email.isNotEmpty && a.email == account.email)),
    );
    if (existing == null) {
      accounts.add(account);
      currentAccountId = account.id;
    } else {
      existing.name = account.name;
      existing.email = account.email;
      existing.provider = account.provider;
      currentAccountId = existing.id;
    }
    locked = false;
    _persist();
    _syncCloudShop();
  }

  Future<void> _syncCloudShop() async {
    final resolved = await Cloud.resolveShopId(shopId);
    if (resolved != null && resolved.isNotEmpty && resolved != shopId) {
      shopId = resolved;
      _persist();
    }
    Cloud.subscribeChat(shopId, _receiveRemoteMessage);
  }

  Future<Account> signInWithGoogle() async {
    if (!Cloud.configured) throw const CloudUnavailable();
    final account = await Cloud.signInWithGoogle();
    if (account == null) throw const CloudUnavailable();
    _attachAccount(account);
    return account;
  }

  Future<void> signOut() async {
    currentAccountId = null;
    cart.clear();
    cartDiscount = 0;
    await Cloud.signOut();
    _persist();
  }

  bool get cloudReady => Cloud.ready;

  // ----------------------------------------------------------------- settings

  void setLanguage(bool useUrdu) {
    urdu = useUrdu;
    _persist();
  }

  void updateShop({
    String? name,
    String? symbol,
    String? mode,
    double? tax,
    int? autoLock,
  }) {
    storeName = (name ?? storeName).trim().isEmpty ? storeName : name!.trim();
    currency = (symbol ?? currency).trim().isEmpty ? currency : symbol!.trim();
    uiMode = mode ?? uiMode;
    taxRate = tax ?? taxRate;
    autoLockMinutes = autoLock ?? autoLockMinutes;
    _persist();
  }

  void setPin(String pin) {
    pinHash = _hash(pin);
    pinEnabled = true;
    _persist();
  }

  void removePin() {
    pinHash = '';
    pinEnabled = false;
    locked = false;
    _persist();
  }

  bool verifyPin(String pin) => pinEnabled && _hash(pin) == pinHash;

  void lockNow() {
    if (!pinEnabled || pinHash.isEmpty) return;
    locked = true;
    notifyListeners();
  }

  bool unlock(String pin) {
    if (verifyPin(pin)) {
      locked = false;
      notifyListeners();
      return true;
    }
    return false;
  }

  String _hash(String pin) => sha256.convert(utf8.encode('$_pinSalt$pin')).toString();

  // ------------------------------------------------------------------ catalog

  bool codeAvailable(String code, {String? exceptId}) {
    final clean = code.trim().toLowerCase();
    if (clean.isEmpty) return true;
    return !products.any(
      (p) => p.id != exceptId && (p.barcode.toLowerCase() == clean || p.serial.toLowerCase() == clean),
    );
  }

  Product addProduct({
    required String name,
    String barcode = '',
    String serial = '',
    required double price,
    double cost = 0,
    int stock = 0,
    String category = 'General',
    int reorderAt = 3,
  }) {
    final product = Product(
      id: newId('prd'),
      name: name.trim(),
      barcode: barcode.trim(),
      serial: serial.trim(),
      price: price,
      cost: cost,
      stock: stock,
      category: category.trim().isEmpty ? 'General' : category.trim(),
      reorderAt: reorderAt,
    );
    products.insert(0, product);
    _persist();
    Cloud.upsert('shopos_products', {
      'id': product.id,
      'shop_id': shopId,
      'name': product.name,
      'barcode': product.barcode,
      'serial': product.serial,
      'price': product.price,
      'cost': product.cost,
      'stock': product.stock,
      'category': product.category,
      'reorder_at': product.reorderAt,
      'created_at': product.createdAt.toIso8601String(),
    });
    return product;
  }

  void updateProduct(Product updated) {
    final i = products.indexWhere((p) => p.id == updated.id);
    if (i < 0) return;
    products[i] = updated;
    _persist();
  }

  void deleteProduct(String id) {
    products.removeWhere((p) => p.id == id);
    cart.remove(id);
    _persist();
  }

  void restock(String id, int amount) {
    final i = products.indexWhere((p) => p.id == id);
    if (i < 0) return;
    products[i] = products[i].copyWith(stock: max(0, products[i].stock + amount));
    _persist();
  }

  List<String> get categories {
    final set = products.map((p) => p.category).where((c) => c.isNotEmpty).toSet().toList()..sort();
    return set;
  }

  Product? findByCode(String code) {
    final q = code.trim().toLowerCase();
    if (q.isEmpty) return null;
    for (final p in products) {
      if (p.barcode.toLowerCase() == q || p.serial.toLowerCase() == q) return p;
    }
    for (final p in products) {
      if (p.name.toLowerCase() == q) return p;
    }
    return null;
  }

  List<Product> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return products;
    return products
        .where((p) =>
            p.name.toLowerCase().contains(q) ||
            p.barcode.toLowerCase().contains(q) ||
            p.serial.toLowerCase().contains(q) ||
            p.category.toLowerCase().contains(q))
        .toList();
  }

  // --------------------------------------------------------------------- cart

  List<CartLine> get cartLines {
    final lines = <CartLine>[];
    cart.forEach((id, qty) {
      final i = products.indexWhere((p) => p.id == id);
      if (i >= 0) lines.add(CartLine(products[i], qty));
    });
    return lines;
  }

  int get cartCount => cart.values.fold(0, (a, b) => a + b);
  double get cartSubtotal => cartLines.fold(0.0, (a, l) => a + l.total);
  double get cartDiscountApplied => min(cartDiscount, cartSubtotal);
  double get cartTax => (cartSubtotal - cartDiscountApplied) * taxRate / 100;
  double get cartTotal => max(0.0, cartSubtotal - cartDiscountApplied + cartTax);

  void addToCart(Product product, {int qty = 1}) {
    cart[product.id] = (cart[product.id] ?? 0) + qty;
    notifyListeners();
  }

  void setQty(String productId, int qty) {
    if (qty <= 0) {
      cart.remove(productId);
    } else {
      cart[productId] = qty;
    }
    notifyListeners();
  }

  void setCartDiscount(double value) {
    cartDiscount = max(0, value);
    notifyListeners();
  }

  void setCartMethod(String method) {
    cartMethod = method;
    notifyListeners();
  }

  void clearCart() {
    cart.clear();
    cartDiscount = 0;
    notifyListeners();
  }

  int qtyInCart(String productId) => cart[productId] ?? 0;

  void holdSale() {
    if (cart.isEmpty) return;
    heldSales.insert(0, HeldSale(id: newId('hold'), items: Map.of(cart), discount: cartDiscount));
    cart.clear();
    cartDiscount = 0;
    _persist();
  }

  void resumeHeld(String id) {
    final i = heldSales.indexWhere((s) => s.id == id);
    if (i < 0) return;
    final sale = heldSales.removeAt(i);
    cart = Map.of(sale.items);
    cartDiscount = sale.discount;
    _persist();
  }

  void deleteHeld(String id) {
    heldSales.removeWhere((s) => s.id == id);
    _persist();
  }

  Receipt? completeSale({required String method, double cash = 0, double? discount}) {
    final lines = cartLines;
    if (lines.isEmpty) return null;
    final sub = cartSubtotal;
    final disc = min(discount ?? cartDiscount, sub);
    final tax = (sub - disc) * taxRate / 100;
    final total = max(0.0, sub - disc + tax);
    final account = currentAccount;
    final number = 'SO-${_stamp(DateTime.now())}-${receiptSeq.toString().padLeft(3, '0')}';
    final receipt = Receipt(
      id: newId('rcp'),
      number: number,
      lines: lines
          .map((l) => ReceiptLine(
                name: l.product.name,
                barcode: l.product.barcode,
                price: l.product.price,
                qty: l.qty,
              ))
          .toList(),
      subtotal: sub,
      discount: disc,
      tax: tax,
      total: total,
      method: method,
      cash: cash,
      change: max(0.0, cash - total),
      costTotal: lines.fold(0.0, (a, l) => a + l.product.cost * l.qty),
      createdAt: DateTime.now(),
      cashierName: account?.name ?? 'ShopOS',
      cashierId: account?.id ?? 'local',
    );
    for (final line in lines) {
      final i = products.indexWhere((p) => p.id == line.product.id);
      if (i >= 0) {
        products[i] = products[i].copyWith(stock: max(0, products[i].stock - line.qty));
      }
    }
    receipts.insert(0, receipt);
    receiptSeq++;
    cart.clear();
    cartDiscount = 0;
    _persist();
    Cloud.upsert('shopos_receipts', {
      'id': receipt.id,
      'shop_id': shopId,
      'number': receipt.number,
      'total': receipt.total,
      'items': receipt.lines.map((l) => l.toJson()).toList(),
      'method': receipt.method,
      'cashier_name': receipt.cashierName,
      'created_at': receipt.createdAt.toIso8601String(),
      'refunded': false,
    });
    return receipt;
  }

  void refund(String receiptId) {
    final i = receipts.indexWhere((r) => r.id == receiptId);
    if (i < 0 || receipts[i].refunded) return;
    final receipt = receipts[i];
    for (final line in receipt.lines) {
      final pi = products.indexWhere((p) => p.barcode == line.barcode || p.name == line.name);
      if (pi >= 0) {
        products[pi] = products[pi].copyWith(stock: products[pi].stock + line.qty);
      }
    }
    receipts[i] = Receipt(
      id: receipt.id,
      number: receipt.number,
      lines: receipt.lines,
      subtotal: receipt.subtotal,
      discount: receipt.discount,
      tax: receipt.tax,
      total: receipt.total,
      method: receipt.method,
      cash: receipt.cash,
      change: receipt.change,
      costTotal: receipt.costTotal,
      createdAt: receipt.createdAt,
      cashierName: receipt.cashierName,
      cashierId: receipt.cashierId,
      refunded: true,
    );
    _persist();
    Cloud.upsert('shopos_receipts', {'id': receipt.id, 'shop_id': shopId, 'refunded': true});
  }

  String _stamp(DateTime d) =>
      '${d.year.toString().substring(2)}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';

  // ---------------------------------------------------------------- expenses

  void addExpense({
    required String title,
    required double amount,
    required String category,
    String note = '',
  }) {
    final expense = Expense(
      id: newId('exp'),
      title: title.trim(),
      amount: amount,
      category: category,
      note: note.trim(),
      createdAt: DateTime.now(),
      byName: currentAccount?.name ?? '',
    );
    expenses.insert(0, expense);
    _persist();
    Cloud.upsert('shopos_expenses', {
      'id': expense.id,
      'shop_id': shopId,
      'title': expense.title,
      'amount': expense.amount,
      'category': expense.category,
      'note': expense.note,
      'created_at': expense.createdAt.toIso8601String(),
      'by_name': expense.byName,
    });
  }

  void deleteExpense(String id) {
    expenses.removeWhere((e) => e.id == id);
    _persist();
  }

  // --------------------------------------------------------------------- chat

  void sendMessage(ChatMessage message) {
    messages.add(message);
    _persist();
    Cloud.upsert('shopos_messages', {
      'id': message.id,
      'shop_id': shopId,
      'author_id': message.authorId,
      'author_name': message.authorName,
      'kind': message.kind.index,
      'text': message.text,
      'media_path': message.mediaPath,
      'seconds': message.seconds,
      'created_at': message.createdAt.toIso8601String(),
    });
  }

  void _receiveRemoteMessage(ChatMessage message) {
    if (message.authorId == currentAccount?.id) return;
    if (messages.any((m) => m.id == message.id)) return;
    messages.add(message);
    _persist();
  }

  Future<void> deleteMessage(String id) async {
    final i = messages.indexWhere((m) => m.id == id);
    if (i < 0) return;
    final removed = messages.removeAt(i);
    if (removed.mediaPath.isNotEmpty) await MediaStore.delete(removed.mediaPath);
    _persist();
    Cloud.remove('shopos_messages', id);
  }

  // -------------------------------------------------------------------- clips

  void addClip(Clip clip) {
    clips.insert(0, clip);
    _persist();
  }

  Future<void> deleteClip(String id) async {
    final i = clips.indexWhere((c) => c.id == id);
    if (i < 0) return;
    final clip = clips.removeAt(i);
    await MediaStore.delete(clip.path);
    _persist();
  }

  // ------------------------------------------------------------------ metrics

  List<Receipt> get liveReceipts => receipts.where((r) => !r.refunded).toList();

  List<Receipt> get receiptsToday {
    final now = DateTime.now();
    return receipts.where((r) => sameDay(r.createdAt, now)).toList();
  }

  double get salesToday => receiptsToday.where((r) => !r.refunded).fold(0.0, (a, r) => a + r.total);
  double get profitToday => receiptsToday.where((r) => !r.refunded).fold(0.0, (a, r) => a + r.profit);
  int get receiptsCountToday => receiptsToday.length;

  double get expensesToday {
    final now = DateTime.now();
    return expenses.where((e) => sameDay(e.createdAt, now)).fold(0.0, (a, e) => a + e.amount);
  }

  double get expensesThisMonth {
    final now = DateTime.now();
    return expenses
        .where((e) => e.createdAt.year == now.year && e.createdAt.month == now.month)
        .fold(0.0, (a, e) => a + e.amount);
  }

  double get salesThisMonth {
    final now = DateTime.now();
    return receipts
        .where((r) => !r.refunded && r.createdAt.year == now.year && r.createdAt.month == now.month)
        .fold(0.0, (a, r) => a + r.total);
  }

  List<Product> get lowStock => products.where((p) => p.low).toList()..sort((a, b) => a.stock.compareTo(b.stock));

  List<DayPoint> get weekSeries {
    final today = DateTime.now();
    final points = <DayPoint>[];
    for (var i = 6; i >= 0; i--) {
      final day = DateTime(today.year, today.month, today.day).subtract(Duration(days: i));
      final total = receipts
          .where((r) => !r.refunded && sameDay(r.createdAt, day))
          .fold(0.0, (a, r) => a + r.total);
      points.add(DayPoint(day: day, total: total));
    }
    return points;
  }

  List<TopSeller> get topSellers {
    final map = <String, TopSeller>{};
    for (final receipt in liveReceipts) {
      for (final line in receipt.lines) {
        final entry = map[line.name] ?? TopSeller(name: line.name, qty: 0, revenue: 0);
        entry.qty += line.qty;
        entry.revenue += line.total;
        map[line.name] = entry;
      }
    }
    final list = map.values.toList()..sort((a, b) => b.qty.compareTo(a.qty));
    return list.take(4).toList();
  }

  int get totalUnits => products.fold(0, (a, p) => a + p.stock);
  double get stockValue => products.fold(0.0, (a, p) => a + p.cost * p.stock);

  // ------------------------------------------------------------- persistence

  void _seed() {
    final samples = <List<Object>>[
      ['Olper\'s Milk 1L', '8964000123456', '', 280.0, 250.0, 24, 'Dairy', 6],
      ['Tapal Danedar 475g', '8964000234567', '', 1450.0, 1320.0, 12, 'Grocery', 4],
      ['Coca-Cola 1.5L', '8964000345678', '', 220.0, 185.0, 30, 'Beverages', 8],
      ['Lays Masala 70g', '8964000456789', '', 120.0, 95.0, 8, 'Snacks', 10],
      ['Surf Excel 1kg', '8964000567890', '', 890.0, 810.0, 6, 'Household', 4],
      ['Daal Chana 1kg', '8964000678901', '', 420.0, 370.0, 18, 'Grocery', 5],
      ['Farm Eggs (dozen)', '8964000789012', '', 360.0, 320.0, 10, 'Dairy', 4],
      ['Sunsilk Shampoo 200ml', '8964000890123', 'SN-HC-2291', 650.0, 560.0, 4, 'Personal care', 5],
    ];
    for (final s in samples) {
      products.add(Product(
        id: newId('prd'),
        name: s[0] as String,
        barcode: s[1] as String,
        serial: s[2] as String,
        price: s[3] as double,
        cost: s[4] as double,
        stock: s[5] as int,
        category: s[6] as String,
        reorderAt: s[7] as int,
      ));
    }
    _persist();
  }

  void _restore(Map<String, dynamic> json) {
    urdu = json['urdu'] as bool? ?? false;
    storeName = json['storeName'] as String? ?? storeName;
    currency = json['currency'] as String? ?? currency;
    uiMode = json['uiMode'] as String? ?? 'auto';
    taxRate = (json['taxRate'] as num? ?? 0).toDouble();
    pinEnabled = json['pinEnabled'] as bool? ?? false;
    pinHash = json['pinHash'] as String? ?? '';
    autoLockMinutes = (json['autoLockMinutes'] as num? ?? 5).toInt();
    receiptSeq = (json['receiptSeq'] as num? ?? 1).toInt();
    shopId = json['shopId'] as String? ?? shopId;
    currentAccountId = json['currentAccountId'] as String?;
    products = _list(json['products']).map(Product.fromJson).toList();
    receipts = _list(json['receipts']).map(Receipt.fromJson).toList();
    expenses = _list(json['expenses']).map(Expense.fromJson).toList();
    messages = _list(json['messages']).map(ChatMessage.fromJson).toList();
    clips = _list(json['clips']).map(Clip.fromJson).toList();
    heldSales = _list(json['heldSales']).map(HeldSale.fromJson).toList();
    accounts = _list(json['accounts']).map(Account.fromJson).toList();
    if (products.isEmpty) _seed();
  }

  List<Map<String, dynamic>> _list(Object? value) {
    if (value is! List) return const [];
    return value.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList();
  }

  Map<String, dynamic> _toJson() => {
    'urdu': urdu,
    'storeName': storeName,
    'currency': currency,
    'uiMode': uiMode,
    'taxRate': taxRate,
    'pinEnabled': pinEnabled,
    'pinHash': pinHash,
    'autoLockMinutes': autoLockMinutes,
    'receiptSeq': receiptSeq,
    'shopId': shopId,
    'currentAccountId': currentAccountId,
    'products': products.map((p) => p.toJson()).toList(),
    'receipts': receipts.map((r) => r.toJson()).toList(),
    'expenses': expenses.map((e) => e.toJson()).toList(),
    'messages': messages.map((m) => m.toJson()).toList(),
    'clips': clips.map((c) => c.toJson()).toList(),
    'heldSales': heldSales.map((s) => s.toJson()).toList(),
    'accounts': accounts.map((a) => a.toJson()).toList(),
  };

  void _persist() {
    notifyListeners();
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 150), () async {
      await _prefs.setString(_key, jsonEncode(_toJson()));
    });
  }

  Future<void> resetEverything() async {
    products.clear();
    receipts.clear();
    expenses.clear();
    messages.clear();
    for (final clip in clips) {
      await MediaStore.delete(clip.path);
    }
    clips.clear();
    heldSales.clear();
    cart.clear();
    accounts.clear();
    currentAccountId = null;
    pinEnabled = false;
    pinHash = '';
    receiptSeq = 1;
    _seed();
  }

  T? _firstOrNull<T>(Iterable<T> items) {
    for (final item in items) {
      return item;
    }
    return null;
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    super.dispose();
  }
}

class DayPoint {
  final DateTime day;
  final double total;
  DayPoint({required this.day, required this.total});
}

class TopSeller {
  final String name;
  int qty;
  double revenue;
  TopSeller({required this.name, required this.qty, required this.revenue});
}
