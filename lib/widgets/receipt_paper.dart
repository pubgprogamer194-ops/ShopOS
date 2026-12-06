import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../format.dart';
import '../models.dart';
import '../scope.dart';
import '../strings.dart';
import '../theme.dart';
import 'brand.dart';
import 'kit.dart';

String receiptSummary(Receipt r, String storeName, String currency) {
  final buffer = StringBuffer()
    ..writeln(storeName)
    ..writeln('${r.number}  ·  ${dateTimeLabel(r.createdAt)}')
    ..writeln('Cashier: ${r.cashierName}')
    ..writeln('----------------------------');
  for (final line in r.lines) {
    buffer.writeln('${line.qty} × ${line.name}   ${money(line.total, currency)}');
  }
  buffer
    ..writeln('----------------------------')
    ..writeln('Subtotal   ${money(r.subtotal, currency)}');
  if (r.discount > 0) buffer.writeln('Discount   −${money(r.discount, currency)}');
  if (r.tax > 0) buffer.writeln('Tax        ${money(r.tax, currency)}');
  buffer
    ..writeln('TOTAL      ${money(r.total, currency)}')
    ..writeln('Paid by ${r.method.toUpperCase()}');
  if (r.change > 0) buffer.writeln('Change     ${money(r.change, currency)}');
  if (r.refunded) buffer.writeln('*** REFUNDED ***');
  buffer.writeln('Thank you — ShopOS');
  return buffer.toString();
}

Future<void> showReceipt(BuildContext context, Receipt receipt) {
  return showShopSheet<void>(
    context,
    maxWidth: 430,
    builder: (c) {
      final s = S(c.urdu);
      final shop = c.shop;
      return SheetFrame(
        title: s.t('receipt'),
        subtitle: receipt.number,
        child: Column(
          children: [
            ReceiptPaper(
              receipt: receipt,
              storeName: shop.storeName,
              currency: shop.currency,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: GhostButton(
                    label: s.t('copySummary'),
                    icon: Icons.copy_rounded,
                    expand: true,
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: receiptSummary(receipt, shop.storeName, shop.currency)),
                      );
                      if (c.mounted) shopToast(c, s.t('copied'), icon: Icons.copy_rounded);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: PrimaryButton(
                    label: s.t('done'),
                    icon: Icons.check_rounded,
                    expand: true,
                    onPressed: () => Navigator.of(c).pop(),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    },
  );
}

class ReceiptPaper extends StatelessWidget {
  const ReceiptPaper({
    super.key,
    required this.receipt,
    required this.storeName,
    required this.currency,
  });

  final Receipt receipt;
  final String storeName;
  final String currency;

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: _TornClipper(),
      child: Container(
        color: Tok.paper,
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 30),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ShopStamp(storeName: storeName, size: 10),
                const SizedBox(height: 6),
                Text(
                  '${dateTimeLabel(receipt.createdAt)}  ·  ${receipt.cashierName}',
                  style: Ty.mono(8.5, color: Tok.paperInk.withValues(alpha: 0.55), spacing: 0.2),
                ),
                const SizedBox(height: 12),
                const _DashedLine(),
                const SizedBox(height: 10),
                for (final line in receipt.lines) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          line.name,
                          style: Ty.body(11, color: Tok.paperInk, height: 1.3, weight: FontWeight.w500),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${line.qty} × ${plainNumber(line.price)}',
                        style: Ty.mono(8.5, color: Tok.paperInk.withValues(alpha: 0.5)),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 52,
                        child: Text(
                          plainNumber(line.total),
                          textAlign: TextAlign.right,
                          style: Ty.mono(10, color: Tok.paperInk, weight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                ],
                const SizedBox(height: 4),
                const _DashedLine(),
                const SizedBox(height: 10),
                if (receipt.discount > 0)
                  _totalLine('Discount', '−${money(receipt.discount, currency)}'),
                if (receipt.tax > 0) _totalLine('Tax', money(receipt.tax, currency)),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'TOTAL',
                      style: Ty.mono(11, color: Tok.paperInk, weight: FontWeight.w600, spacing: 1.2),
                    ),
                    Text(
                      money(receipt.total, currency),
                      style: Ty.mono(16, color: Tok.paperInk, weight: FontWeight.w600),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _totalLine(receipt.method.toUpperCase(), money(receipt.cash > 0 ? receipt.cash : receipt.total, currency)),
                if (receipt.change > 0) _totalLine('Change', money(receipt.change, currency)),
                const SizedBox(height: 14),
                SizedBox(height: 30, child: CustomPaint(painter: _BarcodePainter())),
                const SizedBox(height: 6),
                Center(
                  child: Text(
                    receipt.number,
                    style: Ty.mono(8.5, color: Tok.paperInk.withValues(alpha: 0.5), spacing: 1.4),
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: Text(
                    'Thank you · شکریہ',
                    style: Ty.body(9.5, color: Tok.paperInk.withValues(alpha: 0.6)),
                  ),
                ),
              ],
            ),
            if (receipt.refunded)
              Positioned(
                top: 52,
                right: 8,
                child: Transform.rotate(
                  angle: -0.18,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFFB4422C), width: 1.6),
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: Text(
                      'REFUNDED',
                      style: Ty.mono(11, color: const Color(0xFFB4422C), weight: FontWeight.w600, spacing: 1.6),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _totalLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Ty.mono(9, color: Tok.paperInk.withValues(alpha: 0.55), spacing: 0.6)),
          Text(value, style: Ty.mono(9.5, color: Tok.paperInk.withValues(alpha: 0.8))),
        ],
      ),
    );
  }
}

class _DashedLine extends StatelessWidget {
  const _DashedLine();

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: 1, child: CustomPaint(painter: _DashPainter()));
  }
}

class _DashPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Tok.paperInk.withValues(alpha: 0.28)
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 6) {
      canvas.drawLine(Offset(x, 0), Offset(x + 3, 0), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BarcodePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Tok.paperInk;
    const pattern = [2, 1, 1, 3, 1, 2, 1, 1, 2, 3, 1, 1, 2, 1, 3, 1, 1, 2, 1, 1, 3, 2, 1, 1, 2, 1, 2, 1, 3, 1, 1, 2, 1, 3, 1, 2, 1, 1, 2, 1];
    var x = 0.0;
    var i = 0;
    while (x < size.width) {
      final w = pattern[i % pattern.length].toDouble();
      if (i.isEven) canvas.drawRect(Rect.fromLTWH(x, 0, w, size.height), paint);
      x += w + 1.6;
      i++;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Tears the bottom edge of the receipt, the way a till roll does.
class _TornClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path()
      ..lineTo(0, size.height - 8)
      ..lineTo(size.width, size.height - 8);
    const tooth = 8.0;
    var x = size.width;
    var up = false;
    while (x > 0) {
      x -= tooth;
      path.lineTo(x.clamp(0, size.width), size.height - (up ? 8 : 0));
      up = !up;
    }
    path
      ..lineTo(0, 0)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
