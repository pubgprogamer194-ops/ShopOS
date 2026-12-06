import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../format.dart';
import '../models.dart';
import '../scope.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/kit.dart';
import '../widgets/product_editor.dart';
import '../widgets/receipt_paper.dart';
import 'scanner_sheet.dart';

class SellScreen extends StatefulWidget {
  const SellScreen({super.key});

  @override
  State<SellScreen> createState() => _SellScreenState();
}

class _SellScreenState extends State<SellScreen> {
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  String _category = '';

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    final code = await showScanner(context);
    if (code != null && mounted) await _handleCode(code);
  }

  Future<void> _handleCode(String code) async {
    final shop = context.shop;
    final s = S(shop.urdu);
    final product = shop.findByCode(code);
    if (product != null) {
      shop.addToCart(product);
      HapticFeedback.mediumImpact();
      _search.clear();
      setState(() {});
      shopToast(context, '${product.name} · ${money(product.price, shop.currency)}', icon: Icons.add_shopping_cart_rounded);
      return;
    }
    await showShopSheet<void>(
      context,
      maxWidth: 420,
      builder: (c) => SheetFrame(
        title: s.t('scanNotFound'),
        subtitle: code,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PrimaryButton(
              label: s.t('addAsNew'),
              icon: Icons.add_rounded,
              expand: true,
              onPressed: () {
                Navigator.of(c).pop();
                showProductEditor(context, initialBarcode: code);
              },
            ),
            const SizedBox(height: 10),
            GhostButton(
              label: s.t('cancel'),
              expand: true,
              onPressed: () => Navigator.of(c).pop(),
            ),
          ],
        ),
      ),
    );
  }

  void _submitSearch(String value) {
    final shop = context.shop;
    final code = value.trim();
    if (code.isEmpty) return;
    final exact = shop.findByCode(code);
    if (exact != null) {
      shop.addToCart(exact);
      HapticFeedback.selectionClick();
      _search.clear();
      setState(() {});
      return;
    }
    final results = shop.search(code);
    if (results.length == 1) {
      shop.addToCart(results.first);
      HapticFeedback.selectionClick();
      _search.clear();
      setState(() {});
    }
  }

  Future<void> _showHeld() async {
    final shop = context.shop;
    final s = S(shop.urdu);
    await showShopSheet<void>(
      context,
      maxWidth: 460,
      builder: (c) => SheetFrame(
        title: s.t('held'),
        subtitle: s.t('saleHeld'),
        child: shop.heldSales.isEmpty
            ? EmptyState(icon: Icons.pause_circle_outline_rounded, title: s.t('held'), compact: true)
            : Column(
                children: [
                  for (final sale in shop.heldSales)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Panel(
                        color: Colors.white.withValues(alpha: 0.025),
                        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${sale.items.values.fold(0, (a, b) => a + b)} ${s.t('items')}',
                                    style: Ty.body(12.5, color: Tok.text, weight: FontWeight.w500),
                                  ),
                                  Text(clockLabel(sale.createdAt), style: Ty.body(10.5, color: Tok.textFaint)),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                shop.resumeHeld(sale.id);
                                Navigator.of(c).pop();
                              },
                              style: TextButton.styleFrom(foregroundColor: Tok.brass),
                              child: Text(s.t('resume'), style: Ty.body(11.5, color: Tok.brass, weight: FontWeight.w600)),
                            ),
                            IconSquare(
                              icon: Icons.close_rounded,
                              size: 28,
                              onTap: () => shop.deleteHeld(sale.id),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shop = context.shop;
    final s = S(shop.urdu);
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 1080;
    final pad = wide ? 26.0 : 16.0;

    if (wide) {
      return Padding(
        padding: EdgeInsets.fromLTRB(pad, 16, pad, 22),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: _browser(context, s, wide: true)),
            const SizedBox(width: 16),
            SizedBox(
              width: 404,
              child: Panel(
                padding: EdgeInsets.zero,
                child: CartPanel(scrollable: true),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(pad, 8, pad, 12),
            child: _browser(context, s, wide: false, shrink: true),
          ),
        ),
        if (shop.cart.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: PrimaryButton(
              label: '${s.t('cart')} · ${money(shop.cartTotal, shop.currency)}',
              icon: Icons.shopping_bag_outlined,
              expand: true,
              height: 48,
              onPressed: () => showShopSheet<void>(
                context,
                maxWidth: 520,
                builder: (c) => SheetFrame(
                  title: s.t('cart'),
                  child: CartPanel(scrollable: false),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _browser(BuildContext context, S s, {required bool wide, bool shrink = false}) {
    final shop = context.shop;
    final query = _search.text.trim();
    final products = shop
        .search(query)
        .where((p) => _category.isEmpty || p.category == _category)
        .toList();

    final searchBar = Container(
      decoration: BoxDecoration(
        color: Tok.bgRaised,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Tok.lineStrong),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 20, offset: Offset(0, 8))],
      ),
      padding: const EdgeInsets.fromLTRB(14, 2, 6, 2),
      child: Row(
        children: [
          const Icon(Icons.search_rounded, size: 19, color: Tok.textFaint),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _search,
              focusNode: _searchFocus,
              autofocus: wide,
              textInputAction: TextInputAction.search,
              onChanged: (_) => setState(() {}),
              onSubmitted: _submitSearch,
              style: Ty.body(14, color: Tok.text, urdu: s.ur),
              decoration: InputDecoration(
                hintText: s.t('searchScan'),
                hintStyle: Ty.body(13, color: Tok.textFaint, urdu: s.ur),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 17),
              ),
            ),
          ),
          if (wide) ...[
            const Kbd(label: 'Enter'),
            const SizedBox(width: 8),
          ],
          IconSquare(
            icon: Icons.qr_code_scanner_rounded,
            size: 40,
            active: true,
            tooltip: s.t('scanBarcode'),
            onTap: _scan,
          ),
          const SizedBox(width: 4),
        ],
      ),
    );

    final filters = <String>['', ...shop.categories];
    final pills = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final category in filters)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: Pill(
                label: category.isEmpty ? s.t('allCategories') : category,
                selected: _category == category,
                onTap: () => setState(() => _category = category),
              ),
            ),
        ],
      ),
    );

    final grid = products.isEmpty
        ? Padding(
            padding: const EdgeInsets.symmetric(vertical: 36),
            child: Column(
              children: [
                EmptyState(
                  icon: Icons.search_off_rounded,
                  title: s.t('noResults'),
                  body: query.isEmpty ? null : query,
                ),
                if (query.isNotEmpty)
                  GhostButton(
                    label: s.t('addAsNew'),
                    icon: Icons.add_rounded,
                    onPressed: () => showProductEditor(context, initialBarcode: query, initialName: query),
                  ),
              ],
            ),
          )
        : LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 900
                  ? (constraints.maxWidth / 230).floor().clamp(2, 4)
                  : 2;
              return GridView.builder(
                shrinkWrap: shrink,
                physics: shrink ? const NeverScrollableScrollPhysics() : null,
                padding: EdgeInsets.zero,
                itemCount: products.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  mainAxisExtent: wide ? 116 : 106,
                ),
                itemBuilder: (context, index) => _ProductTile(
                  product: products[index],
                  currency: shop.currency,
                  urdu: s.ur,
                  onTap: () {
                    context.shop.addToCart(products[index]);
                    HapticFeedback.selectionClick();
                    setState(() {});
                  },
                ),
              );
            },
          );

    final heldButton = shop.heldSales.isEmpty
        ? const SizedBox.shrink()
        : IconSquare(
            icon: Icons.pause_circle_outline_rounded,
            size: 38,
            tooltip: s.t('held'),
            onTap: _showHeld,
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        searchBar,
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: pills),
            heldButton,
            const SizedBox(width: 6),
            if (wide)
              GhostButton(
                label: s.t('addProduct'),
                icon: Icons.add_rounded,
                height: 36,
                onPressed: () => showProductEditor(context),
              ),
            if (!wide) const SizedBox(width: 4),
            if (!wide)
              IconSquare(
                icon: Icons.add_rounded,
                size: 36,
                tooltip: s.t('addProduct'),
                onTap: () => showProductEditor(context),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (shrink) grid else Expanded(child: grid),
      ],
    );
  }
}

class _ProductTile extends StatefulWidget {
  const _ProductTile({
    required this.product,
    required this.currency,
    required this.urdu,
    required this.onTap,
  });

  final Product product;
  final String currency;
  final bool urdu;
  final VoidCallback onTap;

  @override
  State<_ProductTile> createState() => _ProductTileState();
}

class _ProductTileState extends State<_ProductTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final out = product.stock <= 0;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedScale(
        scale: _hover ? 1.012 : 1,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        child: Panel(
          onTap: out ? null : widget.onTap,
          padding: const EdgeInsets.fromLTRB(13, 12, 13, 11),
          color: out ? Tok.surface.withValues(alpha: 0.45) : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Ty.body(
                        12.5,
                        color: out ? Tok.textFaint : Tok.text,
                        weight: FontWeight.w600,
                        height: 1.25,
                        urdu: widget.urdu,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: out ? Tok.coral.withValues(alpha: 0.14) : Tok.brass.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Icon(
                      out ? Icons.block_rounded : Icons.add_rounded,
                      size: 14,
                      color: out ? Tok.coral : Tok.brass,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Text(
                      money(product.price, widget.currency),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Ty.mono(13.5, color: out ? Tok.textFaint : Tok.text, weight: FontWeight.w600),
                    ),
                  ),
                  Text(
                    out ? '0' : '${product.stock}',
                    style: Ty.mono(10.5, color: product.low ? Tok.coral : Tok.textFaint),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                product.category,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Ty.body(10, color: Tok.textFaint),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CartPanel extends StatefulWidget {
  const CartPanel({super.key, required this.scrollable});

  final bool scrollable;

  @override
  State<CartPanel> createState() => _CartPanelState();
}

class _CartPanelState extends State<CartPanel> {
  final _cash = TextEditingController();
  final _discount = TextEditingController();

  @override
  void dispose() {
    _cash.dispose();
    _discount.dispose();
    super.dispose();
  }

  Future<void> _checkout() async {
    final shop = context.shop;
    final s = S(shop.urdu);
    if (shop.cart.isEmpty) return;
    final total = shop.cartTotal;
    final method = shop.cartMethod;
    final cash = method == 'cash' ? (double.tryParse(_cash.text.replaceAll(',', '')) ?? total) : total;
    if (method == 'cash' && cash < total) {
      shopToast(context, s.ur ? 'نقد رقم کل سے کم ہے' : 'Cash received is less than the total', error: true);
      return;
    }
    final receipt = shop.completeSale(method: method, cash: cash);
    if (receipt == null) return;
    _cash.clear();
    _discount.clear();
    HapticFeedback.mediumImpact();
    if (mounted) await showReceipt(context, receipt);
  }

  @override
  Widget build(BuildContext context) {
    final shop = context.shop;
    final s = S(shop.urdu);
    final lines = shop.cartLines;
    final currency = shop.currency;

    final header = Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.t('cart'), style: Ty.display(16, spacing: -0.4, urdu: s.ur)),
                const SizedBox(height: 2),
                Text(
                  '${shop.cartCount} ${s.t('items')}',
                  style: Ty.body(10.5, color: Tok.textFaint, urdu: s.ur),
                ),
              ],
            ),
          ),
          if (lines.isNotEmpty)
            IconSquare(
              icon: Icons.delete_sweep_outlined,
              size: 32,
              tooltip: s.t('remove'),
              onTap: shop.clearCart,
            ),
        ],
      ),
    );

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (lines.isEmpty)
          EmptyState(
            icon: Icons.shopping_basket_outlined,
            title: s.t('emptyCart'),
            body: s.t('emptyCartSub'),
            compact: !widget.scrollable,
          )
        else ...[
          for (final line in lines)
            _CartLineRow(
              line: line,
              currency: currency,
              urdu: s.ur,
              onMinus: () => shop.setQty(line.product.id, line.qty - 1),
              onPlus: () => shop.setQty(line.product.id, line.qty + 1),
              onRemove: () => shop.setQty(line.product.id, 0),
            ),
          const Divider(height: 18, color: Tok.line),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _discount,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    onSubmitted: (v) => shop.setCartDiscount(double.tryParse(v) ?? 0),
                    style: Ty.body(12, color: Tok.text),
                    decoration: InputDecoration(
                      hintText: s.t('discount'),
                      hintStyle: Ty.body(11.5, color: Tok.textFaint),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      isDense: true,
                      prefixIcon: const Icon(Icons.percent_rounded, size: 14, color: Tok.textFaint),
                      prefixIconConstraints: const BoxConstraints(minWidth: 30),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconSquare(
                  icon: Icons.check_rounded,
                  size: 36,
                  onTap: () => shop.setCartDiscount(double.tryParse(_discount.text) ?? 0),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                for (final method in ['cash', 'card', 'online'])
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 7),
                    child: Pill(
                      label: s.t(method),
                      selected: shop.cartMethod == method,
                      onTap: () => shop.setCartMethod(method),
                    ),
                  ),
              ],
            ),
          ),
          if (shop.cartMethod == 'cash')
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
              child: TextField(
                controller: _cash,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
                style: Ty.mono(13, color: Tok.text),
                decoration: InputDecoration(
                  hintText: '${s.t('cashReceived')} · ${plainNumber(shop.cartTotal)}',
                  hintStyle: Ty.body(11.5, color: Tok.textFaint),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  prefixIcon: const Icon(Icons.payments_outlined, size: 16, color: Tok.textFaint),
                ),
              ),
            ),
          if (shop.cartMethod == 'cash')
            Builder(
              builder: (context) {
                final cash = double.tryParse(_cash.text.replaceAll(',', ''));
                if (cash == null || cash <= 0) return const SizedBox(height: 8);
                final change = cash - shop.cartTotal;
                return Padding(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
                  child: Row(
                    children: [
                      Text(s.t('change'), style: Ty.body(11, color: Tok.textFaint)),
                      const SizedBox(width: 8),
                      Text(
                        money(change, currency),
                        style: Ty.mono(11.5, color: change < 0 ? Tok.coral : Tok.mint, weight: FontWeight.w600),
                      ),
                    ],
                  ),
                );
              },
            ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
            decoration: const BoxDecoration(border: Border(top: BorderSide(color: Tok.line))),
            child: Column(
              children: [
                _totalRow(s.t('subtotal'), money(shop.cartSubtotal, currency)),
                if (shop.cartDiscountApplied > 0)
                  _totalRow(s.t('discount'), '−${money(shop.cartDiscountApplied, currency)}', color: Tok.mint),
                if (shop.taxRate > 0) _totalRow(s.t('tax'), money(shop.cartTax, currency)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.t('total'),
                        style: Ty.body(12.5, color: Tok.textDim, weight: FontWeight.w500, urdu: s.ur),
                      ),
                    ),
                    Text(
                      money(shop.cartTotal, currency),
                      style: Ty.mono(20, color: Tok.brassBright, weight: FontWeight.w600),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                PrimaryButton(
                  label: s.t('completeSale'),
                  icon: Icons.check_circle_outline_rounded,
                  expand: true,
                  height: 50,
                  onPressed: _checkout,
                ),
                const SizedBox(height: 8),
                GhostButton(
                  label: s.t('hold'),
                  icon: Icons.pause_circle_outline_rounded,
                  expand: true,
                  height: 38,
                  onPressed: () {
                    context.shop.holdSale();
                    shopToast(context, s.t('heldSaved'));
                  },
                ),
              ],
            ),
          ),
        ],
      ],
    );

    if (!widget.scrollable) {
      return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, children: [header, body]),
      );
    }
    return Column(
      children: [
        header,
        const Divider(height: 1, color: Tok.line),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(top: 10),
            child: body,
          ),
        ),
      ],
    );
  }

  Widget _totalRow(String label, String value, {Color color = Tok.textDim}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: Ty.body(11.5, color: Tok.textFaint))),
          Text(value, style: Ty.mono(11.5, color: color, weight: FontWeight.w500)),
        ],
      ),
    );
  }
}

class _CartLineRow extends StatelessWidget {
  const _CartLineRow({
    required this.line,
    required this.currency,
    required this.urdu,
    required this.onMinus,
    required this.onPlus,
    required this.onRemove,
  });

  final CartLine line;
  final String currency;
  final bool urdu;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 7, 12, 7),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  line.product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Ty.body(12, color: Tok.text, weight: FontWeight.w500, urdu: urdu),
                ),
                const SizedBox(height: 2),
                Text(
                  money(line.total, currency),
                  style: Ty.mono(10.5, color: Tok.textFaint),
                ),
              ],
            ),
          ),
          _step(Icons.remove_rounded, onMinus),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              '${line.qty}',
              style: Ty.mono(12, color: Tok.text, weight: FontWeight.w600),
            ),
          ),
          _step(Icons.add_rounded, onPlus),
          const SizedBox(width: 4),
          IconSquare(icon: Icons.close_rounded, size: 26, onTap: onRemove),
        ],
      ),
    );
  }

  Widget _step(IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.white.withValues(alpha: 0.04),
      borderRadius: BorderRadius.circular(7),
      child: InkWell(
        borderRadius: BorderRadius.circular(7),
        onTap: onTap,
        child: SizedBox(
          width: 24,
          height: 24,
          child: Icon(icon, size: 13, color: Tok.textDim),
        ),
      ),
    );
  }
}
