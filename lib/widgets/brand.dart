import 'package:flutter/material.dart';

import '../theme.dart';

/// The ShopOS text icon: a brass till tile carrying a chunky ledger "S", paired
/// with a wordmark where "Shop" speaks in Archivo and "OS" ticks over in mono.
class ShopGlyph extends StatelessWidget {
  const ShopGlyph({super.key, this.size = 38, this.showShadow = true});

  final double size;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: showShadow
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(size * 0.28),
              boxShadow: [
                BoxShadow(
                  color: Tok.brass.withValues(alpha: 0.28),
                  blurRadius: size * 0.5,
                  offset: Offset(0, size * 0.16),
                ),
              ],
            )
          : null,
      child: CustomPaint(painter: _GlyphPainter(size)),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.size);
  final double size;

  @override
  void paint(Canvas canvas, Size c) {
    final rect = Offset.zero & c;
    final radius = Radius.circular(size * 0.28);
    final tile = RRect.fromRectAndRadius(rect, radius);
    canvas.drawRRect(
      tile,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF6D196), Tok.brass, Color(0xFFB67C2B)],
        ).createShader(rect),
    );
    canvas.drawRRect(
      tile.deflate(size * 0.035),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size * 0.018
        ..color = const Color(0x55FFFFFF),
    );

    final ink = Paint()..color = const Color(0xFF171208);
    void bar(double l, double t, double w, double h) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(c.width * l, c.height * t, c.width * w, c.height * h),
          Radius.circular(size * 0.016),
        ),
        ink,
      );
    }

    bar(0.245, 0.265, 0.51, 0.105);
    bar(0.245, 0.265, 0.115, 0.25);
    bar(0.235, 0.447, 0.51, 0.105);
    bar(0.64, 0.447, 0.115, 0.25);
    bar(0.245, 0.63, 0.51, 0.105);
  }

  @override
  bool shouldRepaint(covariant _GlyphPainter oldDelegate) => oldDelegate.size != size;
}

class ShopWordmark extends StatelessWidget {
  const ShopWordmark({
    super.key,
    this.size = 22,
    this.light = true,
    this.glyph = true,
  });

  final double size;
  final bool light;
  final bool glyph;

  @override
  Widget build(BuildContext context) {
    final ink = light ? Tok.text : Tok.paperInk;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (glyph) ...[ShopGlyph(size: size * 1.42, showShadow: light), SizedBox(width: size * 0.34)],
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'Shop',
                style: Ty.display(size, spacing: -size * 0.055, color: ink, height: 1),
              ),
              TextSpan(
                text: 'OS',
                style: Ty.mono(size * 0.94, weight: FontWeight.w600, color: Tok.brass, spacing: size * 0.02),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Wordmark used on paper surfaces, where brass needs a darker partner.
class ShopStamp extends StatelessWidget {
  const ShopStamp({super.key, required this.storeName, this.size = 15});

  final String storeName;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: size * 1.3, height: size * 1.3, color: Tok.paperInk),
        SizedBox(width: size * 0.45),
        Text(
          storeName.toUpperCase(),
          style: Ty.mono(size, weight: FontWeight.w600, color: Tok.paperInk, spacing: 1.4),
        ),
      ],
    );
  }
}
