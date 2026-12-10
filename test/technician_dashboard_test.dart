import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:req_rsab/features/technician/data/technician_repository.dart';
import 'package:req_rsab/features/technician/presentation/pages/technician_dashboard_page.dart';
import 'package:req_rsab/features/technician/presentation/pages/technician_login_page.dart';
import 'package:req_rsab/features/technician/presentation/pages/technician_profile_page.dart';
import 'package:req_rsab/features/technician/presentation/pages/technician_qr_scanner_page.dart';

void main() {
  testWidgets('technician login requires username and password', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: TechnicianLoginPage()));

    final usernameField = find.descendant(
      of: find.byKey(const ValueKey('technician-demo-username')),
      matching: find.byType(TextFormField),
    );
    final passwordField = find.descendant(
      of: find.byKey(const ValueKey('technician-demo-password')),
      matching: find.byType(TextFormField),
    );
    final submitButton = find.byKey(const ValueKey('technician-login-submit'));
    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(find.text('Username wajib diisi'), findsOneWidget);
    expect(find.text('Password wajib diisi'), findsOneWidget);
    expect(find.byType(TechnicianDashboardPage), findsNothing);
    expect(usernameField, findsOneWidget);
    expect(passwordField, findsOneWidget);
  });

  testWidgets('technician login stays on screen when the API rejects login', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: TechnicianLoginPage()));

    final usernameField = find.descendant(
      of: find.byKey(const ValueKey('technician-demo-username')),
      matching: find.byType(TextFormField),
    );
    final passwordField = find.descendant(
      of: find.byKey(const ValueKey('technician-demo-password')),
      matching: find.byType(TextFormField),
    );
    await tester.enterText(usernameField, 'teknisi-test');
    await tester.enterText(passwordField, 'wrong-password');
    final submitButton = find.byKey(const ValueKey('technician-login-submit'));
    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(find.byType(TechnicianDashboardPage), findsNothing);
    expect(
      find.byKey(const ValueKey('technician-demo-username')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('technician-login-submit')),
      findsOneWidget,
    );
  });

  testWidgets('technician navigation fits a narrow mobile viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: TechnicianDashboardPage(
          technicianName: 'Teknisi Demo',
          queueLoader: _loadTestQueueTickets,
          historyLoader: _loadTestHistoryTickets,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('technician-header')), findsOneWidget);
    final headerRect = tester.getRect(
      find.byKey(const ValueKey('technician-header')),
    );
    expect(headerRect.left, closeTo(0, 1));
    expect(headerRect.right, closeTo(360, 1));
    expect(find.text('Tugas Saya'), findsOneWidget);
    expect(find.text('Scan QR'), findsOneWidget);
    expect(find.text('Riwayat'), findsOneWidget);
    expect(tester.getCenter(find.text('Scan QR')).dy, greaterThan(700));
    expect(tester.takeException(), isNull);
  });

  testWidgets('history ticket details show status and completion time', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: TechnicianDashboardPage(
          technicianName: 'Teknisi Demo',
          queueLoader: _loadTestQueueTickets,
          historyLoader: _loadTestHistoryTickets,
          ticketDetailLoader: (_) async => const {
            'unit_kerja_internal': 'Administrasi Rawat Jalan',
            'pic_internal': 'Nadia Kusuma',
            'created_at': '2026-11-30 13:55:00',
            'proses_at': '2026-11-30 14:10:00',
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Komputer ruang administrasi lambat'));
    await tester.pumpAndSettle();

    final screenHeight =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    expect(
      tester.getCenter(find.byType(Dialog)).dy,
      closeTo(screenHeight / 2, 2),
    );
    final dialogRect = tester.getRect(find.byType(Dialog));
    expect(dialogRect.left, greaterThanOrEqualTo(0));
    expect(dialogRect.right, lessThanOrEqualTo(360));
    expect(dialogRect.top, greaterThanOrEqualTo(0));
    expect(dialogRect.bottom, lessThanOrEqualTo(screenHeight));
    expect(find.text('Status: Selesai'), findsOneWidget);
    expect(find.text('Unit: Administrasi Rawat Jalan'), findsOneWidget);
    expect(find.text('Pelapor: Nadia Kusuma'), findsOneWidget);
    expect(find.text('Tanggal diajukan: 30-11-2026 13:55:00'), findsOneWidget);
    expect(find.text('Mulai dikerjakan: 30-11-2026 14:10:00'), findsOneWidget);
    expect(find.text('Waktu selesai: 30 Nov 2026 • 15.30 WIB'), findsOneWidget);
    final closeButton = find.text('Tutup');
    await tester.ensureVisible(closeButton);
    await tester.tap(closeButton);
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('history date filter shows only tickets in the last seven days', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final today = DateTime.now();
    String asTimestamp(DateTime date) =>
        '${date.year}-${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')} 12:00:00';
    TechnicianTicket ticket(String number, String title, DateTime date) =>
        TechnicianTicket(
          ticketNo: number,
          title: title,
          unit: 'Unit Test',
          priority: 'Normal',
          status: 'Selesai',
          teknisiNames: const ['Teknisi Demo'],
          completedAt: asTimestamp(date),
        );

    await tester.pumpWidget(
      MaterialApp(
        home: TechnicianDashboardPage(
          technicianName: 'Teknisi Demo',
          queueLoader: () async => const [],
          historyLoader: () async => [
            ticket(
              'RECENT',
              'Tiket terbaru',
              today.subtract(const Duration(days: 2)),
            ),
            ticket(
              'OLDER',
              'Tiket lama',
              today.subtract(const Duration(days: 10)),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('7 hari'));
    await tester.pumpAndSettle();

    expect(find.text('Tiket terbaru'), findsOneWidget);
    expect(find.text('Tiket lama'), findsNothing);
    expect(find.text('1 tiket ditampilkan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('waiting ticket confirms before moving to in-progress filter', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: TechnicianDashboardPage(
          technicianName: 'Teknisi Demo',
          queueLoader: _loadTestQueueTickets,
          historyLoader: _loadTestHistoryTickets,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final startButton = find.byKey(
      const ValueKey('technician-start-work-IT-2026-0148'),
    );
    expect(startButton, findsOneWidget);

    await tester.ensureVisible(startButton);
    await tester.pumpAndSettle();
    await tester.tap(startButton);
    await tester.pumpAndSettle();
    expect(find.text('Mulai mengerjakan?'), findsOneWidget);

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(startButton, findsOneWidget);

    await tester.ensureVisible(startButton);
    await tester.pumpAndSettle();
    await tester.tap(startButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mulai kerja'));
    await tester.pumpAndSettle();

    expect(find.text('Dalam pengerjaan'), findsWidgets);
    expect(find.text('PC loket tidak terhubung ke jaringan'), findsOneWidget);
    expect(startButton, findsNothing);
    expect(
      find.textContaining('dipindahkan ke Dalam pengerjaan'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'in-progress ticket can be completed and appears in history with a note',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: TechnicianDashboardPage(
            technicianName: 'Teknisi Demo',
            queueLoader: _loadTestQueueTickets,
            historyLoader: _loadTestHistoryTickets,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final completeButton = find.byKey(
        const ValueKey('technician-complete-work-IT-2026-0142'),
      );
      expect(completeButton, findsOneWidget);

      await tester.ensureVisible(completeButton);
      await tester.pumpAndSettle();
      await tester.tap(completeButton);
      await tester.pumpAndSettle();

      expect(find.text('Selesaikan tiket?'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('technician-completion-note')),
        findsOneWidget,
      );
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(completeButton, findsOneWidget);

      await tester.ensureVisible(completeButton);
      await tester.pumpAndSettle();
      await tester.tap(completeButton);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('technician-completion-note')),
        'Perlu penggantian kabel printer.',
      );
      await tester.tap(find.text('Selesaikan'));
      await tester.pumpAndSettle();

      expect(find.text('Riwayat'), findsOneWidget);
      expect(
        find.text('Printer ruang perawat tidak bisa mencetak'),
        findsOneWidget,
      );
      expect(completeButton, findsNothing);
      expect(find.textContaining('berhasil diselesaikan'), findsOneWidget);

      await tester.tap(find.text('Printer ruang perawat tidak bisa mencetak'));
      await tester.pumpAndSettle();
      expect(find.text('Status: Selesai'), findsOneWidget);
      expect(find.text('Catatan penyelesaian'), findsOneWidget);
      expect(find.text('Perlu penggantian kabel printer.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('technician can complete a ticket without an optional note', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: TechnicianDashboardPage(
          technicianName: 'Teknisi Demo',
          queueLoader: _loadTestQueueTickets,
          historyLoader: _loadTestHistoryTickets,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final completeButton = find.byKey(
      const ValueKey('technician-complete-work-IT-2026-0142'),
    );
    await tester.ensureVisible(completeButton);
    await tester.pumpAndSettle();
    await tester.tap(completeButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Selesaikan'));
    await tester.pumpAndSettle();

    expect(
      find.text('Printer ruang perawat tidak bisa mencetak'),
      findsOneWidget,
    );
    await tester.tap(find.text('Printer ruang perawat tidak bisa mencetak'));
    await tester.pumpAndSettle();
    expect(find.text('Status: Selesai'), findsOneWidget);
    expect(find.text('Catatan penyelesaian'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('technician scan opens camera and displays the scanned QR', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final previousPlatform = MobileScannerPlatform.instance;
    final fakePlatform = _FakeMobileScannerPlatform();
    MobileScannerPlatform.instance = fakePlatform;
    addTearDown(() => MobileScannerPlatform.instance = previousPlatform);

    await tester.pumpWidget(
      MaterialApp(
        home: TechnicianDashboardPage(
          technicianName: 'Teknisi Demo',
          queueLoader: _loadTestQueueTickets,
          historyLoader: _loadTestHistoryTickets,
        ),
      ),
    );
    await tester.tap(find.byTooltip('Scan QR'));
    await tester.pumpAndSettle();

    expect(find.byType(TechnicianQrScannerPage), findsOneWidget);
    expect(find.text('Arahkan kamera ke kode QR tiket'), findsOneWidget);
    expect(fakePlatform.startCount, 1);
    expect(tester.takeException(), isNull);

    fakePlatform.barcodes.add(
      const BarcodeCapture(barcodes: [Barcode(rawValue: 'IT-2026-0142')]),
    );
    await tester.pumpAndSettle();

    expect(find.text('QR berhasil dibaca'), findsOneWidget);
    expect(find.text('IT-2026-0142'), findsOneWidget);
    expect(find.text('Teknisi Demo'), findsOneWidget);
    expect(find.text('Catatan pengerjaan (opsional)'), findsOneWidget);
    expect(fakePlatform.stopCount, 1);
    expect(tester.takeException(), isNull);

    await tester.enterText(
      find.byKey(const ValueKey('technician-scan-note')),
      'Pengerjaan belum selesai, perlu penggantian kabel.',
    );
    await tester.ensureVisible(find.text('Simpan'));
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.byType(TechnicianQrScannerPage), findsNothing);
    expect(
      find.text('Hasil scan tiket IT-2026-0142 disimpan di demo ini saja.'),
      findsOneWidget,
    );
    expect(find.text('Catatan tersimpan'), findsOneWidget);

    await tester.tap(find.text('Printer ruang perawat tidak bisa mencetak'));
    await tester.pumpAndSettle();
    expect(find.text('Catatan hasil scan'), findsOneWidget);
    expect(find.text('Teknisi: Teknisi Demo'), findsOneWidget);
    expect(
      find.text('Pengerjaan belum selesai, perlu penggantian kabel.'),
      findsOneWidget,
    );
    expect(find.text('Catatan pengerjaan (opsional)'), findsNothing);

    await tester.ensureVisible(find.text('Tutup'));
    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();
    expect(find.byType(TechnicianDashboardPage), findsOneWidget);
  });

  testWidgets('technician profile opens from header and returns to dashboard', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: TechnicianDashboardPage(
          technicianName: 'Teknisi Demo',
          queueLoader: _loadTestQueueTickets,
          historyLoader: _loadTestHistoryTickets,
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('technician-profile-button')));
    await tester.pumpAndSettle();

    expect(find.byType(TechnicianProfilePage), findsOneWidget);
    expect(find.text('Informasi akun'), findsOneWidget);
    expect(find.text('teknisi'), findsOneWidget);
    expect(find.text('Teknisi IT'), findsWidgets);

    await tester.tap(find.byTooltip('Kembali ke dashboard'));
    await tester.pumpAndSettle();

    expect(find.byType(TechnicianDashboardPage), findsOneWidget);
  });

  testWidgets('technician logout requires confirmation', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => TechnicianDashboardPage(
                        technicianName: 'Teknisi Demo',
                        queueLoader: _loadTestQueueTickets,
                        historyLoader: _loadTestHistoryTickets,
                      ),
                    ),
                  );
                },
                child: const Text('Buka dashboard'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka dashboard'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Keluar dari akun teknisi'));
    await tester.pumpAndSettle();

    expect(find.text('Keluar dari Akun?'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.byType(TechnicianDashboardPage), findsOneWidget);

    await tester.tap(find.byTooltip('Keluar dari akun teknisi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();

    expect(find.byType(TechnicianDashboardPage), findsNothing);
    expect(find.text('Buka dashboard'), findsOneWidget);
  });

  testWidgets('technician profile layout fits a narrow mobile viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: TechnicianProfilePage(
          technicianName: 'Teknisi Demo',
          username: 'teknisi',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Informasi akun'), findsOneWidget);
    final heroCenterX = tester
        .getRect(find.byKey(const ValueKey('technician-profile-hero')))
        .center
        .dx;
    expect(tester.getCenter(find.text('TD')).dx, closeTo(heroCenterX, 1));
    expect(
      tester.getCenter(find.text('Teknisi Demo').first).dx,
      closeTo(heroCenterX, 1),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('technician ticket details do not edit scan notes', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: TechnicianDashboardPage(
          technicianName: 'Teknisi Demo',
          queueLoader: _loadTestQueueTickets,
          historyLoader: _loadTestHistoryTickets,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Printer ruang perawat tidak bisa mencetak'));
    await tester.pumpAndSettle();

    expect(find.text('Catatan pengerjaan (opsional)'), findsNothing);
    expect(find.byType(TextFormField), findsNothing);
    expect(find.text('Tutup'), findsOneWidget);
  });

  testWidgets(
    'technician profile photo stays available during the demo session',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final photoBytes = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADUlEQVR4nGP4z8AAAAMBAQDJ/pLvAAAAAElFTkSuQmCC',
      );
      FilePicker.platform = _FakeFilePicker(
        FilePickerResult([
          PlatformFile(
            name: 'profile.png',
            size: photoBytes.length,
            bytes: photoBytes,
          ),
        ]),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: TechnicianDashboardPage(
            technicianName: 'Teknisi Demo',
            queueLoader: _loadTestQueueTickets,
            historyLoader: _loadTestHistoryTickets,
          ),
        ),
      );

      await tester.tap(find.byKey(const ValueKey('technician-profile-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('edit-profile-photo-button')));
      await tester.pumpAndSettle();

      expect(find.byType(Image), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Kembali ke dashboard'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('technician-profile-button')));
      await tester.pumpAndSettle();

      expect(find.byType(Image), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

Future<List<TechnicianTicket>> _loadTestTickets() async => const [
  TechnicianTicket(
    ticketNo: 'IT-2026-0142',
    title: 'Printer ruang perawat tidak bisa mencetak',
    unit: 'Rawat Inap Melati',
    priority: 'Tinggi',
    status: 'Dalam pengerjaan',
    teknisiNames: ['Teknisi Demo', 'Rekan Teknisi'],
  ),
  TechnicianTicket(
    ticketNo: 'IT-2026-0148',
    title: 'PC loket tidak terhubung ke jaringan',
    unit: 'Instalasi Gawat Darurat',
    priority: 'Normal',
    status: 'Menunggu pengerjaan',
    teknisiNames: ['Teknisi Demo'],
  ),
  TechnicianTicket(
    ticketNo: 'IT-2026-0153',
    title: 'Monitor ruang tindakan tidak menyala',
    unit: 'Poliklinik Anak',
    priority: 'Normal',
    status: 'Menunggu pengerjaan',
    teknisiNames: ['Teknisi Demo'],
  ),
  TechnicianTicket(
    ticketNo: 'IT-2026-0137',
    title: 'Komputer ruang administrasi lambat',
    unit: 'Administrasi Rawat Jalan',
    priority: 'Normal',
    status: 'Selesai',
    teknisiNames: ['Teknisi Demo'],
    completedAt: '30 Nov 2026 • 15.30 WIB',
  ),
  TechnicianTicket(
    ticketNo: 'IT-2026-0129',
    title: 'Kabel jaringan di ruang konsultasi terlepas',
    unit: 'Klinik Terpadu',
    priority: 'Normal',
    status: 'Selesai',
    teknisiNames: ['Teknisi Demo'],
    completedAt: '28 Nov 2026 • 11.45 WIB',
  ),
];

Future<List<TechnicianTicket>> _loadTestQueueTickets() async =>
    (await _loadTestTickets()).where((ticket) => !ticket.isCompleted).toList();

Future<List<TechnicianTicket>> _loadTestHistoryTickets() async =>
    (await _loadTestTickets()).where((ticket) => ticket.isCompleted).toList();

class _FakeMobileScannerPlatform extends MobileScannerPlatform {
  final StreamController<BarcodeCapture?> _barcodes =
      StreamController<BarcodeCapture?>.broadcast();
  final StreamController<TorchState> _torchStates =
      StreamController<TorchState>.broadcast();
  final StreamController<double> _zoomScaleStates =
      StreamController<double>.broadcast();

  int startCount = 0;
  int stopCount = 0;

  StreamController<BarcodeCapture?> get barcodes => _barcodes;

  @override
  Stream<BarcodeCapture?> get barcodesStream => _barcodes.stream;

  @override
  Stream<TorchState> get torchStateStream => _torchStates.stream;

  @override
  Stream<double> get zoomScaleStateStream => _zoomScaleStates.stream;

  @override
  Widget buildCameraView() => const SizedBox.expand();

  @override
  Future<MobileScannerViewAttributes> start(StartOptions startOptions) async {
    startCount++;
    return const MobileScannerViewAttributes(
      cameraDirection: CameraFacing.back,
      currentTorchMode: TorchState.off,
      numberOfCameras: 1,
      size: Size(640, 480),
    );
  }

  @override
  Future<void> stop() async {
    stopCount++;
  }

  @override
  Future<void> toggleTorch() async {}

  @override
  Future<void> dispose() async {}
}

class _FakeFilePicker extends FilePicker {
  _FakeFilePicker(this._result);

  final FilePickerResult _result;

  @override
  Future<FilePickerResult?> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    bool allowCompression = false,
    int compressionQuality = 0,
    bool allowMultiple = false,
    bool withData = false,
    bool withReadStream = false,
    bool lockParentWindow = false,
    bool readSequential = false,
  }) async => _result;
}
