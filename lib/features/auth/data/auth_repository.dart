import '../../../core/network/api_client.dart';

class LoginUserResult {
  const LoginUserResult({
    required this.id,
    required this.name,
    required this.username,
    required this.email,
    required this.roleId,
    required this.isTeknisi,
    required this.isAdmin,
    this.token = '',
    this.expiresAt,
  });

  final int id;
  final String name;
  final String username;
  final String email;
  final int roleId;
  final int isTeknisi;
  final bool isAdmin;
  final String token;
  final DateTime? expiresAt;
}

class PelaporProfile {
  const PelaporProfile({
    required this.name,
    required this.username,
    required this.email,
    required this.jenisPelapor,
    required this.unitKerja,
    required this.ruangan,
    required this.noTelepon,
    required this.extension,
  });

  final String name;
  final String username;
  final String email;
  final String? jenisPelapor;
  final String unitKerja;
  final String ruangan;
  final String noTelepon;
  final String extension;

  factory PelaporProfile.fromResponse(Map<String, dynamic> response) {
    final rawData = response['data'];
    if (rawData is! Map) {
      throw const FormatException('Data profil tidak ditemukan pada respons.');
    }

    final data = Map<String, dynamic>.from(rawData);
    final values = <String, dynamic>{};
    final user = data['user'];
    if (user is Map) {
      final userMap = Map<String, dynamic>.from(user);
      final userProfile = userMap['profile'];
      if (userProfile is Map) {
        values.addAll(Map<String, dynamic>.from(userProfile));
      }
      values.addAll(userMap);
    }
    final profile = data['profile'];
    if (profile is Map) {
      values.addAll(Map<String, dynamic>.from(profile));
    }
    values.addAll(data);

    String read(List<String> keys) {
      for (final key in keys) {
        final value = values[key];
        if (value != null && value.toString().trim().isNotEmpty) {
          return value.toString().trim();
        }
      }
      return '';
    }

    final rawJenisPelapor = read(const ['jenis_pelapor']).toLowerCase();
    return PelaporProfile(
      name: read(const ['name', 'nama']),
      username: read(const ['username']),
      email: read(const ['email']),
      jenisPelapor: switch (rawJenisPelapor) {
        'internal' => 'internal',
        'external' || 'eksternal' => 'external',
        _ => null,
      },
      unitKerja: read(const ['unit_kerja']),
      ruangan: read(const ['ruangan']),
      noTelepon: read(const ['no_telepon', 'no_telpon']),
      extension: read(const ['extension']),
    );
  }
}

/// Nilai yang dikirim ke `PUT profile`.
///
/// Form menyimpan `internal` / `external`, tetapi validasi server
/// menolak huruf kecil (`The selected jenis pelapor is invalid`).
String _jenisPelaporForApi(String value) {
  return switch (value.trim().toLowerCase()) {
    'internal' => 'Internal',
    'external' || 'eksternal' => 'Eksternal',
    _ => value.trim(),
  };
}

class AuthRepository {
  AuthRepository(this._api);

  final MobileApiClient _api;

  Future<PelaporProfile> getProfile() async {
    final response = await _api.get('profile');
    return PelaporProfile.fromResponse(response);
  }

  Future<void> updateProfile({
    required String name,
    required String jenisPelapor,
    required String unitKerja,
    required String ruangan,
    required String noTelepon,
    String? extension,
  }) async {
    final payload = <String, dynamic>{
      'name': name,
      'jenis_pelapor': _jenisPelaporForApi(jenisPelapor),
      'unit_kerja': unitKerja,
      'ruangan': ruangan,
      'no_telepon': noTelepon,
      if (extension != null && extension.trim().isNotEmpty)
        'extension': extension.trim(),
    };
    await _api.putJson('profile', payload);
  }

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
  }) async {
    final payload = <String, dynamic>{
      'name': name,
      'username': username,
      'email': email,
      'password': password,
      'jenis_pelapor': jenisPelapor,
      'unit_kerja': unitKerja,
      'ruangan': ruangan,
      'no_telepon': noTelepon,
    };
    if (extension != null && extension.trim().isNotEmpty) {
      payload['extension'] = extension.trim();
    }

    await _api.postJson('register', payload);
  }

  Future<LoginUserResult> login({
    required String username,
    required String password,
  }) async {
    final res = await _api.postJson('login', {
      'username': username,
      'password': password,
    });
    final data = Map<String, dynamic>.from(res['data'] as Map? ?? {});
    final expiresRaw = data['expires_at']?.toString();
    return LoginUserResult(
      id: (data['id'] as num?)?.toInt() ?? 0,
      name: data['name']?.toString() ?? username,
      username: data['username']?.toString() ?? username,
      email: data['email']?.toString() ?? '',
      roleId: (data['role_id'] as num?)?.toInt() ?? 0,
      isTeknisi: (data['is_teknisi'] as num?)?.toInt() ?? 0,
      isAdmin: data['is_admin'] == true,
      token: data['token']?.toString() ?? '',
      expiresAt: expiresRaw != null ? DateTime.tryParse(expiresRaw) : null,
    );
  }

  Future<void> logout() async {
    try {
      await _api.postJson('logout', const {});
    } catch (_) {
      // Logout lokal tetap berjalan meskipun server sedang tidak terjangkau
    }
  }
}