import '../../../core/network/api_client.dart';

class TechnicianTicket {
  const TechnicianTicket({
    required this.ticketNo,
    required this.title,
    required this.unit,
    required this.priority,
    required this.status,
    required this.teknisiNames,
    this.statusId,
    this.assignId,
    this.isAssignmentComplete,
    this.reporterName,
    this.createdAt,
    this.startedAt,
    this.completedAt,
    this.completionNote,
    this.myRating,
    this.isRatingEligible,
  });

  final String ticketNo;
  final String title;
  final String unit;
  final String priority;
  final String status;
  final List<String> teknisiNames;
  final int? statusId;
  final int? assignId;
  final bool? isAssignmentComplete;
  final String? reporterName;
  final String? createdAt;
  final String? startedAt;
  final String? completedAt;
  final String? completionNote;
  final double? myRating;
  final bool? isRatingEligible;

  bool get isHighPriority =>
      priority.toLowerCase() == 'tinggi' ||
      priority.toLowerCase() == 'high' ||
      priority.toLowerCase() == 'urgent';

  bool get isCompleted => isAssignmentComplete ?? status == 'Selesai';

  TechnicianTicket copyWith({
    String? status,
    bool? isAssignmentComplete,
    String? unit,
    String? reporterName,
    String? createdAt,
    String? startedAt,
    String? completedAt,
    String? completionNote,
    bool clearCompletionNote = false,
  }) => TechnicianTicket(
    ticketNo: ticketNo,
    title: title,
    unit: unit ?? this.unit,
    priority: priority,
    status: status ?? this.status,
    teknisiNames: teknisiNames,
    statusId: statusId,
    assignId: assignId,
    isAssignmentComplete: isAssignmentComplete ?? this.isAssignmentComplete,
    reporterName: reporterName ?? this.reporterName,
    createdAt: createdAt ?? this.createdAt,
    startedAt: startedAt ?? this.startedAt,
    completedAt: completedAt ?? this.completedAt,
    completionNote: clearCompletionNote
        ? null
        : completionNote ?? this.completionNote,
    myRating: myRating,
    isRatingEligible: isRatingEligible,
  );

  TechnicianTicket withDetails(Map<String, dynamic> detail) => copyWith(
    unit: _readFirstString(detail, const [
      'unit_kerja_internal',
      'lokasi_external',
      'unit_kerja',
      'ruangan',
    ], fallback: unit),
    reporterName: _readFirstString(detail, const [
      'pic_internal',
      'pic_eksternal',
      'pic',
      'nama_pelapor',
      'pelapor',
    ], fallback: reporterName ?? ''),
    createdAt: _readFirstString(detail, const [
      'created_at',
      'tanggal_pengajuan',
      'tanggal',
    ], fallback: createdAt ?? ''),
    startedAt: _readFirstString(detail, const [
      'proses_at',
      'started_at',
      'mulai_at',
    ], fallback: startedAt ?? ''),
  );

  factory TechnicianTicket.fromJson(
    Map<String, dynamic> json, {
    String fallbackStatus = 'Menunggu pengerjaan',
    String? statusOverride,
  }) {
    final ticketNo = _readFirstString(json, const [
      'ticket_no',
      'no_tiket',
      'nomor_tiket',
    ]);
    if (ticketNo.isEmpty) {
      throw const FormatException('Data tiket tidak memiliki nomor tiket.');
    }

    final rawStatus = _readFirstString(json, const [
      'status_name',
      'nama_status',
      'status',
    ], fallback: fallbackStatus);
    final normalizedStatus = _normalizeStatus(rawStatus, fallbackStatus);
    final processStartedAt = json['proses_at'];
    final hasProcessTimestamp = json.containsKey('proses_at');
    final isAssignmentComplete = _readBool(
      json['is_end'] ?? json['assignment_is_end'],
    );
    final status = normalizedStatus == 'Selesai'
        ? isAssignmentComplete == false
              ? 'Dalam pengerjaan'
              : normalizedStatus
        : hasProcessTimestamp
        ? processStartedAt == null || processStartedAt.toString().trim().isEmpty
              ? 'Menunggu pengerjaan'
              : 'Dalam pengerjaan'
        : statusOverride ?? normalizedStatus;

    return TechnicianTicket(
      ticketNo: ticketNo,
      title: _readFirstString(json, const [
        'kerusakan',
        'judul',
        'permintaan',
        'keterangan',
        'deskripsi',
      ], fallback: 'Tiket Komplain IT'),
      unit: _readFirstString(json, const [
        'unit_kerja_internal',
        'lokasi_external',
        'unit_kerja',
        'ruangan',
      ], fallback: '-'),
      priority: _readFirstString(json, const [
        'prioritas',
        'priority',
      ], fallback: 'Normal'),
      status: status,
      teknisiNames: _readTechnicianNames(
        json['teknisi'] ??
            json['teknisi_names'] ??
            json['teknisis'] ??
            json['assigned_technicians'] ??
            json['technicians'] ??
            json['petugas'],
      ),
      statusId: _readInt(json['status_id']),
      assignId: _readInt(
        json['assign_id'] ??
            json['active_assign_id'] ??
            json['assign_komplain_id'],
      ),
      isAssignmentComplete: isAssignmentComplete,
      reporterName: _readFirstString(json, const [
        'pic_internal',
        'pic_eksternal',
        'pic',
        'nama_pelapor',
        'pelapor',
      ]),
      createdAt: _readFirstString(json, const [
        'created_at',
        'tanggal_pengajuan',
        'tanggal',
      ]),
      startedAt: _readFirstString(json, const [
        'proses_at',
        'started_at',
        'mulai_at',
      ]),
      completedAt: _readFirstString(json, const ['selesai_at', 'completed_at']),
      completionNote: _readFirstString(json, const [
        'catatan_penyelesaian',
        'completion_note',
      ]),
      myRating: _readRating(json['my_rating']),
      isRatingEligible: _readBool(json['is_rating_eligible']),
    );
  }
}

class TechnicianQueue {
  const TechnicianQueue({
    required this.assigned,
    required this.available,
    required this.mine,
    required this.teamActive,
    required this.summary,
  });

  final List<TechnicianTicket> assigned;
  final List<TechnicianTicket> available;
  final List<TechnicianTicket> mine;
  final List<TechnicianTicket> teamActive;
  final Map<String, dynamic> summary;

  List<TechnicianTicket> get myTickets {
    final uniqueTickets = <String, TechnicianTicket>{};
    for (final ticket in [...assigned, ...mine, ...teamActive]) {
      uniqueTickets.putIfAbsent(ticket.ticketNo, () => ticket);
    }
    return uniqueTickets.values.toList();
  }
}

class TechnicianRepository {
  TechnicianRepository(this._api);

  final MobileApiClient _api;

  /// The server identifies the technician from the Bearer token and filters
  /// every queue group for that authenticated account.
  Future<TechnicianQueue> getQueue() async {
    final response = await _api.get('teknisi/antrean');
    final data = _readDataMap(response);
    final groupKeys = const ['assigned', 'available', 'mine', 'team_active'];
    if (!groupKeys.any(data.containsKey)) {
      throw const FormatException(
        'Respons antrean teknisi tidak berisi kelompok tiket.',
      );
    }

    return TechnicianQueue(
      assigned: _readTicketList(
        data['assigned'],
        fallbackStatus: 'Menunggu pengerjaan',
        statusOverride: 'Menunggu pengerjaan',
      ),
      available: _readTicketList(
        data['available'],
        fallbackStatus: 'Menunggu pengerjaan',
      ),
      mine: _readTicketList(data['mine'], fallbackStatus: 'Dalam pengerjaan'),
      teamActive: _readTicketList(
        data['team_active'],
        fallbackStatus: 'Dalam pengerjaan',
      ),
      summary: Map<String, dynamic>.from(data['summary'] as Map? ?? {}),
    );
  }

  Future<List<TechnicianTicket>> getHistory() async {
    final response = await _api.get('teknisi/riwayat');
    final payload = response['data'] ?? response;
    final records = _readRows(payload, const [
      'riwayat',
      'history',
      'tickets',
      'items',
      'data',
    ]);
    return _readTicketList(records, fallbackStatus: 'Selesai');
  }

  Future<List<Map<String, dynamic>>> getNotifications() async {
    final response = await _api.get('notifications');
    dynamic records = response['data'] ?? response;
    if (records is Map) {
      records = records['notifications'] ?? records['items'] ?? records['data'];
    }
    if (records is! List) {
      throw const FormatException(
        'Respons daftar notifikasi teknisi tidak valid.',
      );
    }
    return records.map((record) {
      if (record is! Map) {
        throw const FormatException('Format notifikasi tidak valid.');
      }
      return Map<String, dynamic>.from(record);
    }).toList();
  }

  Future<Map<String, dynamic>> claimKomplain(String ticketNo) async {
    final response = await _api.postJson(
      'komplain/${Uri.encodeComponent(ticketNo)}/klaim',
      const {},
    );
    return Map<String, dynamic>.from(response['data'] as Map? ?? response);
  }

  Future<Map<String, dynamic>> joinKomplain(String ticketNo) async {
    final response = await _api.postJson(
      'komplain/${Uri.encodeComponent(ticketNo)}/join',
      const {},
    );
    return Map<String, dynamic>.from(response['data'] as Map? ?? response);
  }

  Future<Map<String, dynamic>> resumeKomplain(
    String ticketNo, {
    String? catatan,
  }) async {
    final payload = <String, dynamic>{
      if (catatan != null && catatan.trim().isNotEmpty)
        'catatan': catatan.trim(),
    };
    final response = await _api.postJson(
      'komplain/${Uri.encodeComponent(ticketNo)}/lanjutkan',
      payload,
    );
    return Map<String, dynamic>.from(response['data'] as Map? ?? response);
  }

  Future<Map<String, dynamic>> startProcessKomplain(
    String ticketNo, {
    int? assignId,
    String? catatan,
  }) async {
    final payload = <String, dynamic>{};
    if (assignId != null) payload['assign_id'] = assignId;
    if (catatan != null && catatan.trim().isNotEmpty) {
      payload['catatan'] = catatan.trim();
    }
    final response = await _api.postJson(
      'komplain/${Uri.encodeComponent(ticketNo)}/mulai-proses',
      payload,
    );
    return Map<String, dynamic>.from(response['data'] as Map? ?? response);
  }

  Future<Map<String, dynamic>> cancelKomplain(
    String ticketNo, {
    required String alasan,
  }) async {
    final response = await _api.postJson(
      'komplain/${Uri.encodeComponent(ticketNo)}/batal',
      {'alasan': alasan.trim()},
    );
    return Map<String, dynamic>.from(response['data'] as Map? ?? response);
  }

  Future<Map<String, dynamic>> completeKomplain(
    String ticketNo, {
    required int assignId,
    String? catatan,
  }) async {
    final payload = <String, dynamic>{
      'assign_id': assignId,
      if (catatan != null && catatan.trim().isNotEmpty)
        'catatan': catatan.trim(),
    };
    final response = await _api.postJson(
      'admin/komplain/${Uri.encodeComponent(ticketNo)}/complete',
      payload,
    );
    return Map<String, dynamic>.from(response['data'] as Map? ?? response);
  }

  Future<Map<String, dynamic>> submitPendingNote(
    String ticketNo, {
    required String catatan,
  }) async {
    final response = await _api.postJson(
      'admin/komplain/${Uri.encodeComponent(ticketNo)}/pending-note',
      {'catatan': catatan.trim()},
    );
    return Map<String, dynamic>.from(response['data'] as Map? ?? response);
  }
}

Map<String, dynamic> _readDataMap(Map<String, dynamic> response) {
  final payload = response['data'] ?? response;
  if (payload is Map) return Map<String, dynamic>.from(payload);
  throw const FormatException('Format antrean teknisi tidak valid.');
}

List<TechnicianTicket> _readTicketList(
  dynamic raw, {
  required String fallbackStatus,
  String? statusOverride,
}) {
  if (raw == null) return const [];
  final records = _readRows(raw, const ['data', 'items', 'tickets']);
  return records.map((record) {
    if (record is! Map) {
      throw const FormatException('Format data tiket tidak valid.');
    }
    return TechnicianTicket.fromJson(
      Map<String, dynamic>.from(record),
      fallbackStatus: fallbackStatus,
      statusOverride: statusOverride,
    );
  }).toList();
}

List<dynamic> _readRows(dynamic payload, List<String> nestedKeys) {
  if (payload is List) return payload;
  if (payload is Map) {
    for (final key in nestedKeys) {
      final nested = payload[key];
      if (nested is List) return nested;
    }
  }
  throw const FormatException('Respons tidak berisi daftar tiket.');
}

String _readFirstString(
  Map<String, dynamic> json,
  List<String> keys, {
  String fallback = '',
}) {
  for (final key in keys) {
    final value = json[key];
    final candidate = value is Map
        ? value['name'] ?? value['nama'] ?? value['label']
        : value;
    final text = candidate?.toString().trim() ?? '';
    if (text.isNotEmpty && text != 'null') return text;
  }
  return fallback;
}

List<String> _readTechnicianNames(dynamic raw) {
  Iterable<dynamic> values;
  if (raw is List) {
    values = raw;
  } else if (raw is Map) {
    values = [raw];
  } else if (raw is String && raw.trim().isNotEmpty) {
    values = raw.split('•');
  } else {
    return const [];
  }

  return values
      .map((value) {
        if (value is Map) {
          return (value['name'] ?? value['nama'] ?? value['label'] ?? '')
              .toString()
              .trim();
        }
        return value.toString().trim();
      })
      .where((name) => name.isNotEmpty && name != '-')
      .toSet()
      .toList();
}

double? _readRating(dynamic value) {
  if (value is num) return value.toDouble();
  return value == null ? null : double.tryParse(value.toString());
}

int? _readInt(dynamic value) {
  if (value is num) return value.toInt();
  return value == null ? null : int.tryParse(value.toString());
}

bool? _readBool(dynamic value) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final normalized = value.trim().toLowerCase();
    if (normalized == 'true' || normalized == '1') return true;
    if (normalized == 'false' || normalized == '0') return false;
  }
  return null;
}

String _normalizeStatus(String rawStatus, String fallbackStatus) {
  final status = rawStatus.trim().toLowerCase();
  if (status.isEmpty || RegExp(r'^\d+$').hasMatch(status)) {
    return fallbackStatus;
  }
  if (status.startsWith('selesai') ||
      status == 'completed' ||
      status == 'complete' ||
      status == 'done' ||
      status == 'closed') {
    return 'Selesai';
  }
  if (status.contains('proses') ||
      status.contains('pengerjaan') ||
      status == 'process' ||
      status == 'in_progress' ||
      status == 'in progress') {
    return 'Dalam pengerjaan';
  }
  if (status == 'ditugaskan' ||
      status == 'assigned' ||
      status == 'pending' ||
      status == 'open') {
    return 'Menunggu pengerjaan';
  }
  return rawStatus;
}
