import 'package:flutter/material.dart';

import '../format.dart';
import '../models.dart';
import '../scope.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/kit.dart';
import '../widgets/receipt_paper.dart';

class ReceiptsScreen extends StatefulWidget {
  const ReceiptsScreen({super.key});

  @override
  State<ReceiptsScreen> createState() => _ReceiptsScreenState();
}

class _ReceiptsScreenState extends State<ReceiptsScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _refund(Receipt receipt) async {
    final s = S(context.urdu);
    final ok = await shopConfirm(
      context,
      title: s.t('refund'),
      body: s.t('refundConfirm'),
      confirm: s.t('refund'),
      danger: true,
    );
    if (!ok || !mounted) return;
    context.shop.refund(receipt.id);
    shopToast(context, s.t('refunded'), icon: Icons.undo_rounded);
  }

  @override
  Widget build(BuildContext context) {
    final shop = context.shop;
    final s = S(shop.urdu);
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final pad = wide ? 26.0 : 16.0;

    final query = _search.text.trim().toLowerCase();
    final items = shop.receipts.where((r) {
      if (query.isEmpty) return true;
      return r.number.toLowerCase().contains(query) ||
          r.cashierName.toLowerCase().contains(query) ||
          r.lines.any((l) => l.name.toLowerCase().contains(query));
    }).toList();

    final grouped = <String, List<Receipt>>{};
    for (final receipt in items) {
      final key = dayHeading(receipt.createdAt, s.ur);
      grouped.putIfAbsent(key, () => []).add(receipt);
    }

    final listChildren = <Widget>[];
    grouped.forEach((heading, receipts) {
      listChildren.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 14, 2, 8),
          child: Text(heading, style: Ty.body(11, color: Tok.textFaint, weight: FontWeight.w600)),
        ),
      );
      for (final receipt in receipts) {
        listChildren.add(Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _ReceiptRow(
            receipt: receipt,
            currency: shop.currency,
            s: s,
            onOpen: () => showReceipt(context, receipt),
            onRefund: receipt.refunded ? null : () => _refund(receipt),
          ),
        ));
      }
    });

    return Padding(
      padding: EdgeInsets.fromLTRB(pad, 14, pad, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  style: Ty.body(13.5, color: Tok.text, urdu: s.ur),
                  decoration: InputDecoration(
                    hintText: s.t('searchReceipts'),
                    hintStyle: Ty.body(12.5, color: Tok.textFaint, urdu: s.ur),
                    prefixIcon: const Icon(Icons.search_rounded, size: 18, color: Tok.textFaint),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _miniStat(
                  s.t('salesToday'),
                  money(shop.salesToday, shop.currency),
                  Icons.trending_up_rounded,
                  Tok.brass,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _miniStat(
                  s.t('receiptsToday'),
                  '${shop.receiptsCountToday}',
                  Icons.receipt_long_outlined,
                  Tok.sky,
                ),
              ),
              if (wide) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: _miniStat(
                    s.t('thisWeek'),
                    money(shop.weekSeries.fold(0.0, (a, p) => a + p.total), shop.currency),
                    Icons.view_week_outlined,
                    Tok.mint,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: items.isEmpty
                ? EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: s.t('noReceipts'),
                    body: s.t('emptyCartSub'),
                  )
                : Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1100),
                      child: ListView(
                        padding: const EdgeInsets.only(bottom: 24),
                        children: listChildren,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _miniStat(String label, String value, IconData icon, Color accent) {
    return Panel(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 15, color: accent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: Ty.body(10.5, color: Tok.textFaint)),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(value, style: Ty.mono(13.5, color: Tok.text, weight: FontWeight.w600)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  const _ReceiptRow({
    required this.receipt,
    required this.currency,
    required this.s,
    required this.onOpen,
    required this.onRefund,
  });

  final Receipt receipt;
  final String currency;
  final S s;
  final VoidCallback onOpen;
  final VoidCallback? onRefund;

  @override
  Widget build(BuildContext context) {
    return Panel(
      padding: const EdgeInsets.fromLTRB(14, 11, 10, 11),
      onTap: onOpen,
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.035),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: Tok.line),
            ),
            child: Icon(
              receipt.refunded ? Icons.undo_rounded : Icons.receipt_outlined,
              size: 15,
              color: receipt.refunded ? Tok.coral : Tok.textFaint,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        receipt.number,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Ty.mono(11, color: Tok.text, weight: FontWeight.w500),
                      ),
                    ),
                    if (receipt.refunded) ...[
                      const SizedBox(width: 6),
                      Tag(text: s.t('refunded'), color: Tok.coral),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${clockLabel(receipt.createdAt)} · ${receipt.cashierName} · ${receipt.qty} ${s.t('items')}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Ty.body(10.5, color: Tok.textFaint),
                ),
              ],
            ),
          ),
          if (MediaQuery.sizeOf(context).width >= 640)
            Expanded(
              flex: 2,
              child: Text(
                receipt.lines.take(2).map((l) => l.name).join(', '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Ty.body(11, color: Tok.textFaint),
              ),
            ),
          const SizedBox(width: 8),
          Tag(text: receipt.method.toUpperCase(), color: Tok.sky),
          const SizedBox(width: 10),
          SizedBox(
            width: 84,
            child: Text(
              money(receipt.total, currency),
              textAlign: TextAlign.end,
              style: Ty.mono(12, color: Tok.text, weight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 4),
          IconSquare(
            icon: Icons.receipt_long_outlined,
            size: 30,
            tooltip: s.t('openReceipt'),
            onTap: onOpen,
          ),
          if (onRefund != null) ...[
            const SizedBox(width: 4),
            IconSquare(
              icon: Icons.undo_rounded,
              size: 30,
              tooltip: s.t('refund'),
              onTap: onRefund,
            ),
          ],
        ],
      ),
    );
  }
}
