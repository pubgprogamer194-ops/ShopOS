import 'package:flutter/material.dart';

import '../format.dart';
import '../models.dart';
import '../scope.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/kit.dart';
import '../widgets/product_editor.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final _search = TextEditingController();
  String _category = '';
  bool _lowOnly = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shop = context.shop;
    final s = S(shop.urdu);
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 900;
    final pad = wide ? 26.0 : 16.0;

    var items = shop.search(_search.text);
    if (_category.isNotEmpty) items = items.where((p) => p.category == _category).toList();
    if (_lowOnly) items = items.where((p) => p.low).toList();

    final toolbar = Row(
      children: [
        Expanded(
          child: TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            style: Ty.body(13.5, color: Tok.text, urdu: s.ur),
            decoration: InputDecoration(
              hintText: s.t('searchProducts'),
              hintStyle: Ty.body(12.5, color: Tok.textFaint, urdu: s.ur),
              prefixIcon: const Icon(Icons.search_rounded, size: 18, color: Tok.textFaint),
              isDense: true,
            ),
          ),
        ),
        const SizedBox(width: 10),
        PrimaryButton(
          label: wide ? s.t('addProduct') : '',
          icon: Icons.add_rounded,
          height: 44,
          onPressed: () => showProductEditor(context),
        ),
      ],
    );

    final summary = Row(
      children: [
        _chip(icon: Icons.inventory_2_outlined, label: '${shop.products.length} ${s.t('products')}'),
        const SizedBox(width: 8),
        _chip(icon: Icons.widgets_outlined, label: '${shop.totalUnits} ${s.t('units')}'),
        const SizedBox(width: 8),
        _chip(icon: Icons.account_balance_wallet_outlined, label: money(shop.stockValue, shop.currency)),
        const Spacer(),
        Pill(
          label: s.t('lowStock'),
          icon: Icons.warning_amber_rounded,
          selected: _lowOnly,
          color: Tok.coral,
          onTap: () => setState(() => _lowOnly = !_lowOnly),
        ),
      ],
    );

    final filters = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final category in ['', ...shop.categories])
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

    return Padding(
      padding: EdgeInsets.fromLTRB(pad, 14, pad, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          toolbar,
          const SizedBox(height: 12),
          summary,
          const SizedBox(height: 12),
          filters,
          const SizedBox(height: 12),
          Expanded(
            child: items.isEmpty
                ? EmptyState(
                    icon: Icons.inventory_2_outlined,
                    title: s.t('noResults'),
                    body: s.t('searchProducts'),
                    action: GhostButton(
                      label: s.t('addProduct'),
                      icon: Icons.add_rounded,
                      onPressed: () => showProductEditor(context),
                    ),
                  )
                : wide
                    ? _desktopList(items, s, shop.currency)
                    : _mobileList(items, s, shop.currency),
          ),
        ],
      ),
    );
  }

  Widget _chip({required IconData icon, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Tok.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12.5, color: Tok.textFaint),
          const SizedBox(width: 6),
          Text(label, style: Ty.mono(10, color: Tok.textDim)),
        ],
      ),
    );
  }

  Widget _desktopList(List<Product> items, S s, String currency) {
    return Panel(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Tok.line))),
            child: Row(
              children: [
                Expanded(flex: 4, child: _head(s.t('productName'))),
                Expanded(flex: 2, child: _head(s.t('category'))),
                Expanded(flex: 3, child: _head(s.t('barcode'))),
                Expanded(flex: 2, child: _head(s.t('price'), align: TextAlign.end)),
                Expanded(flex: 2, child: _head(s.t('stock'), align: TextAlign.end)),
                const SizedBox(width: 76),
              ],
            ),
          ),
          Expanded(
            child: Scrollbar(
              child: ListView.separated(
                padding: const EdgeInsets.only(bottom: 12),
                itemCount: items.length,
                separatorBuilder: (_, __) => const Divider(height: 1, color: Tok.line),
                itemBuilder: (context, index) {
                  final p = items[index];
                  return InkWell(
                    onTap: () => showProductEditor(context, product: p),
                    hoverColor: Colors.white.withValues(alpha: 0.02),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 4,
                            child: Row(
                              children: [
                                Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    color: Tok.brass.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: Tok.line),
                                  ),
                                  child: const Icon(Icons.inventory_2_outlined, size: 14, color: Tok.brass),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    p.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Ty.body(12.5, color: Tok.text, weight: FontWeight.w500, urdu: s.ur),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(flex: 2, child: Text(p.category, style: Ty.body(11.5, color: Tok.textFaint))),
                          Expanded(
                            flex: 3,
                            child: Text(
                              p.barcode.isEmpty ? p.serial : p.barcode,
                              style: Ty.mono(10.5, color: Tok.textFaint),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              money(p.price, currency),
                              textAlign: TextAlign.end,
                              style: Ty.mono(11.5, color: Tok.text, weight: FontWeight.w500),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: Tag(
                                text: '${p.stock}',
                                color: p.stock <= 0 ? Tok.coral : (p.low ? Tok.brass : Tok.mint),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconSquare(
                            icon: Icons.add_rounded,
                            size: 28,
                            tooltip: s.t('restock'),
                            onTap: () => context.shop.restock(p.id, 1),
                          ),
                          const SizedBox(width: 4),
                          IconSquare(
                            icon: Icons.edit_outlined,
                            size: 28,
                            tooltip: s.t('edit'),
                            onTap: () => showProductEditor(context, product: p),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _head(String text, {TextAlign align = TextAlign.start}) => Text(
        text,
        textAlign: align,
        style: Ty.body(10.5, color: Tok.textFaint, weight: FontWeight.w600),
      );

  Widget _mobileList(List<Product> items, S s, String currency) {
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final p = items[index];
        return Panel(
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
          onTap: () => showProductEditor(context, product: p),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Ty.body(13, color: Tok.text, weight: FontWeight.w500, urdu: s.ur),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${p.category} · ${p.barcode.isEmpty ? p.serial : p.barcode}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Ty.mono(10, color: Tok.textFaint),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(money(p.price, currency), style: Ty.mono(12.5, color: Tok.text, weight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Tag(
                    text: '${p.stock} ${s.t('units')}',
                    color: p.stock <= 0 ? Tok.coral : (p.low ? Tok.brass : Tok.mint),
                  ),
                ],
              ),
              const SizedBox(width: 4),
              IconSquare(
                icon: Icons.add_rounded,
                size: 30,
                onTap: () => context.shop.restock(p.id, 1),
              ),
            ],
          ),
        );
      },
    );
  }
}
