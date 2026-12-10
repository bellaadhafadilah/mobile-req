import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'package:req_rsab/core/ui/tokens/dashboard_v2_tokens.dart';

class TechnicianQrScannerPage extends StatefulWidget {
  const TechnicianQrScannerPage({super.key, required this.technicianName});

  final String technicianName;

  @override
  State<TechnicianQrScannerPage> createState() =>
      _TechnicianQrScannerPageState();
}

class _TechnicianQrScannerPageState extends State<TechnicianQrScannerPage> {
  final MobileScannerController _controller = MobileScannerController(
    facing: CameraFacing.back,
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  final TextEditingController _noteController = TextEditingController();

  String? _scannedValue;

  @override
  void dispose() {
    _noteController.dispose();
    unawaited(_controller.dispose());
    super.dispose();
  }

  Future<void> _handleDetection(BarcodeCapture capture) async {
    if (_scannedValue != null) return;

    String? value;
    for (final barcode in capture.barcodes) {
      final rawValue = barcode.rawValue?.trim();
      if (rawValue != null && rawValue.isNotEmpty) {
        value = rawValue;
        break;
      }
    }

    if (value == null || !mounted) return;

    setState(() => _scannedValue = value);
    await _controller.stop();
  }

  Future<void> _scanAgain() async {
    _noteController.clear();
    setState(() => _scannedValue = null);
    await _controller.start();
  }

  @override
  Widget build(BuildContext context) {
    final accent = DashboardV2Tokens.primaryIcon(context);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _handleDetection,
            errorBuilder: _buildScannerError,
            placeholderBuilder: (_) => const ColoredBox(color: Colors.black),
            overlayBuilder: (context, constraints) => SizedBox.expand(
              child: CustomPaint(
                painter: _QrScannerOverlayPainter(accent: accent),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 20, 0),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Tutup pemindai',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Scan QR Tiket',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 12,
                  ),
                  child: Text(
                    _scannedValue == null
                        ? 'Arahkan kamera ke kode QR tiket'
                        : 'Periksa tiket dan lengkapi catatan',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Spacer(),
                _buildBottomPanel(context, accent),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomPanel(BuildContext context, Color accent) {
    final scannedValue = _scannedValue;
    final visibleHeight =
        MediaQuery.sizeOf(context).height -
        MediaQuery.viewInsetsOf(context).bottom;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: visibleHeight * 0.58),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.68),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(
            top: BorderSide(color: Colors.white.withValues(alpha: 0.16)),
          ),
        ),
        child: scannedValue == null
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ValueListenableBuilder<MobileScannerState>(
                    valueListenable: _controller,
                    builder: (context, state, _) => IconButton.filledTonal(
                      tooltip: 'Nyalakan atau matikan lampu',
                      onPressed: state.torchState == TorchState.unavailable
                          ? null
                          : () async => _controller.toggleTorch(),
                      icon: Icon(
                        state.torchState == TorchState.on
                            ? Icons.flash_on_rounded
                            : Icons.flash_off_rounded,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Flexible(
                    child: Text(
                      'Pastikan QR berada di dalam bingkai',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ),
                ],
              )
            : SingleChildScrollView(
                child: _buildScanResultForm(context, accent, scannedValue),
              ),
      ),
    );
  }

  Widget _buildScanResultForm(
    BuildContext context,
    Color accent,
    String ticketCode,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(Icons.check_circle_rounded, color: accent),
            const SizedBox(width: 8),
            const Text(
              'QR berhasil dibaca',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
          child: Column(
            children: [
              _ScanInfoRow(
                label: 'Kode tiket',
                value: ticketCode,
                icon: Icons.confirmation_number_outlined,
              ),
              Divider(color: Colors.white.withValues(alpha: 0.14), height: 18),
              _ScanInfoRow(
                label: 'Nama teknisi',
                value: widget.technicianName,
                icon: Icons.person_outline_rounded,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Catatan pengerjaan (opsional)',
          style: TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 7),
        TextField(
          key: const ValueKey('technician-scan-note'),
          controller: _noteController,
          minLines: 2,
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            hintText:
                'Contoh: Pengerjaan belum selesai, perlu penggantian kabel.',
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _scanAgain,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Scan lagi'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(color: accent),
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: () => _saveScan(ticketCode),
                icon: const Icon(Icons.save_outlined),
                label: const Text('Simpan'),
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _saveScan(String ticketCode) {
    Navigator.of(context).pop(
      TechnicianQrScanResult(
        ticketCode: ticketCode,
        technicianName: widget.technicianName,
        note: _noteController.text.trim(),
      ),
    );
  }

  Widget _buildScannerError(
    BuildContext context,
    MobileScannerException error,
  ) {
    final message = switch (error.errorCode) {
      MobileScannerErrorCode.permissionDenied =>
        'Izin kamera ditolak. Izinkan akses kamera untuk memindai QR.',
      MobileScannerErrorCode.unsupported =>
        'Kamera tidak tersedia atau perangkat ini tidak mendukung pemindaian.',
      _ => 'Kamera gagal dibuka. Periksa izin kamera dan coba lagi.',
    };

    return ColoredBox(
      color: Colors.black,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.no_photography_outlined,
                color: Colors.white70,
                size: 44,
              ),
              const SizedBox(height: 16),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, height: 1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TechnicianQrScanResult {
  const TechnicianQrScanResult({
    required this.ticketCode,
    required this.technicianName,
    required this.note,
  });

  final String ticketCode;
  final String technicianName;
  final String note;
}

class _ScanInfoRow extends StatelessWidget {
  const _ScanInfoRow({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.white70),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(color: Colors.white60, fontSize: 11),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QrScannerOverlayPainter extends CustomPainter {
  const _QrScannerOverlayPainter({required this.accent});

  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final frameSize = math.min(
      280.0,
      math.min(size.width - 48, size.height * 0.42),
    );
    if (frameSize <= 0) return;

    final frame = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.52),
      width: frameSize,
      height: frameSize,
    );
    final cutout = Path()
      ..addRRect(RRect.fromRectAndRadius(frame, const Radius.circular(24)));
    final overlay = Path.combine(
      PathOperation.difference,
      Path()..addRect(Offset.zero & size),
      cutout,
    );
    canvas.drawPath(
      overlay,
      Paint()..color = Colors.black.withValues(alpha: 0.48),
    );

    final cornerLength = frameSize * 0.14;
    final cornerPaint = Paint()
      ..color = accent
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final corner in [
      (frame.left, frame.top, 1.0, 1.0),
      (frame.right, frame.top, -1.0, 1.0),
      (frame.left, frame.bottom, 1.0, -1.0),
      (frame.right, frame.bottom, -1.0, -1.0),
    ]) {
      final path = Path()
        ..moveTo(corner.$1, corner.$2 + corner.$4 * cornerLength)
        ..lineTo(corner.$1, corner.$2)
        ..lineTo(corner.$1 + corner.$3 * cornerLength, corner.$2);
      canvas.drawPath(path, cornerPaint);
    }
  }

  @override
  bool shouldRepaint(_QrScannerOverlayPainter oldDelegate) =>
      oldDelegate.accent != accent;
}
