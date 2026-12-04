import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../l10n/l10n.dart';
import '../services/book_search.dart';

/// Scannt den ISBN-Barcode auf der Rückseite eines Buchs und gibt die ISBN
/// zurück. Die Erkennung läuft auf dem Gerät; es wird kein Bild gespeichert.
class BarcodeScanScreen extends StatefulWidget {
  const BarcodeScanScreen({super.key});

  @override
  State<BarcodeScanScreen> createState() => _BarcodeScanScreenState();
}

class _BarcodeScanScreenState extends State<BarcodeScanScreen> {
  final _controller = MobileScannerController(
    formats: const [BarcodeFormat.ean13],
    detectionSpeed: DetectionSpeed.normal,
  );

  /// Nach dem ersten Treffer nichts mehr annehmen (die Kamera liefert weiter).
  bool _done = false;

  /// Ein Barcode wurde gelesen, war aber keine ISBN.
  bool _notIsbn = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_done || capture.barcodes.isEmpty) return;
    for (final barcode in capture.barcodes) {
      final isbn = isbnFromBarcode(barcode.rawValue);
      if (isbn != null) {
        _done = true;
        HapticFeedback.mediumImpact();
        Navigator.of(context).pop(isbn);
        return;
      }
    }
    if (!_notIsbn) setState(() => _notIsbn = true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(l10n.scanTitle),
        backgroundColor: Colors.black54,
        foregroundColor: Colors.white,
        actions: [
          ValueListenableBuilder(
            valueListenable: _controller,
            builder: (context, state, _) {
              if (!state.isRunning || state.torchState == TorchState.unavailable) {
                return const SizedBox.shrink();
              }
              final on = state.torchState == TorchState.on;
              return IconButton(
                icon: Icon(on ? Icons.flashlight_off : Icons.flashlight_on),
                tooltip: on ? l10n.torchOff : l10n.torchOn,
                onPressed: _controller.toggleTorch,
              );
            },
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          final frame = Rect.fromCenter(
            center: size.center(Offset.zero),
            width: (size.width - 64).clamp(200, 360),
            height: 170,
          );
          return Stack(
            children: [
              MobileScanner(
                controller: _controller,
                onDetect: _onDetect,
                scanWindow: frame,
                errorBuilder: (context, error) => _ScanError(
                  text: error.errorCode == MobileScannerErrorCode.permissionDenied
                      ? l10n.scanPermissionDenied
                      : l10n.scanUnavailable,
                ),
              ),
              ValueListenableBuilder(
                valueListenable: _controller,
                builder: (context, state, _) {
                  if (state.error != null) return const SizedBox.shrink();
                  return Stack(
                    children: [
                      Positioned.fromRect(
                        rect: frame,
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.white, width: 3),
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 24,
                        right: 24,
                        top: frame.bottom + 24,
                        child: _Hint(
                          text: _notIsbn ? l10n.scanNotIsbn : l10n.scanHint,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.black54,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white),
        ),
      ),
    );
  }
}

class _ScanError extends StatelessWidget {
  const _ScanError({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.no_photography_outlined,
                size: 48,
                color: Colors.white70,
              ),
              const SizedBox(height: 16),
              Text(
                text,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
