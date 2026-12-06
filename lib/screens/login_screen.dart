import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../scope.dart';
import '../services/cloud.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/brand.dart';
import '../widgets/kit.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  bool _googleBusy = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  void _enterLocal() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      shopToast(context, S(context.urdu).t('required'), icon: Icons.info_outline_rounded, error: true);
      return;
    }
    HapticFeedback.mediumImpact();
    context.shop.signInLocal(name: name, email: _email.text.trim());
  }

  Future<void> _google() async {
    final s = S(context.urdu);
    if (!Cloud.configured) {
      await showShopSheet<void>(
        context,
        maxWidth: 460,
        builder: (c) => SheetFrame(
          title: s.t('googleSoon'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Google sign-in is wired to Supabase. Add SUPABASE_URL and SUPABASE_ANON_KEY to this build, enable the Google provider in Supabase, then sign in with Google on any device.',
                style: Ty.body(13, color: Tok.textDim, height: 1.6),
              ),
              const SizedBox(height: 18),
              PrimaryButton(
                label: s.t('continueOffline'),
                icon: Icons.storefront_outlined,
                expand: true,
                onPressed: () {
                  Navigator.of(c).pop();
                  _enterLocal();
                },
              ),
            ],
          ),
        ),
      );
      return;
    }
    setState(() => _googleBusy = true);
    try {
      await context.shop.signInWithGoogle();
    } on CloudUnavailable {
      if (mounted) shopToast(context, s.t('googleUnavailable'), icon: Icons.cloud_off_rounded, error: true);
    } catch (_) {
      if (mounted) shopToast(context, s.t('googleUnavailable'), icon: Icons.cloud_off_rounded, error: true);
    } finally {
      if (mounted) setState(() => _googleBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S(context.urdu);
    final wide = MediaQuery.sizeOf(context).width >= 900;

    return Scaffold(
      body: ShopBackground(
        child: SafeArea(
          child: Stack(
            children: [
              Flex(
                direction: wide ? Axis.horizontal : Axis.vertical,
                children: [
                  if (wide)
                    Expanded(flex: 6, child: _Hero(wide: true, s: s))
                  else
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
                      child: _Hero(wide: false, s: s),
                    ),
                  Expanded(
                    flex: wide ? 4 : 0,
                    child: Center(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(wide ? 36 : 18, wide ? 30 : 22, wide ? 48 : 18, 30),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 430),
                          child: Reveal(
                            delay: 120,
                            child: _AuthCard(
                              s: s,
                              name: _name,
                              email: _email,
                              googleBusy: _googleBusy,
                              onEnter: _enterLocal,
                              onGoogle: _google,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Positioned(
                top: 14,
                right: wide ? 26 : 18,
                child: _LanguageSwitch(s: s),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.wide, required this.s});
  final bool wide;
  final S s;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(wide ? 64 : 4, wide ? 54 : 8, wide ? 40 : 4, wide ? 40 : 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Reveal(child: ShopWordmark(size: wide ? 25 : 22)),
          SizedBox(height: wide ? 46 : 22),
          Reveal(
            delay: 70,
            child: Text(
              s.ur ? 'ہر فروخت، حساب سے۔' : 'Every sale,\ncounted.',
              style: Ty.display(wide ? 62 : 38, spacing: -2.2, height: 0.98, urdu: s.ur),
            ),
          ),
          const SizedBox(height: 16),
          Reveal(
            delay: 140,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Text(
                s.t('loginSub'),
                style: Ty.body(wide ? 15 : 13.5, color: Tok.textDim, height: 1.6, urdu: s.ur),
              ),
            ),
          ),
          if (wide) ...[
            const SizedBox(height: 40),
            const Reveal(delay: 210, child: _ReceiptPeek()),
          ],
          SizedBox(height: wide ? 26 : 18),
          Reveal(
            delay: 260,
            child: Wrap(
              spacing: 18,
              runSpacing: 8,
              children: [
                _Feature(icon: Icons.qr_code_scanner_rounded, label: s.ur ? 'بارکوڈ سے فروخت' : 'Scan and sell'),
                _Feature(icon: Icons.lock_outline_rounded, label: s.ur ? 'پن لاک' : 'PIN lock'),
                _Feature(icon: Icons.videocam_outlined, label: s.ur ? 'دکان کے کیمرے' : 'Shop cameras'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: Tok.brass),
        const SizedBox(width: 7),
        Text(label, style: Ty.body(12, color: Tok.textFaint)),
      ],
    );
  }
}

/// A receipt as the brand object: cream paper, mono type, a drawn barcode.
class _ReceiptPeek extends StatelessWidget {
  const _ReceiptPeek();

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Transform.translate(
        offset: Offset(0, (1 - t) * 24),
        child: Transform.rotate(
          angle: -0.022 * (1 - t * 0.35),
          child: Opacity(opacity: t, child: child),
        ),
      ),
      child: Transform.rotate(
        angle: -0.024,
        child: Container(
          width: 268,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          decoration: BoxDecoration(
            color: Tok.paper,
            borderRadius: BorderRadius.circular(6),
            boxShadow: const [
              BoxShadow(color: Color(0x66000000), blurRadius: 40, offset: Offset(0, 22)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ShopStamp(storeName: 'Al-Madina Store', size: 10),
              const SizedBox(height: 14),
              Container(height: 1, color: Tok.paperLine),
              const SizedBox(height: 12),
              _paperLine('Olper\u2019s Milk 1L', '2 × 280', '560'),
              const SizedBox(height: 8),
              _paperLine('Tapal Danedar 475g', '1 × 1,450', '1,450'),
              const SizedBox(height: 8),
              _paperLine('Farm Eggs (dozen)', '1 × 360', '360'),
              const SizedBox(height: 12),
              Container(height: 1, color: Tok.paperLine),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('TOTAL', style: Ty.mono(10, spacing: 1.2, color: Tok.paperInk, weight: FontWeight.w600)),
                  Text('Rs 2,370', style: Ty.mono(14, color: Tok.paperInk, weight: FontWeight.w600)),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 26,
                width: double.infinity,
                child: CustomPaint(painter: _BarcodePainter()),
              ),
              const SizedBox(height: 6),
              Center(
                child: Text(
                  'SO-261205-014',
                  style: Ty.mono(9, color: Tok.paperInk.withValues(alpha: 0.55), spacing: 1.6),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _paperLine(String name, String qty, String amount) {
    return Row(
      children: [
        Expanded(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Ty.body(10.5, color: Tok.paperInk, height: 1.2),
          ),
        ),
        const SizedBox(width: 8),
        Text(qty, style: Ty.mono(9, color: Tok.paperInk.withValues(alpha: 0.55))),
        const SizedBox(width: 10),
        SizedBox(
          width: 44,
          child: Text(
            amount,
            textAlign: TextAlign.right,
            style: Ty.mono(10, color: Tok.paperInk, weight: FontWeight.w500),
          ),
        ),
      ],
    );
  }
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
      if (i.isEven) {
        canvas.drawRect(Rect.fromLTWH(x, 0, w, size.height), paint);
      }
      x += w + 1.4;
      i++;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _AuthCard extends StatefulWidget {
  const _AuthCard({
    required this.s,
    required this.name,
    required this.email,
    required this.googleBusy,
    required this.onEnter,
    required this.onGoogle,
  });

  final S s;
  final TextEditingController name;
  final TextEditingController email;
  final bool googleBusy;
  final VoidCallback onEnter;
  final VoidCallback onGoogle;

  @override
  State<_AuthCard> createState() => _AuthCardState();
}

class _AuthCardState extends State<_AuthCard> {
  bool _canEnter = false;

  @override
  void initState() {
    super.initState();
    widget.name.addListener(_sync);
  }

  void _sync() {
    final can = widget.name.text.trim().isNotEmpty;
    if (can != _canEnter) setState(() => _canEnter = can);
  }

  @override
  void dispose() {
    widget.name.removeListener(_sync);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    return Panel(
      radius: 26,
      padding: const EdgeInsets.fromLTRB(26, 28, 26, 26),
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF1B222C), Color(0xFF12171E)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.t('loginTitle'), style: Ty.display(26, spacing: -0.8, urdu: s.ur)),
          const SizedBox(height: 8),
          Text(s.t('loginSub'), style: Ty.body(12.5, color: Tok.textFaint, height: 1.55, urdu: s.ur)),
          const SizedBox(height: 22),
          Field(
            controller: widget.name,
            label: s.t('yourName'),
            hint: s.ur ? 'مثلاً: عمران' : 'e.g. Imran',
            icon: Icons.person_outline_rounded,
            action: TextInputAction.next,
            autofocus: true,
            urdu: s.ur,
          ),
          const SizedBox(height: 12),
          Field(
            controller: widget.email,
            label: s.t('emailOptional'),
            hint: 'you@shop.pk',
            icon: Icons.alternate_email_rounded,
            keyboard: TextInputType.emailAddress,
            action: TextInputAction.done,
            onSubmitted: (_) => widget.onEnter(),
            urdu: s.ur,
          ),
          const SizedBox(height: 18),
          PrimaryButton(
            label: s.t('enterShop'),
            icon: Icons.arrow_forward_rounded,
            expand: true,
            height: 48,
            onPressed: _canEnter ? widget.onEnter : null,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Expanded(child: Divider(color: Tok.line)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(s.t('orDivider'), style: Ty.body(11, color: Tok.textFaint)),
              ),
              const Expanded(child: Divider(color: Tok.line)),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 48,
            child: OutlinedButton(
              onPressed: widget.googleBusy ? null : widget.onGoogle,
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF1F1F1F),
                side: BorderSide.none,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: widget.googleBusy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF1F1F1F)),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const _GoogleMark(size: 18),
                        const SizedBox(width: 10),
                        Text(
                          s.t('continueGoogle'),
                          style: Ty.body(13.5, weight: FontWeight.w600, color: const Color(0xFF1F1F1F)),
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(Icons.shield_outlined, size: 13, color: Tok.textFaint),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  s.t('loginNote'),
                  style: Ty.body(11, color: Tok.textFaint, height: 1.5, urdu: s.ur),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GoogleMark extends StatelessWidget {
  const _GoogleMark({this.size = 18});
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _GooglePainter()),
      );
}

class _GooglePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.22;
    final rect = Rect.fromCircle(center: size.center(Offset.zero), radius: size.width / 2 - stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;
    paint.color = const Color(0xFF4285F4);
    canvas.drawArc(rect, -0.5, 1.9, false, paint);
    paint.color = const Color(0xFF34A853);
    canvas.drawArc(rect, 1.4, 1.5, false, paint);
    paint.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect, 2.9, 1.5, false, paint);
    paint.color = const Color(0xFFEA4335);
    canvas.drawArc(rect, 4.4, 1.5, false, paint);
    paint
      ..color = const Color(0xFF4285F4)
      ..strokeCap = StrokeCap.butt;
    canvas.drawRect(
      Rect.fromLTWH(size.width * 0.5, size.height * 0.42, size.width * 0.48, stroke),
      Paint()..color = const Color(0xFF4285F4),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _LanguageSwitch extends StatelessWidget {
  const _LanguageSwitch({required this.s});
  final S s;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Tok.surface.withValues(alpha: 0.9),
      shape: StadiumBorder(side: BorderSide(color: Tok.lineStrong)),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _segment(context, 'English', !s.ur, () => context.shop.setLanguage(false)),
            _segment(context, 'اردو', s.ur, () => context.shop.setLanguage(true)),
          ],
        ),
      ),
    );
  }

  Widget _segment(BuildContext context, String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
        decoration: BoxDecoration(
          color: active ? Tok.brass : Colors.transparent,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          label,
          style: Ty.body(
            11.5,
            weight: FontWeight.w600,
            color: active ? const Color(0xFF1B1305) : Tok.textDim,
          ),
        ),
      ),
    );
  }
}
