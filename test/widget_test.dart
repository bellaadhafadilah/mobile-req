import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:req_rsab/features/status/presentation/pages/cek_status_page.dart';
import 'package:req_rsab/features/komplain/presentation/pages/komplain_form_page.dart';
import 'package:req_rsab/features/permintaan/presentation/pages/request_form_page.dart';
import 'package:req_rsab/features/dashboard_req/presentation/pages/dashboard_req_page.dart';
import 'package:req_rsab/features/auth/presentation/pages/login_page.dart';
import 'package:req_rsab/features/auth/presentation/pages/pelapor_profile_page.dart';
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

void main() {
  test('FormOptions extracts unit names from API objects', () {
    final options = FormOptions(
      raw: {
        'units': [
          {'name': 'Instalasi Farmasi'},
          {'name': ' Komite Mutu '},
          {'name': null},
        ],
      },
    );

    expect(options.units, ['Instalasi Farmasi', 'Komite Mutu']);
  });

  test('Completed unrated complaint can be reviewed', () {
    expect(
      canSubmitTicketReview(
        type: 'Komplain',
        status: 'Selesai',
        statusId: 4,
        hasReview: false,
      ),
      isTrue,
    );
    expect(
      canSubmitTicketReview(
        type: 'Komplain',
        status: 'Selesai',
        statusId: 4,
        hasReview: true,
      ),
      isFalse,
    );
    expect(
      canSubmitTicketReview(
        type: 'Permintaan',
        status: 'Selesai',
        statusId: 4,
        hasReview: false,
      ),
      isFalse,
    );
  });

  testWidgets('CekStatusPage render test', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: CekStatusPage()));

    expect(find.text('Cek Status Tiket'), findsOneWidget);
    expect(find.byType(DropdownButtonFormField<String>), findsNothing);
    expect(find.text('Kembali'), findsOneWidget);
    expect(find.text('Submit'), findsOneWidget);
  });

  testWidgets('KomplainFormPage render test', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(home: KomplainFormPage(profileLoader: _emptyReporterProfile)),
    );

    expect(find.text('Form Komplain IT'), findsOneWidget);
    expect(find.text('Hardware'), findsOneWidget);
    expect(find.text('Jaringan'), findsOneWidget);
    expect(find.text('Software'), findsOneWidget);
    expect(find.text('Sistem Aplikasi'), findsOneWidget);
    expect(find.text('Submit'), findsOneWidget);
    expect(find.text('Kembali'), findsOneWidget);
  });

  testWidgets('KomplainFormPage prefills reporter data from profile', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: KomplainFormPage(
          profileLoader: () async => const PelaporProfile(
            name: 'Rina Kusuma',
            username: 'rina',
            email: 'rina@example.com',
            jenisPelapor: 'external',
            unitKerja: 'OSDM',
            ruangan: 'Ruang Melati, Lantai 1',
            noTelepon: '08123456789',
            extension: '1234',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final externalRadio = find.byWidgetPredicate(
      (widget) => widget is Radio<String> && widget.value == 'External',
    );
    expect(tester.widget<Radio<String>>(externalRadio).groupValue, 'External');
    final internalRadio = find.byWidgetPredicate(
      (widget) => widget is Radio<String> && widget.value == 'Internal',
    );
    await tester.ensureVisible(internalRadio);
    await tester.tap(internalRadio);
    await tester.pumpAndSettle();

    for (final value in const [
      'Rina Kusuma',
      'OSDM',
      'Ruang Melati, Lantai 1',
      '08123456789',
      '1234',
    ]) {
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is TextFormField && widget.controller?.text == value,
        ),
        findsOneWidget,
        reason: 'Expected profile field "$value" to be prefilled',
      );
    }
  });

  testWidgets('Profile loading does not overwrite reporter edits in progress', (
    WidgetTester tester,
  ) async {
    final profileCompleter = Completer<PelaporProfile>();
    await tester.pumpWidget(
      MaterialApp(
        home: KomplainFormPage(profileLoader: () => profileCompleter.future),
      ),
    );

    final nameField = find.byKey(const ValueKey('complaint-reporter-name'));
    await tester.ensureVisible(nameField);
    await tester.enterText(nameField, 'Nama yang diisi manual');
    final externalRadio = find.byWidgetPredicate(
      (widget) => widget is Radio<String> && widget.value == 'External',
    );
    await tester.ensureVisible(externalRadio);
    await tester.tap(externalRadio);
    await tester.pump();

    profileCompleter.complete(
      const PelaporProfile(
        name: 'Nama dari profil',
        username: 'rina',
        email: 'rina@example.com',
        jenisPelapor: 'internal',
        unitKerja: 'OSDM',
        ruangan: 'Ruang Melati',
        noTelepon: '08123456789',
        extension: '1234',
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is TextFormField &&
            widget.controller?.text == 'Nama yang diisi manual',
      ),
      findsOneWidget,
    );
    final reporterType = tester.widget<Radio<String>>(
      find.byWidgetPredicate(
        (widget) => widget is Radio<String> && widget.value == 'External',
      ),
    );
    expect(reporterType.groupValue, 'External');
  });

  testWidgets('KomplainFormPage shows fields for selected reporter type', (
    WidgetTester tester,
  ) async {
    Finder label(String text) => find.byWidgetPredicate(
      (widget) =>
          widget is RichText && widget.text.toPlainText().contains(text),
    );

    await tester.pumpWidget(
      MaterialApp(home: KomplainFormPage(profileLoader: _emptyReporterProfile)),
    );

    expect(label('Unit Kerja'), findsOneWidget);
    expect(label('Ruangan'), findsOneWidget);
    expect(label('Nama Pelapor'), findsOneWidget);

    await tester.tap(
      find.byWidgetPredicate(
        (widget) => widget is Radio<String> && widget.value == 'External',
      ),
    );
    await tester.pumpAndSettle();

    expect(label('Unit Kerja'), findsNothing);
    expect(label('Ruangan'), findsOneWidget);
    expect(label('Nama Pelapor'), findsOneWidget);
    expect(label('Kategori Komplain'), findsOneWidget);
    expect(label('No Telepon'), findsOneWidget);
    expect(label('Extension'), findsOneWidget);
  });

  testWidgets('Komplain phone number input is limited to 13 digits', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: KomplainFormPage(profileLoader: _emptyReporterProfile)),
    );

    final phoneField = find.byKey(const ValueKey('complaint-phone'));
    await tester.ensureVisible(phoneField);
    await tester.enterText(phoneField, '123456789012345');
    await tester.pump();

    expect(
      tester.widget<TextFormField>(phoneField).controller!.text,
      '1234567890123',
    );
  });

  testWidgets('RequestFormPage render test', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: RequestFormPage()));
    await tester.pumpAndSettle();

    expect(find.text('Form Permintaan Layanan IT'), findsOneWidget);
    expect(find.byType(DropdownButtonFormField<String>), findsOneWidget);
    expect(find.text('Captcha'), findsOneWidget);
    expect(find.text('Masukkan captcha'), findsOneWidget);
    expect(find.text('Kirim Permintaan'), findsOneWidget);
  });

  testWidgets('RequestFormPage prefills available reporter profile data', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: RequestFormPage(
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
      tester
          .widget<TextFormField>(
            find.byKey(const ValueKey('request-unit-field')),
          )
          .controller!
          .text,
      'Instalasi Farmasi',
    );
    expect(
      tester
          .widget<TextFormField>(
            find.byKey(const ValueKey('request-name-field')),
          )
          .controller!
          .text,
      'Rina Kusuma',
    );
    expect(
      tester
          .widget<TextFormField>(
            find.byKey(const ValueKey('request-email-field')),
          )
          .controller!
          .text,
      'rina@example.com',
    );
    expect(
      tester
          .widget<TextFormField>(
            find.byKey(const ValueKey('request-phone-field')),
          )
          .controller!
          .text,
      '08123456789',
    );
  });

  testWidgets('RequestFormPage profile loading preserves manual field edits', (
    WidgetTester tester,
  ) async {
    final profileCompleter = Completer<PelaporProfile>();
    await tester.pumpWidget(
      MaterialApp(
        home: RequestFormPage(profileLoader: () => profileCompleter.future),
      ),
    );

    for (final entry in const {
      'request-name-field': 'Nama manual',
      'request-email-field': 'manual@example.com',
      'request-phone-field': '08123456789',
    }.entries) {
      final field = find.byKey(ValueKey(entry.key));
      await tester.ensureVisible(field);
      await tester.enterText(field, entry.value);
    }

    profileCompleter.complete(
      const PelaporProfile(
        name: 'Nama dari profil',
        username: 'rina',
        email: 'rina@example.com',
        jenisPelapor: 'internal',
        unitKerja: 'Instalasi Farmasi',
        ruangan: 'Ruang Melati',
        noTelepon: '08111111111',
        extension: '',
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<TextFormField>(
            find.byKey(const ValueKey('request-name-field')),
          )
          .controller!
          .text,
      'Nama manual',
    );
    expect(
      tester
          .widget<TextFormField>(
            find.byKey(const ValueKey('request-email-field')),
          )
          .controller!
          .text,
      'manual@example.com',
    );
    expect(
      tester
          .widget<TextFormField>(
            find.byKey(const ValueKey('request-phone-field')),
          )
          .controller!
          .text,
      '08123456789',
    );
    expect(
      tester
          .widget<TextFormField>(
            find.byKey(const ValueKey('request-unit-field')),
          )
          .controller!
          .text,
      'Instalasi Farmasi',
    );
  });

  testWidgets('PelaporProfilePage saves the edited profile fields', (
    WidgetTester tester,
  ) async {
    Map<String, String?>? submitted;
    await tester.pumpWidget(
      MaterialApp(
        home: PelaporProfilePage(
          profileLoader: () async => const PelaporProfile(
            name: 'Rina Kusuma',
            username: 'rina',
            email: 'rina@example.com',
            jenisPelapor: 'internal',
            unitKerja: 'OSDM',
            ruangan: 'Ruang Melati',
            noTelepon: '08123456789',
            extension: '1234',
          ),
          profileUpdater:
              ({
                required String name,
                required String jenisPelapor,
                required String unitKerja,
                required String ruangan,
                required String noTelepon,
                String? extension,
              }) async {
                submitted = {
                  'name': name,
                  'jenisPelapor': jenisPelapor,
                  'unitKerja': unitKerja,
                  'ruangan': ruangan,
                  'noTelepon': noTelepon,
                  'extension': extension,
                };
              },
        ),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> editProfileField(String key, String value) async {
      final field = find.descendant(
        of: find.byKey(ValueKey(key)),
        matching: find.byType(TextFormField),
      );
      await tester.ensureVisible(field);
      await tester.enterText(field, value);
    }

    await editProfileField('profile-name-field', 'Rina Kusuma Baru');
    await editProfileField('profile-unit-field', 'Instalasi Farmasi');
    await editProfileField('profile-room-field', 'Ruang Anggrek');
    await editProfileField('profile-phone-field', '08123456780');
    await editProfileField('profile-extension-field', '4321');

    final saveButton = find.text('Simpan Profil');
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(submitted, {
      'name': 'Rina Kusuma Baru',
      'jenisPelapor': 'internal',
      'unitKerja': 'Instalasi Farmasi',
      'ruangan': 'Ruang Anggrek',
      'noTelepon': '08123456780',
      'extension': '4321',
    });
    expect(find.text('Profil berhasil diperbarui.'), findsOneWidget);
  });

  testWidgets('DashboardReqPage render test', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: DashboardReqPage()));

    expect(find.text('Daftar Komplain IT'), findsWidgets);
    expect(find.byType(Image), findsWidgets);
    expect(find.text('Nama Pengusul'), findsWidgets);
    expect(find.text('Tanggal Awal'), findsOneWidget);
    expect(find.text('Tanggal Akhir'), findsOneWidget);
    expect(find.text('Cari'), findsOneWidget);
    expect(find.text('Buat Baru'), findsOneWidget);
    expect(find.text('Nomor Tiket'), findsOneWidget);

    await tester.pumpAndSettle();
  });

  testWidgets('LoginPage render test', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginPage()));

    expect(find.text('Masuk ke Sistem'), findsOneWidget);
    expect(find.text('Nama Unit'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Masuk ke Akun'), findsOneWidget);
    expect(find.text('Belum punya akun?'), findsOneWidget);
    expect(find.text('Daftar'), findsOneWidget);
  });

  testWidgets('LoginPage opens registration page from Daftar link', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoginPage()));

    final registerLink = find.byKey(const ValueKey('login-register-link'));
    await tester.ensureVisible(registerLink);
    await tester.pumpAndSettle();
    await tester.tap(registerLink);
    await tester.pumpAndSettle();

    expect(find.text('Daftar Akun Unit'), findsOneWidget);
    expect(find.text('Unit kerja'), findsOneWidget);
    expect(find.text('Ruangan'), findsOneWidget);
  });
}
