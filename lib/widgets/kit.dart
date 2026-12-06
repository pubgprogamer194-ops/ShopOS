import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../format.dart';
import '../scope.dart';
import '../strings.dart';
import '../theme.dart';

/// Ambient shop-floor backdrop: two soft lights over a faint stock grid.
class ShopBackground extends StatelessWidget {
  const ShopBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(color: Tok.bg),
      child: Stack(
        children: [
          Positioned(
            top: -180,
            right: -120,
            child: _Glow(color: Tok.brass.withValues(alpha: 0.10), size: 520),
          ),
          Positioned(
            bottom: -220,
            left: -140,
            child: _Glow(color: Tok.mint.withValues(alpha: 0.055), size: 560),
          ),
          Positioned.fill(child: CustomPaint(painter: _GridPainter())),
          child,
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.color, required this.size});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x08FFFFFF)
      ..strokeWidth = 1;
    const step = 72.0;
    for (var x = 0.0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = 0.0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.radius = Tok.radius,
    this.color,
    this.gradient,
    this.border = true,
    this.clip = true,
  });

  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final double radius;
  final Color? color;
  final Gradient? gradient;
  final bool border;
  final bool clip;

  @override
  Widget build(BuildContext context) {
    final decoration = BoxDecoration(
      color: gradient == null ? (color ?? Tok.surface) : null,
      gradient: gradient ?? (color == null ? Tok.surfaceGradient : null),
      borderRadius: BorderRadius.circular(radius),
      border: border ? Border.all(color: Tok.line) : null,
      boxShadow: const [
        BoxShadow(color: Color(0x33000000), blurRadius: 26, offset: Offset(0, 10)),
      ],
    );
    final body = Ink(decoration: decoration, child: Padding(padding: padding, child: child));
    if (onTap == null) {
      return clip ? ClipRRect(borderRadius: BorderRadius.circular(radius), child: body) : body;
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap!();
          },
          hoverColor: Colors.white.withValues(alpha: 0.03),
          splashColor: Tok.brass.withValues(alpha: 0.10),
          child: body,
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle({super.key, required this.title, this.hint, this.action});

  final String title;
  final String? hint;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Ty.display(17, spacing: -0.4)),
              if (hint != null) ...[
                const SizedBox(height: 3),
                Text(hint!, style: Ty.body(12.5, color: Tok.textFaint)),
              ],
            ],
          ),
        ),
        if (action != null) action!,
      ],
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.expand = false,
    this.busy = false,
    this.color,
    this.height = 46,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool expand;
  final bool busy;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final button = FilledButton(
      onPressed: busy ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: color ?? Tok.brass,
        foregroundColor: const Color(0xFF1B1305),
        disabledBackgroundColor: (color ?? Tok.brass).withValues(alpha: 0.28),
        disabledForegroundColor: const Color(0x661B1305),
        elevation: 0,
        minimumSize: Size(0, height),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: Ty.body(13.5, weight: FontWeight.w600, color: const Color(0xFF1B1305)),
      ),
      child: busy
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF1B1305)),
            )
          : Row(
              mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 17, color: const Color(0xFF1B1305)),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: Ty.body(13.5, weight: FontWeight.w600, color: const Color(0xFF1B1305)),
                  ),
                ),
              ],
            ),
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

class GhostButton extends StatelessWidget {
  const GhostButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.expand = false,
    this.color,
    this.height = 44,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool expand;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final button = OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: color ?? Tok.text,
        backgroundColor: Colors.white.withValues(alpha: 0.02),
        side: BorderSide(color: color?.withValues(alpha: 0.4) ?? Tok.lineStrong),
        minimumSize: Size(0, height),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: Ty.body(13, weight: FontWeight.w500, color: color ?? Tok.text),
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16.5, color: color ?? Tok.text),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: Ty.body(13, weight: FontWeight.w500, color: color ?? Tok.text),
            ),
          ),
        ],
      ),
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

class IconSquare extends StatelessWidget {
  const IconSquare({
    super.key,
    required this.icon,
    this.onTap,
    this.tooltip,
    this.active = false,
    this.size = 38,
    this.color,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final bool active;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? (active ? Tok.brass : Tok.textDim);
    final button = Material(
      color: active ? Tok.brass.withValues(alpha: 0.12) : Colors.white.withValues(alpha: 0.03),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(11),
        side: BorderSide(color: active ? Tok.brass.withValues(alpha: 0.35) : Tok.line),
      ),
      child: InkWell(
        onTap: onTap == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onTap!();
              },
        borderRadius: BorderRadius.circular(11),
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, size: size * 0.46, color: tint),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

class Pill extends StatelessWidget {
  const Pill({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.icon,
    this.color,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final accent = color ?? Tok.brass;
    return Material(
      color: selected ? accent.withValues(alpha: 0.16) : Colors.white.withValues(alpha: 0.03),
      shape: StadiumBorder(
        side: BorderSide(color: selected ? accent.withValues(alpha: 0.5) : Tok.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(99),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 14, color: selected ? accent : Tok.textFaint),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: Ty.body(12.5, weight: FontWeight.w500, color: selected ? accent : Tok.textDim),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class Tag extends StatelessWidget {
  const Tag({super.key, required this.text, this.color = Tok.mint});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(text, style: Ty.body(10.5, weight: FontWeight.w600, color: color, height: 1.2)),
    );
  }
}

class Field extends StatelessWidget {
  const Field({
    super.key,
    required this.controller,
    this.label = '',
    this.hint,
    this.icon,
    this.suffix,
    this.keyboard,
    this.obscure = false,
    this.maxLines = 1,
    this.autofocus = false,
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    this.action,
    this.focusNode,
    this.error,
    this.urdu = false,
    this.textAlign,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final IconData? icon;
  final Widget? suffix;
  final TextInputType? keyboard;
  final bool obscure;
  final int maxLines;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;
  final TextInputAction? action;
  final FocusNode? focusNode;
  final String? error;
  final bool urdu;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Text(label, style: Ty.body(12, weight: FontWeight.w500, color: Tok.textDim, urdu: urdu)),
          ),
        TextField(
          controller: controller,
          focusNode: focusNode,
          keyboardType: keyboard,
          obscureText: obscure,
          maxLines: obscure ? 1 : maxLines,
          autofocus: autofocus,
          enabled: enabled,
          textInputAction: action,
          textAlign: textAlign ?? TextAlign.start,
          textDirection: urdu ? TextDirection.rtl : TextDirection.ltr,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          style: Ty.body(13.5, color: Tok.text, urdu: urdu),
          decoration: InputDecoration(
            hintText: hint,
            errorText: error,
            prefixIcon: icon == null ? null : Icon(icon, size: 18, color: Tok.textFaint),
            suffixIcon: suffix,
            prefixIconConstraints: const BoxConstraints(minWidth: 42),
          ),
        ),
      ],
    );
  }
}

class AnimatedAmount extends StatelessWidget {
  const AnimatedAmount({
    super.key,
    required this.value,
    this.style,
    this.prefix = '',
    this.suffix = '',
    this.duration = const Duration(milliseconds: 720),
  });

  final double value;
  final TextStyle? style;
  final String prefix;
  final String suffix;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text(
        '$prefix${plainNumber(v)}$suffix',
        style: style ?? Ty.mono(22, weight: FontWeight.w600),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class Reveal extends StatefulWidget {
  const Reveal({super.key, required this.child, this.delay = 0, this.offset = 0.03});

  final Widget child;
  final int delay;
  final double offset;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> {
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) setState(() => _shown = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) return widget.child;
    return AnimatedOpacity(
      opacity: _shown ? 1 : 0,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOut,
      child: AnimatedSlide(
        offset: _shown ? Offset.zero : Offset(0, widget.offset),
        duration: const Duration(milliseconds: 460),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.body,
    this.action,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String? body;
  final Widget? action;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: compact ? 22 : 40, horizontal: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: compact ? 44 : 56,
              height: compact ? 44 : 56,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.03),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Tok.line),
              ),
              child: Icon(icon, color: Tok.textFaint, size: compact ? 20 : 24),
            ),
            const SizedBox(height: 14),
            Text(title, textAlign: TextAlign.center, style: Ty.display(15.5, spacing: -0.2)),
            if (body != null) ...[
              const SizedBox(height: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: Text(
                  body!,
                  textAlign: TextAlign.center,
                  style: Ty.body(12.5, color: Tok.textFaint, height: 1.5),
                ),
              ),
            ],
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}

class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.value,
    this.caption,
    this.icon,
    this.accent = Tok.brass,
    this.trend,
    this.amount = false,
    this.currency = 'Rs',
    this.onTap,
  });

  final String label;
  final String value;
  final String? caption;
  final IconData? icon;
  final Color accent;
  final double? trend;
  final bool amount;
  final String currency;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Panel(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null)
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 15, color: accent),
                ),
              if (icon != null) const SizedBox(width: 9),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Ty.body(11.5, color: Tok.textFaint, weight: FontWeight.w500),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: amount
                ? AnimatedAmount(
                    value: double.tryParse(value.replaceAll(RegExp(r'[^0-9.\-]'), '')) ?? 0,
                    prefix: '$currency ',
                    style: Ty.mono(23, weight: FontWeight.w600),
                  )
                : AnimatedAmount(
                    value: double.tryParse(value.replaceAll(RegExp(r'[^0-9.\-]'), '')) ?? 0,
                    style: Ty.mono(23, weight: FontWeight.w600),
                  ),
          ),
          if (caption != null || trend != null) ...[
            const SizedBox(height: 7),
            Row(
              children: [
                if (trend != null) ...[
                  Icon(
                    trend! >= 0 ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                    size: 14,
                    color: trend! >= 0 ? Tok.mint : Tok.coral,
                  ),
                  const SizedBox(width: 4),
                ],
                Expanded(
                  child: Text(
                    caption ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Ty.body(11, color: Tok.textFaint),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class WeekBars extends StatelessWidget {
  const WeekBars({super.key, required this.values, required this.labels, this.height = 130});

  final List<double> values;
  final List<String> labels;
  final double height;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, progress, _) {
        return Column(
          children: [
            SizedBox(
              height: height,
              width: double.infinity,
              child: CustomPaint(painter: _BarsPainter(values, progress)),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (var i = 0; i < labels.length; i++)
                  Expanded(
                    child: Text(
                      labels[i],
                      textAlign: TextAlign.center,
                      style: Ty.body(10.5, color: i == labels.length - 1 ? Tok.brass : Tok.textFaint),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _BarsPainter extends CustomPainter {
  _BarsPainter(this.values, this.progress);
  final List<double> values;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final maxV = values.reduce(math.max);
    final safe = maxV <= 0 ? 1.0 : maxV;
    final gap = size.width * 0.035;
    final barW = (size.width - gap * (values.length - 1)) / values.length;
    final baseline = Paint()
      ..color = Tok.line
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, size.height - 0.5), Offset(size.width, size.height - 0.5), baseline);

    for (var i = 0; i < values.length; i++) {
      final ratio = (values[i] / safe).clamp(0.02, 1.0) * progress;
      final h = (size.height - 10) * ratio;
      final x = i * (barW + gap);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, size.height - h, barW, h),
        const Radius.circular(6),
      );
      final last = i == values.length - 1;
      final paint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: last
              ? [Tok.brassBright, Tok.brassDeep]
              : [const Color(0xFF2E3949), const Color(0xFF212A36)],
        ).createShader(rect.outerRect);
      canvas.drawRRect(rect, paint);
      if (last) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, math.max(0, size.height - h - 4), barW, 2),
            const Radius.circular(1),
          ),
          Paint()..color = Tok.brassBright.withValues(alpha: 0.85),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BarsPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.values != values;
}

class AvatarBadge extends StatelessWidget {
  const AvatarBadge({super.key, required this.name, this.hue = 38, this.size = 34, this.hash = 0});

  final String name;
  final int hue;
  final double size;
  final int hash;

  @override
  Widget build(BuildContext context) {
    final color = HSLColor.fromAHSL(1, (hue + hash * 47) % 360, 0.42, 0.52).toColor();
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    String first(String value) => value.isEmpty ? '?' : value.substring(0, 1).toUpperCase();
    final initials = parts.isEmpty
        ? '?'
        : parts.length == 1
            ? first(parts.first)
            : first(parts.first) + first(parts.last);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        shape: BoxShape.circle,
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        initials,
        style: Ty.body(size * 0.36, weight: FontWeight.w600, color: color, height: 1),
      ),
    );
  }
}

class SheetFrame extends StatelessWidget {
  const SheetFrame({
    super.key,
    this.title,
    this.subtitle,
    required this.child,
    this.footer,
    this.maxWidth = 540,
    this.padding = const EdgeInsets.fromLTRB(22, 18, 22, 22),
  });

  final String? title;
  final String? subtitle;
  final Widget child;
  final Widget? footer;
  final double maxWidth;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final isSheet = MediaQuery.sizeOf(context).width < 720;
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: MediaQuery.sizeOf(context).height * 0.9),
      decoration: BoxDecoration(
        color: Tok.surface,
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1A212B), Color(0xFF11161D)],
        ),
        borderRadius: BorderRadius.vertical(
          top: const Radius.circular(26),
          bottom: Radius.circular(isSheet ? 0 : 26),
        ),
        border: Border.all(color: Tok.lineStrong),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isSheet)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: Tok.lineStrong,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
          if (title != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 12, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title!, style: Ty.display(19, spacing: -0.4, urdu: context.urdu)),
                        if (subtitle != null) ...[
                          const SizedBox(height: 4),
                          Text(subtitle!, style: Ty.body(12.5, color: Tok.textFaint, urdu: context.urdu)),
                        ],
                      ],
                    ),
                  ),
                  IconSquare(
                    icon: Icons.close_rounded,
                    size: 32,
                    tooltip: S(context.urdu).t('close'),
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                ],
              ),
            ),
          Flexible(
            child: SingleChildScrollView(
              padding: padding,
              child: child,
            ),
          ),
          if (footer != null)
            Container(
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 18),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Tok.line)),
              ),
              child: footer,
            ),
        ],
      ),
    );
  }
}

Future<T?> showShopSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  double maxWidth = 560,
  bool dismissible = true,
}) async {
  final wide = MediaQuery.sizeOf(context).width >= 720;
  if (wide) {
    return showDialog<T>(
      context: context,
      barrierDismissible: dismissible,
      barrierColor: Colors.black.withValues(alpha: 0.66),
      builder: (c) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(28),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: builder(c),
          ),
        ),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: dismissible,
    backgroundColor: Colors.transparent,
    builder: (c) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        child: builder(c),
      ),
    ),
  );
}

Future<bool> shopConfirm(
  BuildContext context, {
  required String title,
  String body = '',
  required String confirm,
  String? cancel,
  bool danger = false,
}) async {
  final result = await showShopSheet<bool>(
    context,
    maxWidth: 430,
    builder: (c) => SheetFrame(
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (body.isNotEmpty)
            Text(body, style: Ty.body(13, color: Tok.textDim, height: 1.55)),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: GhostButton(
                  label: cancel ?? S(c.urdu).t('cancel'),
                  onPressed: () => Navigator.of(c).pop(false),
                  expand: true,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PrimaryButton(
                  label: confirm,
                  color: danger ? Tok.coral : null,
                  onPressed: () => Navigator.of(c).pop(true),
                  expand: true,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
  return result ?? false;
}

void shopToast(
  BuildContext context,
  String message, {
  IconData icon = Icons.check_circle_outline_rounded,
  bool error = false,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: const Duration(milliseconds: 2300),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 18),
        content: Row(
          children: [
            Icon(icon, size: 18, color: error ? Tok.coral : Tok.mint),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: Ty.body(13, color: Tok.text, height: 1.3),
              ),
            ),
          ],
        ),
      ),
    );
}

class Kbd extends StatelessWidget {
  const Kbd({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: Tok.lineStrong),
      ),
      child: Text(label, style: Ty.mono(10, color: Tok.textFaint, weight: FontWeight.w500)),
    );
  }
}

class PulsingDot extends StatefulWidget {
  const PulsingDot({super.key, this.color = Tok.coral, this.size = 9});

  final Color color;
  final double size;

  @override
  State<PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<PulsingDot> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 0.35, end: 1.0).animate(_controller),
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
      ),
    );
  }
}

/// A file path, or a Supabase public URL, rendered the same way.
class MediaImage extends StatelessWidget {
  const MediaImage({
    super.key,
    required this.path,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.radius = 12,
  });

  final String path;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double radius;

  @override
  Widget build(BuildContext context) {
    Widget fallback() => Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      color: Tok.surfaceHigh,
      child: const Icon(Icons.broken_image_outlined, color: Tok.textFaint, size: 22),
    );

    final image = path.startsWith('http')
        ? Image.network(path, width: width, height: height, fit: fit, errorBuilder: (_, __, ___) => fallback())
        : Image.file(
            File(path),
            width: width,
            height: height,
            fit: fit,
            errorBuilder: (_, __, ___) => fallback(),
          );

    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: image);
  }
}
