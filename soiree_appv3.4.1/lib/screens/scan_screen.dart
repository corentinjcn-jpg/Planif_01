import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../invite.dart';

/// Scanne le QR code d'une soirée. Rend le code de la soirée (ou null si on revient en arrière).
/// Accepte le lien https://…/join/CODE, l'ancien soiree://join/CODE ou un simple code.
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});
  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final _controller = MobileScannerController(formats: const [BarcodeFormat.qrCode]);
  bool _done = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_done) return;
    for (final b in capture.barcodes) {
      final raw = b.rawValue?.trim();
      if (raw == null || raw.isEmpty) continue;
      final uri = Uri.tryParse(raw);
      final code = (uri != null ? inviteCodeFromUri(uri) : null) ??
          (RegExp(r'^[A-Za-z0-9]{4,12}$').hasMatch(raw) ? raw.toUpperCase() : null);
      if (code == null) continue;
      _done = true;
      Navigator.pop(context, code);
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scanner un QR code')),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (context, error) => const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Impossible d\'utiliser l\'appareil photo. Autorise-le dans les réglages '
                  'du téléphone, ou colle le code / le lien à la place.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 3),
                borderRadius: BorderRadius.circular(24),
              ),
            ),
          ),
          const Align(
            alignment: Alignment(0, .8),
            child: Text('Place le QR code de la soirée dans le cadre',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
