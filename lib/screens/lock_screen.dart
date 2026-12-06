import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../scope.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/brand.dart';
import '../widgets/kit.dart';

class LockScreen extends StatefulWidget {
  const LockScreen({super.key});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> with SingleTickerProviderStateMixin {
  String _pin = '';
  bool _error = false;
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  void _press(String digit) {
    if (_pin.length >= 4) return;
    HapticFeedback.selectionClick();
    setState(() {
      _pin += digit;
      _error = false;
    });
    if (_pin.length == 4) {
      Future.delayed(const Duration(milliseconds: 110), _submit);
    }
  }

  void _backspace() {
    if (_pin.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  void _submit() {
    if (!mounted) return;
    if (context.shop.unlock(_pin)) {
      HapticFeedback.mediumImpact();
      return;
    }
    HapticFeedback.heavyImpact();
    setState(() {
      _error = true;
      _pin = '';
    });
    _shake.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final s = S(context.urdu);
    final wide = MediaQuery.sizeOf(context).width >= 760;
    final account = context.shop.currentAccount;

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const ShopGlyph(size: 52),
        const SizedBox(height: 22),
        Text(s.t('locked'), textAlign: TextAlign.center, style: Ty.display(22, spacing: -0.6, urdu: s.ur)),
        const SizedBox(height: 6),
        Text(
          account == null ? s.t('enterPin') : '${account.name} · ${s.t('enterPin')}',
          textAlign: TextAlign.center,
          style: Ty.body(12.5, color: Tok.textFaint, urdu: s.ur),
        ),
        const SizedBox(height: 28),
        AnimatedBuilder(
          animation: _shake,
          builder: (context, child) {
            final t = _shake.value;
            final dx = t == 0 ? 0.0 : (1 - t) * 16 * (t * 10 % 2 < 1 ? 1 : -1);
            return Transform.translate(offset: Offset(dx, 0), child: child);
          },
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(4, (i) {
              final filled = i < _pin.length;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                margin: const EdgeInsets.symmetric(horizontal: 8),
                width: filled ? 15 : 13,
                height: filled ? 15 : 13,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _error
                      ? Tok.coral.withValues(alpha: 0.95)
                      : filled
                          ? Tok.brass
                          : Colors.transparent,
                  border: Border.all(
                    color: _error ? Tok.coral : (filled ? Tok.brass : Tok.lineStrong),
                    width: 1.4,
                  ),
                ),
              );
            }),
          ),
        ),
        SizedBox(
          height: 26,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: _error ? 1 : 0,
            child: Center(
              child: Text(
                s.t('wrongPin'),
                style: Ty.body(11.5, color: Tok.coral, weight: FontWeight.w500, urdu: s.ur),
              ),
            ),
          ),
        ),
        _Keypad(onDigit: _press, onBackspace: _backspace),
        const SizedBox(height: 18),
        TextButton(
          onPressed: () => context.shop.signOut(),
          style: TextButton.styleFrom(foregroundColor: Tok.textFaint),
          child: Text(s.t('signOut'), style: Ty.body(12, color: Tok.textFaint)),
        ),
      ],
    );

    return Scaffold(
      body: ShopBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: wide
                  ? Panel(
                      radius: 28,
                      padding: const EdgeInsets.fromLTRB(52, 40, 52, 34),
                      color: Tok.surface.withValues(alpha: 0.72),
                      child: SizedBox(width: 320, child: content),
                    )
                  : content,
            ),
          ),
        ),
      ),
    );
  }
}

class _Keypad extends StatelessWidget {
  const _Keypad({required this.onDigit, required this.onBackspace});

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 268,
      child: Column(
        children: [
          for (final row in const [
            ['1', '2', '3'],
            ['4', '5', '6'],
            ['7', '8', '9'],
          ])
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final digit in row) _key(context, digit, () => onDigit(digit)),
              ],
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SizedBox(width: 66),
              _key(context, '0', () => onDigit('0')),
              _KeyButton(
                onTap: onBackspace,
                child: const Icon(Icons.backspace_outlined, size: 20, color: Tok.textDim),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _key(BuildContext context, String digit, VoidCallback onTap) {
    return _KeyButton(
      onTap: onTap,
      child: Text(
        digit,
        style: Ty.mono(23, weight: FontWeight.w500, color: Tok.text, spacing: 0),
      ),
    );
  }
}

class _KeyButton extends StatelessWidget {
  const _KeyButton({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Material(
        color: Colors.white.withValues(alpha: 0.035),
        shape: const CircleBorder(side: BorderSide(color: Tok.line)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          splashColor: Tok.brass.withValues(alpha: 0.2),
          highlightColor: Colors.white.withValues(alpha: 0.05),
          child: SizedBox(width: 66, height: 66, child: Center(child: child)),
        ),
      ),
    );
  }
}
