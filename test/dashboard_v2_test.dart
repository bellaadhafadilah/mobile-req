import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:req_rsab/features/admin/presentation/pages/admin_dashboard_page.dart';
import 'package:req_rsab/features/auth/presentation/pages/login_page.dart';
import 'package:req_rsab/features/status/presentation/pages/cek_status_page.dart';
import 'package:req_rsab/core/ui/background/aurora_background.dart';
import 'package:req_rsab/core/ui/components/glass_button.dart';
import 'package:req_rsab/core/ui/glass/glass_surface.dart';
import 'package:req_rsab/core/ui/motion/liquid_motion.dart';
import 'package:req_rsab/core/ui/shell/glass_floating_nav_bar.dart';
import 'package:req_rsab/core/ui/theme/liquid_glass_theme.dart';
import 'package:req_rsab/core/ui/tokens/dashboard_v2_tokens.dart';
import 'package:req_rsab/features/dashboard_req/presentation/pages/dashboard_req_page.dart';
import 'package:req_rsab/features/komplain/presentation/pages/komplain_form_page.dart';
import 'package:req_rsab/features/permintaan/presentation/pages/request_form_page.dart';
import 'package:req_rsab/features/home/presentation/pages/home_page.dart';
import 'package:req_rsab/features/technician/presentation/pages/technician_dashboard_page.dart';
import 'package:req_rsab/features/technician/presentation/pages/technician_notifications_page.dart';
import 'package:req_rsab/services/api_service.dart';

Future<PelaporProfile> _emptyReporterProfile() async => const PelaporProfile(
  name: '',
  username: '',
  email: '',
  jenisPelapor: null,
  unitKerja: '',
  ruangan: '',
  noTelepon: '',
  extension: '',
);

double _contrastRatio(Color foreground, Color background) {
  final fg = Color.alphaBlend(foreground, background);
  final l1 = fg.computeLuminance();
  final l2 = background.computeLuminance();
  final lighter = l1 > l2 ? l1 : l2;
  final darker = l1 > l2 ? l2 : l1;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  test('Dashboard v2 color pairs satisfy WCAG AA (>= 4.5:1)', () {
    // Tipografi dan ikon di atas latar solid & kapsul kaca.
    for (final bg in const [
      DashboardV2Tokens.backgroundLight,
      Color(0xFFFFFFFF),
    ]) {
      expect(
        _contrastRatio(DashboardV2Tokens.eyebrowBlue, bg),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(DashboardV2Tokens.textPrimary, bg),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(DashboardV2Tokens.textSubheading, bg),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(DashboardV2Tokens.textSubtitle, bg),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(DashboardV2Tokens.iconPrimary, bg),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(DashboardV2Tokens.chevron, bg),
        greaterThanOrEqualTo(4.5),
      );
    }

    // Kartu aksi utama varian tinted
    const tintedSolid = Color(0xFF005F70);
    expect(
      _contrastRatio(Colors.white, tintedSolid),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrastRatio(DashboardV2Tokens.tintedSubtitle, tintedSolid),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrastRatio(DashboardV2Tokens.tintedArrowIcon, Colors.white),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets('AuroraBackground uses solid theme colors without gradients', (
    WidgetTester tester,
  ) async {
    final backgroundFinder = find.descendant(
      of: find.byType(AuroraBackground),
      matching: find.byType(ColoredBox),
    );
    final gradientFinder = find.descendant(
      of: find.byType(AuroraBackground),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).gradient != null,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: LiquidGlassTheme.light(),
        home: const AuroraBackground(child: SizedBox.shrink()),
      ),
    );
    expect(
      tester.widget<ColoredBox>(backgroundFinder).color,
      DashboardV2Tokens.backgroundLight,
    );
    expect(gradientFinder, findsNothing);

    await tester.pumpWidget(
      MaterialApp(
        theme: LiquidGlassTheme.light(),
        home: Theme(
          data: LiquidGlassTheme.dark(),
          child: const AuroraBackground(child: SizedBox.shrink()),
        ),
      ),
    );
    expect(
      tester.widget<ColoredBox>(backgroundFinder).color,
      DashboardV2Tokens.backgroundDark,
    );
    expect(gradientFinder, findsNothing);
    expect(tester.getSize(find.byType(AuroraBackground)), const Size(800, 600));
  });

  testWidgets(
    'HomePage v2 enforces exact 2 active BackdropFilters and 0 in fallback modes',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(theme: LiquidGlassTheme.light(), home: const HomePage()),
      );
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(BackdropFilter), findsNWidgets(2));

      // Reduce Transparency / High Contrast
      await tester.pumpWidget(
        MaterialApp(
          theme: LiquidGlassTheme.light(),
          home: const MediaQuery(
            data: MediaQueryData(accessibleNavigation: true),
            child: HomePage(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(BackdropFilter), findsNothing);

      // Low-end / non-Impeller fallback switch
      GlassSurface.lowEndFallbackMode = true;
      addTearDown(() => GlassSurface.lowEndFallbackMode = false);

      await tester.pumpWidget(
        MaterialApp(theme: LiquidGlassTheme.light(), home: const HomePage()),
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(BackdropFilter), findsNothing);
    },
  );

  testWidgets(
    'HomePage v2 renders official logo, exact dimensions, and handles 1.3x / 1.5x scale cleanly',
    (WidgetTester tester) async {
      for (final viewport in const [
        (Size(390, 844), 1.3),
        (Size(360, 800), 1.5),
      ]) {
        tester.view.physicalSize = viewport.$1;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          MaterialApp(
            theme: LiquidGlassTheme.light(),
            home: MediaQuery(
              data: MediaQueryData(
                size: viewport.$1,
                textScaler: TextScaler.linear(viewport.$2),
              ),
              child: const HomePage(),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 350));
        expect(tester.takeException(), isNull);
      }

      // Logo checks
      final imageWidget = tester.widget<Image>(find.byType(Image).first);
      expect(imageWidget.fit, BoxFit.contain);
      expect(imageWidget.semanticLabel, 'Logo Kemenkes RSAB Harapan Kita');
      expect(
        find.bySemanticsLabel('Logo Kemenkes RSAB Harapan Kita'),
        findsOneWidget,
      );

      // Geometry checks on standard 390x844
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      await tester.pumpWidget(
        MaterialApp(theme: LiquidGlassTheme.light(), home: const HomePage()),
      );
      await tester.pump(const Duration(milliseconds: 350));

      final logoutHeaderSize = tester.getSize(find.byTooltip('Keluar'));
      expect(logoutHeaderSize.width, greaterThanOrEqualTo(48.0));
      expect(logoutHeaderSize.height, greaterThanOrEqualTo(48.0));
      final profileHeaderSize = tester.getSize(find.byTooltip('Profil'));
      expect(profileHeaderSize.width, greaterThanOrEqualTo(48.0));
      expect(profileHeaderSize.height, greaterThanOrEqualTo(48.0));

      expect(find.text('Request Permintaan Baru'), findsNothing);
      expect(find.text('Aksi Cepat'), findsNothing);
      expect(find.text('Ajukan Komplain'), findsNothing);
      expect(find.text('Lacak Tiket'), findsNothing);

      for (final menuTitle in const ['Dashboard Permintaan']) {
        final cardRect = tester.getRect(
          find.ancestor(
            of: find.text(menuTitle),
            matching: find.byType(GlassSurface),
          ),
        );
        expect(cardRect.height, greaterThanOrEqualTo(92.0));
      }

      await tester.tap(find.byTooltip('Profil'));
      await tester.pumpAndSettle();
      expect(find.text('Profil Pelapor'), findsOneWidget);
    },
  );

  testWidgets('HomePage header shows the profile name and unit', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: LiquidGlassTheme.light(),
        home: HomePage(
          profileLoader: () async => const PelaporProfile(
            name: 'Rina Kusuma',
            username: 'rina',
            email: 'rina@example.com',
            jenisPelapor: 'internal',
            unitKerja: 'Instalasi Farmasi',
            ruangan: 'Ruang Melati',
            noTelepon: '08123456789',
            extension: '',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('dashboard-reporter-name')),
      findsOneWidget,
    );
    expect(find.text('Rina Kusuma'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('dashboard-reporter-unit')),
      findsOneWidget,
    );
    expect(find.text('Instalasi Farmasi'), findsOneWidget);
    expect(find.byTooltip('Profil'), findsOneWidget);
    expect(find.byTooltip('Keluar'), findsOneWidget);
  });

  testWidgets(
    'All 5 additional screens use AuroraBackground, v2 GlassSurface, <= 3 BackdropFilters, and 0 in fallback',
    (WidgetTester tester) async {
      final screens = <Widget>[
        const LoginPage(),
        const CekStatusPage(),
        const RequestFormPage(),
        KomplainFormPage(profileLoader: _emptyReporterProfile),
        const DashboardReqPage(),
      ];

      for (final screen in screens) {
        for (final isDark in [false, true]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: LiquidGlassTheme.light(),
              darkTheme: LiquidGlassTheme.dark(),
              themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
              home: screen,
            ),
          );
          await tester.pump(const Duration(milliseconds: 350));

          expect(find.byType(AuroraBackground), findsOneWidget);
          expect(find.byType(GlassSurface), findsWidgets);
          expect(
            tester.widgetList(find.byType(BackdropFilter)).length,
            lessThanOrEqualTo(3),
          );
        }

        // High Contrast & Reduce Transparency drop BackdropFilter count to 0
        for (final mq in const [
          MediaQueryData(highContrast: true),
          MediaQueryData(accessibleNavigation: true),
        ]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: LiquidGlassTheme.light(),
              home: MediaQuery(data: mq, child: screen),
            ),
          );
          await tester.pump(const Duration(milliseconds: 350));
          expect(find.byType(BackdropFilter), findsNothing);
        }
      }
    },
  );

  testWidgets(
    'LiquidFocusGlow and LiquidTapScale animate and respect disableAnimations',
    (WidgetTester tester) async {
      for (final disableAnimations in [false, true]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: LiquidGlassTheme.light(),
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: disableAnimations),
              child: Scaffold(
                body: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      LiquidFocusGlow(
                        child: TextFormField(
                          decoration: const InputDecoration(hintText: 'Fokus'),
                        ),
                      ),
                      const SizedBox(height: 12),
                      LiquidTapScale(
                        child: ElevatedButton(
                          onPressed: () {},
                          child: const Text('Tekan'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.byType(TextFormField));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        final gesture = await tester.startGesture(
          tester.getCenter(find.text('Tekan')),
        );
        await tester.pump(const Duration(milliseconds: 50));
        await gesture.up();
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'LoginPage routes Admin account automatically to AdminDashboardPage without manual role switcher',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(theme: LiquidGlassTheme.light(), home: const LoginPage()),
      );
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('User Pemohon'), findsNothing);
      expect(find.text('Admin IT'), findsNothing);

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'admin.it');
      await tester.enterText(fields.at(1), 'secret123');
      final loginBtn = find.text('Masuk ke Akun');
      await tester.ensureVisible(loginBtn);
      await tester.tap(loginBtn);

      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      expect(find.text('PANEL ADMIN IT'), findsOneWidget);
      expect(find.text('Dashboard Komplain'), findsWidgets);
      expect(find.text('Dashboard Monitoring Komplain IT'), findsOneWidget);
      expect(find.text('Periode Bulan'), findsOneWidget);
      expect(find.text('Tampilkan'), findsOneWidget);
      expect(find.text('Menunggu Ulasan'), findsOneWidget);
      expect(find.text('Total Periode'), findsOneWidget);
      expect(find.text('Performa Teknisi - November 2026'), findsOneWidget);
    },
  );

  testWidgets(
    'AdminDashboardPage separates ticket acceptance from technician assignment',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: LiquidGlassTheme.light(),
          home: const AdminDashboardPage(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));

      // Navigasi langsung lewat Bottom Bar ke Monitoring (Smart & Serenic)
      await tester.tap(
        find.descendant(
          of: find.byType(GlassFloatingNavBar),
          matching: find.text('Monitoring'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Monitoring SmartV1'), findsOneWidget);
      expect(find.text('Monitoring Database SMART'), findsOneWidget);
      expect(find.text('Smart'), findsOneWidget);
      expect(find.text('Serenic'), findsOneWidget);

      await tester.tap(find.text('Serenic'));
      await tester.pumpAndSettle();
      expect(find.text('Monitoring Integrasi Serenic'), findsOneWidget);

      // Pindah ke tab Master (User & Aplikasi SIMRS)
      await tester.tap(
        find.descendant(
          of: find.byType(GlassFloatingNavBar),
          matching: find.text('Master'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Master User'), findsOneWidget);
      expect(find.text('Aplikasi SIMRS'), findsOneWidget);

      // Pindah ke tab Permintaan (List Permintaan) dan buka sheet Tindak Lanjut
      await tester.tap(
        find.descendant(
          of: find.byType(GlassFloatingNavBar),
          matching: find.text('Permintaan'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('#REQ-2026-0104'), findsOneWidget);
      expect(find.text('#KMP-2026-0219'), findsNothing);
      expect(find.text('Acc'), findsOneWidget);
      expect(find.text('Petugas'), findsNothing);

      final acceptButton = find.text('Acc').first;
      await tester.ensureVisible(acceptButton);
      await tester.tap(acceptButton);
      await tester.pumpAndSettle();
      expect(find.text('Terima Tiket?'), findsOneWidget);
      await tester.tap(find.text('Acc').last);
      await tester.pumpAndSettle();
      expect(find.text('#REQ-2026-0104'), findsNothing);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('admin-workflow-assigned')));
      await tester.pumpAndSettle();
      expect(find.text('#REQ-2026-0102'), findsOneWidget);
      expect(find.text('#REQ-2026-0104'), findsOneWidget);
      expect(find.text('Ditugaskan'), findsNWidgets(3));
      expect(find.text('Mulai Proses'), findsNothing);
      expect(find.text('Tindak Lanjut'), findsNothing);

      final petugasButton = find.text('Petugas').first;
      await tester.ensureVisible(petugasButton);
      await tester.tap(petugasButton);
      await tester.pumpAndSettle();
      expect(find.text('Pilih Petugas Teknisi'), findsOneWidget);
      expect(find.text('Eka Wijaya — Database & Integrasi'), findsWidgets);
      expect(find.text('Tugaskan'), findsOneWidget);
      final citraOption = find.text('Citra Lestari — SIMRS & Aplikasi').last;
      await tester.ensureVisible(citraOption);
      await tester.tap(citraOption);
      await tester.pumpAndSettle();
      final budiOption = find
          .text('Budi Santoso — Infrastruktur & Server')
          .last;
      await tester.ensureVisible(budiOption);
      await tester.tap(budiOption);
      await tester.pumpAndSettle();
      expect(find.text('2 teknisi dipilih'), findsOneWidget);
      await tester.tap(find.text('Tugaskan'));
      await tester.pumpAndSettle();
      expect(find.text('#REQ-2026-0102'), findsOneWidget);

      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      final processTab = find.byKey(const ValueKey('admin-workflow-process'));
      await tester.ensureVisible(processTab);
      await tester.tap(processTab);
      await tester.pumpAndSettle();
      expect(find.text('#KMP-2026-0219'), findsOneWidget);
      expect(find.text('#REQ-2026-0102'), findsNothing);
      expect(find.text('#REQ-2026-0104'), findsOneWidget);
      expect(find.textContaining('Citra Lestari'), findsOneWidget);
      expect(find.textContaining('Budi Santoso'), findsOneWidget);
      expect(find.text('Tindak Lanjut'), findsNWidgets(2));

      final tindakBtn = find
          .descendant(
            of: find.byType(GlassButton),
            matching: find.text('Tindak Lanjut'),
          )
          .first;
      await tester.ensureVisible(tindakBtn);
      await tester.tap(tindakBtn);
      await tester.pumpAndSettle();

      expect(find.text('Tindak Lanjut Tiket'), findsOneWidget);
      expect(find.text('Ubah Status Tiket'), findsOneWidget);
      expect(find.text('Assign Teknisi IT'), findsOneWidget);

      final statusDropdown = find.byKey(
        const ValueKey('tindak-lanjut-status-dropdown'),
      );
      await tester.ensureVisible(statusDropdown);
      await tester.tap(statusDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Proses').last);
      await tester.pumpAndSettle();

      const techName = 'Citra Lestari — SIMRS & Aplikasi';
      final teknisiDropdown = find.byKey(
        const ValueKey('tindak-lanjut-teknisi-dropdown'),
      );
      await tester.ensureVisible(teknisiDropdown);
      await tester.tap(teknisiDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text(techName).last);
      await tester.pumpAndSettle();

      final noteField = find.byType(TextFormField).last;
      await tester.ensureVisible(noteField);
      await tester.enterText(noteField, 'Sedang dikerjakan tim SIMRS');
      await tester.pump();

      final saveBtn = find.text('Simpan Tindak Lanjut');
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(find.text('Teknisi: $techName'), findsWidgets);
    },
  );

  testWidgets(
    'TechnicianDashboardPage opens notifications and marks them as read',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: LiquidGlassTheme.light(),
          home: TechnicianDashboardPage(
            technicianName: 'Eka Wijaya',
            queueLoader: () async => const [
              TechnicianTicket(
                ticketNo: 'IT-2026-0148',
                title: 'PC loket tidak terhubung ke jaringan',
                unit: 'Loket',
                priority: 'Tinggi',
                status: 'Menunggu pengerjaan',
                teknisiNames: ['Eka Wijaya'],
              ),
            ],
            historyLoader: () async => const [],
            notificationLoader: () async => const [
              TechnicianNotification(
                id: 'assignment-0148',
                title: 'Tugas baru ditugaskan',
                message: 'PC loket tidak terhubung ke jaringan • IT-2026-0148',
                timeLabel: 'Baru saja',
                icon: Icons.assignment_rounded,
                ticketNumber: 'IT-2026-0148',
              ),
              TechnicianNotification(
                id: 'progress-0142',
                title: 'Tugas sedang dikerjakan',
                message:
                    'Printer ruang perawat tidak bisa mencetak • IT-2026-0142',
                timeLabel: 'Hari ini',
                icon: Icons.engineering_rounded,
                ticketNumber: 'IT-2026-0142',
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('technician-unread-notification-count')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey('technician-notification-button')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Notifikasi'), findsOneWidget);
      expect(find.text('2 belum dibaca'), findsOneWidget);
      await tester.tap(find.text('Tugas baru ditugaskan'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('technician-notification-detail-dialog')),
        findsOneWidget,
      );
      expect(find.text('1 belum dibaca'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('technician-notification-detail-close')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Notifikasi'), findsOneWidget);
      expect(find.text('1 belum dibaca'), findsOneWidget);
      await tester.tap(find.text('Baca semua'));
      await tester.pumpAndSettle();
      expect(find.text('0 belum dibaca'), findsOneWidget);

      await tester.tap(find.byTooltip('Kembali ke Dashboard Teknisi'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('technician-unread-notification-count')),
        findsNothing,
      );

      await tester.tap(
        find.byKey(const ValueKey('technician-notification-button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tugas baru ditugaskan'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('technician-notification-detail-dialog')),
        findsOneWidget,
      );
      expect(find.text('Detail notifikasi'), findsOneWidget);
      expect(
        find.text('PC loket tidak terhubung ke jaringan • IT-2026-0148'),
        findsWidgets,
      );
      await tester.tap(
        find.byKey(const ValueKey('technician-notification-detail-close')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Notifikasi'), findsOneWidget);
    },
  );

  test('TechnicianNotification parses nested Laravel notification data', () {
    final notification = TechnicianNotification.fromJson({
      'id': 'notification-1',
      'data': {
        'title': 'Tugas baru ditugaskan',
        'message': 'Tiket IT-2026-0148 telah ditugaskan.',
        'ticket_no': 'IT-2026-0148',
      },
      'read_at': '2026-12-10T09:30:00Z',
      'created_at': '2026-12-10T09:00:00Z',
    });

    expect(notification.id, 'notification-1');
    expect(notification.title, 'Tugas baru ditugaskan');
    expect(notification.message, 'Tiket IT-2026-0148 telah ditugaskan.');
    expect(notification.ticketNumber, 'IT-2026-0148');
    expect(notification.isRead, isTrue);
    expect(notification.icon, Icons.assignment_rounded);
  });

  testWidgets(
    'TechnicianNotificationsPage fits a narrow screen with larger text',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: LiquidGlassTheme.light(),
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 800),
              textScaler: TextScaler.linear(1.5),
            ),
            child: TechnicianNotificationsPage(
              notifications: const [
                TechnicianNotification(
                  id: 'notice-1',
                  title: 'Tugas baru ditugaskan',
                  message: 'Tiket IT-2026-0148 siap dikerjakan.',
                  timeLabel: 'Baru saja',
                  icon: Icons.assignment_rounded,
                  ticketNumber: 'IT-2026-0148',
                ),
              ],
              onNotificationsChanged: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Notifikasi'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'AdminDashboardPage enforces <= 3 BackdropFilters, 0 in fallback, and zero overflow at 360x800 @ 1.5x',
    (WidgetTester tester) async {
      for (final isDark in [false, true]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: LiquidGlassTheme.light(),
            darkTheme: LiquidGlassTheme.dark(),
            themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
            home: const AdminDashboardPage(),
          ),
        );
        await tester.pump(const Duration(milliseconds: 350));
        expect(
          tester.widgetList(find.byType(BackdropFilter)).length,
          lessThanOrEqualTo(3),
        );
      }

      for (final mq in const [
        MediaQueryData(highContrast: true),
        MediaQueryData(accessibleNavigation: true),
      ]) {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          MaterialApp(
            theme: LiquidGlassTheme.light(),
            home: MediaQuery(data: mq, child: const AdminDashboardPage()),
          ),
        );
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.byType(BackdropFilter), findsNothing);
      }

      await tester.pumpWidget(const SizedBox.shrink());
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: LiquidGlassTheme.light(),
          home: const MediaQuery(
            data: MediaQueryData(
              size: Size(360, 800),
              textScaler: TextScaler.linear(1.5),
            ),
            child: AdminDashboardPage(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'HomePage logout button returns to LoginPage for switching between User and Admin',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(theme: LiquidGlassTheme.light(), home: const HomePage()),
      );
      await tester.pump(const Duration(milliseconds: 350));

      final logoutBtn = find.byTooltip('Keluar');
      expect(logoutBtn, findsOneWidget);
      final logoutSize = tester.getSize(logoutBtn);
      expect(logoutSize.width, greaterThanOrEqualTo(48.0));
      expect(logoutSize.height, greaterThanOrEqualTo(48.0));

      await tester.tap(logoutBtn);
      await tester.pumpAndSettle();

      expect(find.text('Keluar dari Akun?'), findsOneWidget);
      await tester.tap(find.text('Keluar'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.text('Masuk ke Sistem'), findsOneWidget);
    },
  );
}
