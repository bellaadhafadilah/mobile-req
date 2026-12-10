// ============================================================
//  api_service.dart
//  Satu file untuk semua komunikasi ke backend Laravel.
//
//  Cara ganti Base URL:
//    Ubah nilai [baseUrl] di bawah sesuai target:
//    - Android Emulator  : http://10.0.2.2:8000/api/v1
//    - iOS Simulator     : http://127.0.0.1:8000/api/v1
//    - Perangkat fisik   : http://<IP-LAN-KOMPUTER>:8000/api/v1
//    - Production        : https://<HOST-PRODUCTION>/api/v1
// ============================================================

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show VoidCallback;

import '../core/network/api_client.dart';
import '../features/admin/data/admin_monitoring_repository.dart';
import '../features/admin/data/admin_repository.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/technician/data/technician_repository.dart';

export '../core/network/api_client.dart';
export '../features/admin/data/admin_monitoring_repository.dart';
export '../features/admin/data/admin_repository.dart';
export '../features/auth/data/auth_repository.dart';
export '../features/technician/data/technician_repository.dart';

// ------------------------------------------------------------------
// MODEL — hasil tiket setelah submit permintaan / komplain
// ------------------------------------------------------------------
class TicketResult {
  const TicketResult({required this.ticketNo, required this.message});
  final String ticketNo;
  final String message;
}

// ------------------------------------------------------------------
// MODEL — data dashboard (ringkasan)
// ------------------------------------------------------------------
class DashboardData {
  const DashboardData({required this.raw});
  final Map<String, dynamic> raw;

  // Helper akses langsung
  dynamic operator [](String key) => raw[key];
}

// ------------------------------------------------------------------
// MODEL — item komplain di halaman daftar
// ------------------------------------------------------------------
class KomplainItem {
  const KomplainItem({required this.raw});
  final Map<String, dynamic> raw;

  String get ticketNo => raw['ticket_no']?.toString() ?? '';
  String get status => raw['status']?.toString() ?? '';
  String get keterangan => raw['keterangan']?.toString() ?? '';
  dynamic operator [](String key) => raw[key];
}

// ------------------------------------------------------------------
// MODEL — hasil paginasi daftar komplain
// ------------------------------------------------------------------
class KomplainListResult {
  const KomplainListResult({required this.items, required this.meta});
  final List<KomplainItem> items;
  final Map<String, dynamic> meta; // current_page, last_page, total, dll.
}

class MyTicketsResult {
  const MyTicketsResult({required this.tickets, required this.summary});

  final List<Map<String, dynamic>> tickets;
  final Map<String, dynamic> summary;

  factory MyTicketsResult.fromResponse(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is List) {
      return MyTicketsResult(
        tickets: _ticketMaps(data),
        summary: _mapValue(response['meta']) ?? const {},
      );
    }
    if (data is! Map) {
      throw const FormatException('Respons daftar tiket tidak valid.');
    }

    final payload = Map<String, dynamic>.from(data);
    for (final key in const ['tickets', 'items', 'data']) {
      final value = payload[key];
      if (value is List) {
        return MyTicketsResult(
          tickets: _ticketMaps(value),
          summary:
              _mapValue(payload['summary']) ??
              _mapValue(response['meta']) ??
              _inlineTicketSummary(payload),
        );
      }
    }

    final tickets = <Map<String, dynamic>>[];
    var foundTicketList = false;
    for (final key in const ['komplains', 'komplain']) {
      final value = payload[key];
      if (value is List) {
        foundTicketList = true;
        tickets.addAll(_ticketMaps(value, defaultType: 'Komplain'));
      }
    }
    for (final key in const ['permintaans', 'permintaan']) {
      final value = payload[key];
      if (value is List) {
        foundTicketList = true;
        tickets.addAll(_ticketMaps(value, defaultType: 'Permintaan'));
      }
    }
    if (!foundTicketList) {
      throw const FormatException('Daftar tiket tidak ditemukan pada respons.');
    }

    return MyTicketsResult(
      tickets: tickets,
      summary:
          _mapValue(payload['summary']) ??
          _mapValue(response['meta']) ??
          _inlineTicketSummary(payload),
    );
  }

  static List<Map<String, dynamic>> _ticketMaps(
    List<dynamic> values, {
    String? defaultType,
  }) {
    return values.map((value) {
      if (value is! Map) {
        throw const FormatException('Format item tiket tidak valid.');
      }
      final item = Map<String, dynamic>.from(value);
      if (defaultType != null &&
          !item.containsKey('type') &&
          !item.containsKey('ticket_type') &&
          !item.containsKey('jenis_tiket') &&
          !item.containsKey('jenis')) {
        item['ticket_type'] = defaultType;
      }
      return item;
    }).toList();
  }

  static Map<String, dynamic>? _mapValue(Object? value) =>
      value is Map ? Map<String, dynamic>.from(value) : null;

  static Map<String, dynamic> _inlineTicketSummary(
    Map<String, dynamic> payload,
  ) {
    return {
      if (payload.containsKey('needs_rating'))
        'needs_rating': payload['needs_rating'],
      if (payload.containsKey('in_progress'))
        'in_progress': payload['in_progress'],
    };
  }
}

// ------------------------------------------------------------------
// MODEL — detail tiket (permintaan atau komplain)
// ------------------------------------------------------------------
class TicketDetail {
  const TicketDetail({required this.detail, required this.history});
  final Map<String, dynamic> detail;
  final List<Map<String, dynamic>> history;
}

// ------------------------------------------------------------------
// MODEL — pilihan form dari GET options
// ------------------------------------------------------------------
class FormOptions {
  const FormOptions({required this.raw});
  final Map<String, dynamic> raw;

  List<String> get units => (raw['units'] as List? ?? [])
      .map((unit) {
        final name = unit is Map ? unit['name'] : unit;
        return name?.toString().trim() ?? '';
      })
      .where((name) => name.isNotEmpty)
      .toList();

  List<String> get tipes =>
      (raw['tipes'] as List? ?? []).map((e) => e.toString()).toList();

  List<String> get ruangans =>
      (raw['ruangans'] as List? ?? []).map((e) => e.toString()).toList();

  List<Map<String, dynamic>> get statuses => (raw['statuses'] as List? ?? [])
      .map((e) => Map<String, dynamic>.from(e as Map))
      .toList();
}

// ==================================================================
//  ApiService — Facade terpusat (backwards-compatible) yang mendelegasikan
//  komunikasi ke [MobileApiClient] dan repository per domain.
// ==================================================================
class ApiService {
  ApiService._() {
    _api = MobileApiClient(
      tokenProvider: () => _authToken,
      onUnauthorized: () => onUnauthorized?.call(),
    );
    auth = AuthRepository(_api);
    admin = AdminRepository(_api);
    monitoring = AdminMonitoringRepository(_api);
    technician = TechnicianRepository(_api);
  }

  static final ApiService instance = ApiService._();

  String? _authToken;
  VoidCallback? onUnauthorized;

  String? get authToken => _authToken;

  void setAuthToken(String? token) {
    final normalized = token?.trim();
    _authToken = (normalized == null || normalized.isEmpty) ? null : normalized;
  }

  late final MobileApiClient _api;
  late final AuthRepository auth;
  late final AdminRepository admin;
  late final AdminMonitoringRepository monitoring;
  late final TechnicianRepository technician;

  // ----------------------------------------------------------------
  // HEALTH — ping untuk cek koneksi ke backend
  // ----------------------------------------------------------------

  /// Cek apakah server bisa dijangkau.
  /// Lempar [ApiException] jika gagal.
  Future<bool> ping() async {
    await _api.get('ping');
    return true;
  }

  // ----------------------------------------------------------------
  // OPTIONS — data pilihan untuk isi form (unit, tipe, dll.)
  // ----------------------------------------------------------------

  /// Ambil pilihan form: unit kerja, tipe permintaan, ruangan, status.
  Future<FormOptions> getOptions() async {
    final res = await _api.get('options');
    return FormOptions(raw: res['data'] as Map<String, dynamic>? ?? {});
  }

  // ----------------------------------------------------------------
  // DASHBOARD — ringkasan permintaan dan komplain
  // ----------------------------------------------------------------

  /// Ambil ringkasan dashboard.
  /// [tanggalAwal] dan [tanggalAkhir] format YYYY-MM-DD (opsional).
  Future<DashboardData> getDashboard({
    String? tanggalAwal,
    String? tanggalAkhir,
  }) async {
    final query = <String, String>{};
    if (tanggalAwal != null) query['tanggal_awal'] = tanggalAwal;
    if (tanggalAkhir != null) query['tanggal_akhir'] = tanggalAkhir;

    final res = await _api.get(
      'dashboard',
      query: query.isEmpty ? null : query,
    );
    return DashboardData(raw: res['data'] as Map<String, dynamic>? ?? {});
  }

  // ----------------------------------------------------------------
  // PERMINTAAN — kirim form & cek status tiket
  // ----------------------------------------------------------------

  /// Kirim form permintaan IT (tanpa lampiran).
  ///
  /// - [unitKerja]       : unit kerja pelapor
  /// - [unitKerjaLainnya]: wajib diisi jika [unitKerja] == 'Lainnya'
  /// - [permintaan]      : jenis permintaan (harus ada di GET options)
  /// - [pic]             : nama pengusul
  /// - [email]           : email aktif
  /// - [noTelpon]        : nomor telepon
  /// - [keterangan]      : deskripsi permintaan
  Future<TicketResult> submitPermintaan({
    required String unitKerja,
    String? unitKerjaLainnya,
    required String permintaan,
    required String pic,
    required String email,
    required String noTelpon,
    required String keterangan,
  }) async {
    final payload = <String, dynamic>{
      'unit_kerja': unitKerja,
      'permintaan': permintaan,
      'pic': pic,
      'email': email,
      'no_telpon': noTelpon,
      'keterangan': keterangan,
    };
    if (unitKerja == 'Lainnya' && unitKerjaLainnya != null) {
      payload['unit_kerja_lainnya'] = unitKerjaLainnya;
    }

    final res = await _api.postJson('permintaan', payload);
    final data = res['data'] as Map<String, dynamic>;
    return TicketResult(
      ticketNo: data['ticket_no']?.toString() ?? '',
      message: res['message']?.toString() ?? 'Permintaan berhasil dikirim.',
    );
  }

  /// Kirim form permintaan IT DENGAN lampiran file (multipart).
  ///
  /// Gunakan ini jika user memilih file via FilePicker.
  /// Batas: maks 10 file, 5 MB per file, format JPG/JPEG/PNG/PDF.
  Future<TicketResult> submitPermintaanWithFiles({
    required String unitKerja,
    String? unitKerjaLainnya,
    required String permintaan,
    required String pic,
    required String email,
    required String noTelpon,
    required String keterangan,
    required List<PlatformFile> files,
    ProgressCallback? onSendProgress,
    CancelToken? cancelToken,
  }) async {
    if (files.length > 10) {
      throw const ApiException(0, 'Maksimal 10 file yang dapat dilampirkan.');
    }

    const maxSizeBytes = 5 * 1024 * 1024; // 5 MB
    for (final f in files) {
      if (f.size > maxSizeBytes) {
        throw ApiException(0, 'File "${f.name}" melebihi batas ukuran 5 MB.');
      }
    }

    final fields = <String, dynamic>{
      'unit_kerja': unitKerja,
      'permintaan': permintaan,
      'pic': pic,
      'email': email,
      'no_telpon': noTelpon,
      'keterangan': keterangan,
    };
    if (unitKerja == 'Lainnya' && unitKerjaLainnya != null) {
      fields['unit_kerja_lainnya'] = unitKerjaLainnya;
    }

    final multipartFiles = <MapEntry<String, MultipartFile>>[];
    for (final file in files) {
      final path = file.path;
      final bytes = file.bytes;
      if (path != null) {
        multipartFiles.add(
          MapEntry(
            'file_upload[]',
            await MultipartFile.fromFile(path, filename: file.name),
          ),
        );
      } else if (bytes != null) {
        multipartFiles.add(
          MapEntry(
            'file_upload[]',
            MultipartFile.fromBytes(bytes, filename: file.name),
          ),
        );
      } else {
        throw ApiException(0, 'Data file "${file.name}" tidak tersedia.');
      }
    }

    final decoded = await _api.postMultipart(
      'permintaan',
      fields: fields,
      files: multipartFiles,
      onSendProgress: onSendProgress,
      cancelToken: cancelToken,
    );
    final data = decoded['data'] as Map<String, dynamic>;
    return TicketResult(
      ticketNo: data['ticket_no']?.toString() ?? '',
      message: decoded['message']?.toString() ?? 'Permintaan berhasil dikirim.',
    );
  }

  /// Cek status tiket permintaan berdasarkan nomor tiket.
  Future<TicketDetail> getPermintaanStatus(String ticketNo) async {
    final res = await _api.get(
      'permintaan/status/${Uri.encodeComponent(ticketNo)}',
    );
    final data = res['data'] as Map<String, dynamic>;
    return TicketDetail(
      detail: Map<String, dynamic>.from(data['detail'] as Map? ?? {}),
      history: (data['history'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
    );
  }

  // ----------------------------------------------------------------
  // KOMPLAIN — kirim form & cek status tiket & daftar komplain
  // ----------------------------------------------------------------

  /// Kirim form komplain IT — pelapor INTERNAL.
  ///
  /// - [unitKerjaInternal]: unit kerja pelapor
  /// - [picInternal]      : nama pelapor
  /// - [permintaan]       : kategori (Hardware, Jaringan, Software, dll.)
  /// - [noTelepon]        : nomor telepon
  /// - [kerusakan]        : judul kerusakan singkat
  /// - [keterangan]       : deskripsi detail
  Future<TicketResult> submitKomplainInternal({
    required String unitKerjaInternal,
    required String picInternal,
    required String permintaan,
    required String noTelepon,
    required String kerusakan,
    required String keterangan,
  }) async {
    final res = await _api.postJson('komplain', {
      'jenis_pelapor': 'internal',
      'unit_kerja_internal': unitKerjaInternal,
      'pic_internal': picInternal,
      'permintaan': permintaan,
      'no_telepon': noTelepon,
      'kerusakan': kerusakan,
      'keterangan': keterangan,
    });
    final data = res['data'] as Map<String, dynamic>;
    return TicketResult(
      ticketNo: data['ticket_no']?.toString() ?? '',
      message: res['message']?.toString() ?? 'Komplain berhasil dikirim.',
    );
  }

  /// Kirim form komplain IT — pelapor EKSTERNAL.
  ///
  /// - [lokasiExternal]: lokasi / ruangan pelapor
  /// - [picEksternal]  : nama pelapor
  /// - [permintaan]    : kategori (Hardware, Jaringan, Software, dll.)
  /// - [noTelepon]     : nomor telepon
  /// - [kerusakan]     : judul kerusakan singkat
  /// - [keterangan]    : deskripsi detail
  Future<TicketResult> submitKomplainEksternal({
    required String lokasiExternal,
    required String picEksternal,
    required String permintaan,
    required String noTelepon,
    required String kerusakan,
    required String keterangan,
  }) async {
    final res = await _api.postJson('komplain', {
      'jenis_pelapor': 'external',
      'lokasi_external': lokasiExternal,
      'pic_eksternal': picEksternal,
      'permintaan': permintaan,
      'no_telepon': noTelepon,
      'kerusakan': kerusakan,
      'keterangan': keterangan,
    });
    final data = res['data'] as Map<String, dynamic>;
    return TicketResult(
      ticketNo: data['ticket_no']?.toString() ?? '',
      message: res['message']?.toString() ?? 'Komplain berhasil dikirim.',
    );
  }

  /// Ambil daftar komplain dengan filter opsional.
  ///
  /// - [search]       : cari berdasarkan kata kunci / nomor tiket
  /// - [statusId]     : filter berdasarkan ID status
  /// - [unitKerja]    : filter berdasarkan unit kerja
  /// - [tanggalAwal]  : format YYYY-MM-DD
  /// - [tanggalAkhir] : format YYYY-MM-DD
  /// - [page]         : halaman (default 1)
  /// - [perPage]      : jumlah per halaman (maks 50)
  Future<KomplainListResult> getKomplainList({
    String? search,
    int? statusId,
    String? unitKerja,
    String? tanggalAwal,
    String? tanggalAkhir,
    int page = 1,
    int perPage = 15,
  }) async {
    final query = <String, String>{
      'page': page.toString(),
      'per_page': perPage.toString(),
    };
    if (search != null && search.isNotEmpty) query['search'] = search;
    if (statusId != null) query['status_id'] = statusId.toString();
    if (unitKerja != null && unitKerja.isNotEmpty) {
      query['unit_kerja'] = unitKerja;
    }
    if (tanggalAwal != null) query['tanggal_awal'] = tanggalAwal;
    if (tanggalAkhir != null) query['tanggal_akhir'] = tanggalAkhir;

    final res = await _api.get('komplain', query: query);
    final rawList = (res['data'] as List? ?? []);
    return KomplainListResult(
      items: rawList
          .map((e) => KomplainItem(raw: Map<String, dynamic>.from(e as Map)))
          .toList(),
      meta: Map<String, dynamic>.from(res['meta'] as Map? ?? {}),
    );
  }

  /// Ambil tiket yang dimiliki oleh pelapor yang sedang login.
  Future<MyTicketsResult> getMyTickets({
    int? statusId,
    int page = 1,
    int perPage = 50,
  }) async {
    final query = <String, String>{
      'page': page.toString(),
      'per_page': perPage.toString(),
      if (statusId != null) 'status_id': statusId.toString(),
    };
    final response = await _api.get('my/tickets', query: query);
    return MyTicketsResult.fromResponse(response);
  }

  /// Cek status tiket komplain berdasarkan nomor tiket.
  Future<TicketDetail> getKomplainStatus(String ticketNo) async {
    final res = await _api.get(
      'komplain/status/${Uri.encodeComponent(ticketNo)}',
    );
    final data = res['data'] as Map<String, dynamic>;
    return TicketDetail(
      detail: Map<String, dynamic>.from(data['detail'] as Map? ?? {}),
      history: (data['history'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
    );
  }

  /// Kirim rating/ulasan untuk tiket komplain.
  ///
  /// Hanya bisa dikirim jika status_id == 2 dan ulasan_at == null.
  /// - [rating]         : nilai 1–5
  /// - [ulasanKategori] : kategori ulasan (mis. 'Baik Sekali')
  /// - [ulasan]         : komentar opsional
  Future<bool> submitUlasan({
    required String ticketNo,
    required int rating,
    required String ulasanKategori,
    String? ulasan,
  }) async {
    final payload = <String, dynamic>{
      'rating': rating,
      'ulasan_kategori': ulasanKategori,
    };
    if (ulasan != null && ulasan.isNotEmpty) payload['ulasan'] = ulasan;

    await _api.postJson(
      'komplain/${Uri.encodeComponent(ticketNo)}/ulasan',
      payload,
    );
    return true;
  }

  // ----------------------------------------------------------------
  // AUTH & ADMIN — didelegasikan ke repository per domain
  // ----------------------------------------------------------------

  Future<LoginUserResult> login({
    required String username,
    required String password,
  }) => auth.login(username: username, password: password);

  Future<PelaporProfile> getProfile() => auth.getProfile();

  Future<void> updateProfile({
    required String name,
    required String jenisPelapor,
    required String unitKerja,
    required String ruangan,
    required String noTelepon,
    String? extension,
  }) => auth.updateProfile(
    name: name,
    jenisPelapor: jenisPelapor,
    unitKerja: unitKerja,
    ruangan: ruangan,
    noTelepon: noTelepon,
    extension: extension,
  );

  Future<void> register({
    required String name,
    required String username,
    required String email,
    required String password,
    required String jenisPelapor,
    required String unitKerja,
    required String ruangan,
    required String noTelepon,
    String? extension,
  }) => auth.register(
    name: name,
    username: username,
    email: email,
    password: password,
    jenisPelapor: jenisPelapor,
    unitKerja: unitKerja,
    ruangan: ruangan,
    noTelepon: noTelepon,
    extension: extension,
  );

  Future<void> logout() async {
    await auth.logout();
    setAuthToken(null);
  }

  Future<AdminDashboardKomplainData> getAdminDashboardKomplain({
    required String bulan,
  }) => admin.getDashboardKomplain(bulan: bulan);

  Future<KomplainItem> submitAdminTindakLanjut({
    required String ticketNo,
    required int statusId,
    List<int>? teknisiIds,
    String? catatan,
  }) async {
    final data = await admin.submitTindakLanjut(
      ticketNo: ticketNo,
      statusId: statusId,
      teknisiIds: teknisiIds,
      catatan: catatan,
    );
    return KomplainItem(raw: data);
  }

  Future<Map<String, dynamic>> getAdminMonitoringSmart() =>
      monitoring.getMonitoringSmart();

  Future<Map<String, dynamic>> cancelAdminMonitoringSmartQuery({
    required String mode,
  }) => monitoring.cancelMonitoringSmartQuery(mode: mode);

  Future<List<Map<String, dynamic>>> getAdminSerenicUnsentEncounters({
    String? startDate,
    String? endDate,
  }) => monitoring.getSerenicUnsentEncounters(
    startDate: startDate,
    endDate: endDate,
  );

  Future<Map<String, dynamic>> sendAdminSerenicAction(String action) =>
      monitoring.sendSerenicAction(action);

  Future<List<Map<String, dynamic>>> getAdminUsers() => monitoring.getUsers();

  Future<List<Map<String, dynamic>>> getAdminAplikasi() =>
      monitoring.getAplikasi();

  Future<TechnicianQueue> getTechnicianQueue() => technician.getQueue();

  Future<List<TechnicianTicket>> getTechnicianHistory() =>
      technician.getHistory();

  Future<List<Map<String, dynamic>>> getTechnicianNotifications() =>
      technician.getNotifications();

  Future<Map<String, dynamic>> claimTechnicianKomplain(String ticketNo) =>
      technician.claimKomplain(ticketNo);

  Future<Map<String, dynamic>> joinTechnicianKomplain(String ticketNo) =>
      technician.joinKomplain(ticketNo);

  Future<Map<String, dynamic>> resumeTechnicianKomplain(
    String ticketNo, {
    String? catatan,
  }) => technician.resumeKomplain(ticketNo, catatan: catatan);

  Future<Map<String, dynamic>> startTechnicianKomplain(
    String ticketNo, {
    int? assignId,
    String? catatan,
  }) => technician.startProcessKomplain(
    ticketNo,
    assignId: assignId,
    catatan: catatan,
  );

  Future<Map<String, dynamic>> cancelTechnicianKomplain(
    String ticketNo, {
    required String alasan,
  }) => technician.cancelKomplain(ticketNo, alasan: alasan);

  Future<Map<String, dynamic>> completeTechnicianKomplain(
    String ticketNo, {
    required int assignId,
    String? catatan,
  }) => technician.completeKomplain(
    ticketNo,
    assignId: assignId,
    catatan: catatan,
  );

  Future<Map<String, dynamic>> submitTechnicianPendingNote(
    String ticketNo, {
    required String catatan,
  }) => technician.submitPendingNote(ticketNo, catatan: catatan);
}
