import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:zxing_lib/common.dart' as zxcommon;
import 'package:zxing_lib/zxing.dart' as zx;

import '../scope.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/kit.dart';

/// Reads a barcode from an image file with ZXing. Used on desktop, where live
/// camera decoding is not available, and as a fallback on phones.
String? decodeBarcode(Uint8List bytes) {
  try {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return null;
    final pixels = Int32List(decoded.width * decoded.height);
    var index = 0;
    for (final pixel in decoded) {
      pixels[index++] = (pixel.a.toInt() << 24) |
          (pixel.r.toInt() << 16) |
          (pixel.g.toInt() << 8) |
          pixel.b.toInt();
    }
    final source = zx.RGBLuminanceSource(decoded.width, decoded.height, pixels);
    final bitmap = zx.BinaryBitmap(zxcommon.HybridBinarizer(source));
    final result = zx.MultiFormatReader().decode(bitmap);
    return result.text;
  } catch (_) {
    return null;
  }
}

Future<String?> showScanner(BuildContext context) {
  return showShopSheet<String>(
    context,
    maxWidth: 460,
    builder: (c) => const _ScanSheet(),
  );
}

class _ScanSheet extends StatefulWidget {
  const _ScanSheet();

  @override
  State<_ScanSheet> createState() => _ScanSheetState();
}

class _ScanSheetState extends State<_ScanSheet> with SingleTickerProviderStateMixin {
  TextEditingController? _manual;
  MobileScannerController? _camera;
  late final AnimationController _sweep = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat(reverse: true);
  bool _torch = false;
  bool _handling = false;
  String? _error;
  bool _manualMode = false;

  bool get _liveCameraSupported =>
      Platform.isAndroid || Platform.isIOS || Platform.isMacOS;

  @override
  void initState() {
    super.initState();
    if (_liveCameraSupported) {
      _camera = MobileScannerController(
        formats: BarcodeFormat.values.where((f) => f != BarcodeFormat.unknown).toList(),
        detectionSpeed: DetectionSpeed.noDuplicates,
        torchEnabled: false,
      );
    }
  }

  @override
  void dispose() {
    _sweep.dispose();
    _camera?.dispose();
    _manual?.dispose();
    super.dispose();
  }

  void _finish(String value) {
    final clean = value.trim();
    if (clean.isEmpty || _handling) return;
    _handling = true;
    HapticFeedback.mediumImpact();
    Navigator.of(context).pop(clean);
  }

  Future<void> _pickImage() async {
    final s = S(context.urdu);
    try {
      final file = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final code = decodeBarcode(bytes);
      if (code == null) {
        if (mounted) shopToast(context, s.t('scanNotFound'), error: true, icon: Icons.qr_code_2_rounded);
        return;
      }
      _finish(code);
    } catch (_) {
      if (mounted) shopToast(context, s.t('scanNotFound'), error: true);
    }
  }

  Future<void> _toggleTorch() async {
    try {
      await _camera?.toggleTorch();
      setState(() => _torch = !_torch);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final s = S(context.urdu);
    _manual ??= TextEditingController();

    return SheetFrame(
      title: s.t('scanBarcode'),
      subtitle: _liveCameraSupported && !_manualMode ? s.t('scannerHint') : s.t('usbScannerHint'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_liveCameraSupported && !_manualMode)
            AspectRatio(
              aspectRatio: 4 / 3,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    MobileScanner(
                      controller: _camera,
                      onDetect: (capture) {
                        for (final barcode in capture.barcodes) {
                          final value = barcode.rawValue ?? barcode.displayValue;
                          if (value != null && value.trim().isNotEmpty) {
                            _finish(value);
                            break;
                          }
                        }
                      },
                      errorBuilder: (context, error) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted && _error == null) {
                            setState(() => _error = error.errorCode.name);
                          }
                        });
                        return _CameraPlaceholder(
                          title: s.t('cameraPermission'),
                          onManual: () => setState(() => _manualMode = true),
                          manualLabel: s.t('manualEntry'),
                        );
                      },
                    ),
                    _ScanFrame(sweep: _sweep),
                    if (_error == null)
                      Positioned(
                        top: 10,
                        right: 10,
                        child: IconSquare(
                          icon: _torch ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                          size: 34,
                          active: _torch,
                          tooltip: s.t('torch'),
                          onTap: _toggleTorch,
                        ),
                      ),
                  ],
                ),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 18),
              decoration: BoxDecoration(
                color: Tok.bgRaised,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Tok.line),
              ),
              child: Column(
                children: [
                  const Icon(Icons.keyboard_alt_outlined, size: 26, color: Tok.brass),
                  const SizedBox(height: 10),
                  Text(
                    s.t('usbScannerHint'),
                    textAlign: TextAlign.center,
                    style: Ty.body(12, color: Tok.textDim, height: 1.5, urdu: s.ur),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          Field(
            controller: _manual!,
            hint: s.t('typeCode'),
            icon: Icons.numbers_rounded,
            autofocus: _manualMode,
            action: TextInputAction.done,
            onSubmitted: _finish,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: GhostButton(
                  label: s.t('scanFromImage'),
                  icon: Icons.image_outlined,
                  expand: true,
                  onPressed: _pickImage,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PrimaryButton(
                  label: s.t('addToSale'),
                  icon: Icons.keyboard_return_rounded,
                  expand: true,
                  onPressed: () => _finish(_manual!.text),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ScanFrame extends StatelessWidget {
  const _ScanFrame({required this.sweep});
  final Animation<double> sweep;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: sweep,
        builder: (context, _) => Stack(
          children: [
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Tok.brass.withValues(alpha: 0.16)],
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment(0, sweep.value * 1.6 - 0.8),
              child: Container(
                height: 2,
                margin: const EdgeInsets.symmetric(horizontal: 26),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.transparent, Tok.brass, Colors.transparent],
                  ),
                  boxShadow: [
                    BoxShadow(color: Tok.brass.withValues(alpha: 0.6), blurRadius: 12),
                  ],
                ),
              ),
            ),
            for (final align in const [
              Alignment.topLeft,
              Alignment.topRight,
              Alignment.bottomLeft,
              Alignment.bottomRight,
            ])
              Align(
                alignment: align,
                child: _Corner(alignment: align),
              ),
          ],
        ),
      ),
    );
  }
}

class _Corner extends StatelessWidget {
  const _Corner({required this.alignment});
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final top = alignment.y < 0;
    final left = alignment.x < 0;
    return Container(
      width: 26,
      height: 26,
      margin: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border(
          top: top ? const BorderSide(color: Tok.brass, width: 2.5) : BorderSide.none,
          bottom: !top ? const BorderSide(color: Tok.brass, width: 2.5) : BorderSide.none,
          left: left ? const BorderSide(color: Tok.brass, width: 2.5) : BorderSide.none,
          right: !left ? const BorderSide(color: Tok.brass, width: 2.5) : BorderSide.none,
        ),
      ),
    );
  }
}

class _CameraPlaceholder extends StatelessWidget {
  const _CameraPlaceholder({required this.title, required this.onManual, required this.manualLabel});

  final String title;
  final VoidCallback onManual;
  final String manualLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Tok.bgRaised,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.no_photography_outlined, size: 26, color: Tok.textFaint),
              const SizedBox(height: 10),
              Text(title, textAlign: TextAlign.center, style: Ty.body(11.5, color: Tok.textFaint)),
              const SizedBox(height: 12),
              GhostButton(label: manualLabel, onPressed: onManual),
            ],
          ),
        ),
      ),
    );
  }
}
