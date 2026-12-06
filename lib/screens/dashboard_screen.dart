import 'package:flutter/material.dart';

import '../format.dart';
import '../scope.dart';
import '../shell.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/kit.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onOpen});

  final ValueChanged<ShopTab> onOpen;

  @override
  Widget build(BuildContext context) {
    final shop = context.shop;
    final s = S(shop.urdu);
    final wide = MediaQuery.sizeOf(context).width >= 1080;

    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final yesterdayTotal = shop.receipts
        .where((r) => !r.refunded && sameDay(r.createdAt, yesterday))
        .fold(0.0, (a, r) => a + r.total);
    final trend = yesterdayTotal <= 0 ? 0.0 : ((shop.salesToday - yesterdayTotal) / yesterdayTotal) * 100;

    final kpis = _KpiGrid(
      children: [
        StatTile(
          label: s.t('salesToday'),
          value: shop.salesToday.toStringAsFixed(0),
          amount: true,
          currency: shop.currency,
          icon: Icons.trending_up_rounded,
          accent: Tok.brass,
          trend: trend,
          caption: trend == 0 ? s.t('today') : '${trend >= 0 ? '+' : ''}${trend.toStringAsFixed(0)}% ${s.ur ? 'کل سے' : 'vs yesterday'}',
        ),
        StatTile(
          label: s.t('receiptsToday'),
          value: '${shop.receiptsCountToday}',
          icon: Icons.receipt_long_outlined,
          accent: Tok.sky,
          caption: '${s.t('profitShort')} ${money(shop.profitToday, shop.currency)}',
        ),
        StatTile(
          label: s.t('expensesToday'),
          value: shop.expensesToday.toStringAsFixed(0),
          amount: true,
          currency: shop.currency,
          icon: Icons.payments_outlined,
          accent: Tok.coral,
          caption: '${s.t('netToday')}: ${money(shop.salesToday - shop.expensesToday, shop.currency)}',
        ),
        StatTile(
          label: s.t('lowStock'),
          value: '${shop.lowStock.length}',
          icon: Icons.inventory_2_outlined,
          accent: Tok.mint,
          caption: '${shop.products.length} ${s.t('products')} · ${shop.totalUnits} ${s.t('units')}',
          onTap: () => onOpen(ShopTab.stock),
        ),
      ],
    );

    final quick = _QuickActions(s: s, onOpen: onOpen);

    final chart = Panel(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(
            title: s.t('thisWeek'),
            hint: shop.weekSeries.isEmpty
                ? null
                : '${money(shop.weekSeries.fold(0.0, (a, p) => a + p.total), shop.currency)} ${s.ur ? 'کل' : 'total'}',
            action: Tag(
              text: '${money(shop.salesThisMonth, shop.currency)} ${s.ur ? 'اس ماہ' : 'this month'}',
              color: Tok.brass,
            ),
          ),
          const SizedBox(height: 18),
          WeekBars(
            values: shop.weekSeries.map((p) => p.total).toList(),
            labels: shop.weekSeries.map((p) => shortDay(p.day)).toList(),
            height: wide ? 150 : 120,
          ),
        ],
      ),
    );

    final lowPanel = Panel(
      padding: const EdgeInsets.fromLTRB(18, 16, 14, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(
            title: s.t('lowStockItems'),
            action: IconSquare(
              icon: Icons.arrow_forward_rounded,
              size: 30,
              onTap: () => onOpen(ShopTab.stock),
            ),
          ),
          const SizedBox(height: 10),
          if (shop.lowStock.isEmpty)
            EmptyState(icon: Icons.check_circle_outline_rounded, title: s.t('allStocked'), compact: true)
          else
            for (final product in shop.lowStock.take(4))
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Ty.body(12.5, color: Tok.text, weight: FontWeight.w500),
                          ),
                          Text(
                            '${product.stock} ${s.t('units')} · ${product.category}',
                            style: Ty.body(10.5, color: Tok.textFaint),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => shop.restock(product.id, 12),
                      style: TextButton.styleFrom(
                        foregroundColor: Tok.brass,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(0, 32),
                      ),
                      child: Text('+12', style: Ty.mono(11, color: Tok.brass, weight: FontWeight.w600)),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );

    final sellers = Panel(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(title: s.t('topProducts')),
          const SizedBox(height: 12),
          if (shop.topSellers.isEmpty)
            EmptyState(icon: Icons.insights_rounded, title: s.t('noSalesYet'), compact: true)
          else
            for (final item in shop.topSellers)
              Padding(
                padding: const EdgeInsets.only(bottom: 11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Ty.body(12, color: Tok.text, weight: FontWeight.w500),
                          ),
                        ),
                        Text(
                          '${item.qty}×',
                          style: Ty.mono(10.5, color: Tok.textDim, weight: FontWeight.w500),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final max = shop.topSellers.first.qty;
                          final width = max <= 0 ? 0.0 : (item.qty / max) * constraints.maxWidth;
                          return Stack(
                            children: [
                              Container(height: 4, color: Colors.white.withValues(alpha: 0.05)),
                              TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0, end: width),
                                duration: const Duration(milliseconds: 700),
                                curve: Curves.easeOutCubic,
                                builder: (context, value, _) => Container(
                                  height: 4,
                                  width: value,
                                  decoration: BoxDecoration(
                                    gradient: Tok.brassGradient,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );

    final recent = Panel(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(
            title: s.t('recentReceipts'),
            action: TextButton(
              onPressed: () => onOpen(ShopTab.receipts),
              style: TextButton.styleFrom(foregroundColor: Tok.brass),
              child: Text(s.t('navReceipts'), style: Ty.body(11.5, color: Tok.brass, weight: FontWeight.w500)),
            ),
          ),
          const SizedBox(height: 6),
          if (shop.receipts.isEmpty)
            EmptyState(icon: Icons.receipt_long_outlined, title: s.t('noReceipts'), compact: true)
          else
            for (final receipt in shop.receipts.take(5))
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => onOpen(ShopTab.receipts),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 2),
                  child: Row(
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.035),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Tok.line),
                        ),
                        child: const Icon(Icons.receipt_outlined, size: 14, color: Tok.textFaint),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              receipt.number,
                              style: Ty.mono(11, color: Tok.text, weight: FontWeight.w500),
                            ),
                            Text(
                              '${clockLabel(receipt.createdAt)} · ${receipt.qty} ${s.t('items')}',
                              style: Ty.body(10.5, color: Tok.textFaint),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        money(receipt.total, shop.currency),
                        style: Ty.mono(12, color: Tok.text, weight: FontWeight.w500),
                      ),
                      if (receipt.refunded)
                        const Padding(
                          padding: EdgeInsetsDirectional.only(start: 8),
                          child: Tag(text: 'REFUND', color: Tok.coral),
                        ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(wide ? 26 : 16, 14, wide ? 26 : 16, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1380),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Reveal(child: kpis),
              const SizedBox(height: 14),
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 7,
                      child: Column(
                        children: [
                          Reveal(delay: 80, child: chart),
                          const SizedBox(height: 14),
                          Reveal(delay: 200, child: recent),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      flex: 4,
                      child: Column(
                        children: [
                          Reveal(delay: 140, child: quick),
                          const SizedBox(height: 14),
                          Reveal(delay: 220, child: lowPanel),
                          const SizedBox(height: 14),
                          Reveal(delay: 280, child: sellers),
                        ],
                      ),
                    ),
                  ],
                )
              else ...[
                Reveal(delay: 70, child: quick),
                const SizedBox(height: 14),
                Reveal(delay: 120, child: chart),
                const SizedBox(height: 14),
                Reveal(delay: 160, child: lowPanel),
                const SizedBox(height: 14),
                Reveal(delay: 200, child: sellers),
                const SizedBox(height: 14),
                Reveal(delay: 240, child: recent),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1060 ? 4 : 2;
        const gap = 11.0;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final child in children) SizedBox(width: width, child: child),
          ],
        );
      },
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.s, required this.onOpen});

  final S s;
  final ValueChanged<ShopTab> onOpen;

  @override
  Widget build(BuildContext context) {
    return Panel(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          _action(
            context,
            icon: Icons.qr_code_scanner_rounded,
            label: s.t('newSale'),
            accent: Tok.brass,
            onTap: () => onOpen(ShopTab.sell),
          ),
          _action(
            context,
            icon: Icons.add_box_outlined,
            label: s.t('addProduct'),
            accent: Tok.sky,
            onTap: () => onOpen(ShopTab.stock),
          ),
          _action(
            context,
            icon: Icons.payments_outlined,
            label: s.t('addExpense'),
            accent: Tok.coral,
            onTap: () => onOpen(ShopTab.expenses),
          ),
        ],
      ),
    );
  }

  Widget _action(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Column(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: accent.withValues(alpha: 0.25)),
                ),
                child: Icon(icon, size: 18, color: accent),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Ty.body(10.5, color: Tok.textDim, weight: FontWeight.w500, urdu: s.ur),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
