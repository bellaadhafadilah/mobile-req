import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:req_rsab/services/api_service.dart';

typedef _MockHandler = Future<ResponseBody> Function(RequestOptions options);

class _MockDioAdapter implements HttpClientAdapter {
  _MockDioAdapter(this._handler);

  final _MockHandler _handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => _handler(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Map<String, dynamic> body, int statusCode) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  group('Domain Repositories & MobileApiClient (Dio)', () {
    test('MyTicketsResult parses a unified list and own-ticket summary', () {
      final result = MyTicketsResult.fromResponse({
        'success': true,
        'data': {
          'tickets': [
            {
              'ticket_type': 'Komplain',
              'ticket_no': 'CMP-001',
              'kerusakan': 'Printer',
            },
            {
              'ticket_type': 'Permintaan',
              'ticket_no': 'REQ-001',
              'permintaan': 'Akses aplikasi',
            },
          ],
          'summary': {'needs_rating': 1, 'in_progress': 1},
        },
      });

      expect(result.tickets, hasLength(2));
      expect(result.tickets.first['ticket_no'], 'CMP-001');
      expect(result.tickets.last['ticket_type'], 'Permintaan');
      expect(result.summary['needs_rating'], 1);
      expect(result.summary['in_progress'], 1);
    });

    test('MyTicketsResult labels separately returned ticket collections', () {
      final result = MyTicketsResult.fromResponse({
        'success': true,
        'data': {
          'komplains': [
            {'ticket_no': 'CMP-001'},
          ],
          'permintaans': [
            {'ticket_no': 'REQ-001'},
          ],
          'needs_rating': 1,
          'in_progress': 0,
        },
      });

      expect(result.tickets, hasLength(2));
      expect(result.tickets.first['ticket_type'], 'Komplain');
      expect(result.tickets.last['ticket_type'], 'Permintaan');
      expect(result.summary['needs_rating'], 1);
      expect(result.summary['in_progress'], 0);
    });

    test('AuthRepository.login parses valid admin user payload', () async {
      final adapter = _MockDioAdapter((options) async {
        expect(options.uri.path, '/api/v1/login');
        expect(options.method, 'POST');
        return _jsonResponse({
          'success': true,
          'message': 'Login berhasil',
          'data': {
            'id': 1,
            'name': 'Test Teknisi',
            'username': 'test',
            'email': 'test852@gmail.com',
            'role_id': 2,
            'is_teknisi': 1,
            'is_admin': true,
          },
        }, 200);
      });

      final repo = AuthRepository(
        MobileApiClient(
          baseUrl: 'http://127.0.0.1:8000/api/v1',
          httpClientAdapter: adapter,
          enableDebugLogging: false,
        ),
      );
      final user = await repo.login(username: 'test', password: 'secret');
      expect(user.id, 1);
      expect(user.name, 'Test Teknisi');
      expect(user.isAdmin, isTrue);
      expect(user.isTeknisi, 1);
    });

    test(
      'AuthRepository loads and updates the authenticated profile',
      () async {
        final adapter = _MockDioAdapter((options) async {
          expect(options.uri.path, '/api/v1/profile');
          expect(options.headers['Authorization'], 'Bearer reporter-token');
          if (options.method == 'GET') {
            return _jsonResponse({
              'success': true,
              'data': {
                'user': {
                  'name': 'Pelapor Unit',
                  'username': 'unit.1',
                  'email': 'unit@example.com',
                  'profile': {
                    'jenis_pelapor': 'internal',
                    'unit_kerja': 'Instalasi IT',
                    'ruangan': 'Ruang 1',
                    'no_telepon': '08123456789',
                    'extension': '123',
                  },
                },
              },
            }, 200);
          }

          expect(options.method, 'PUT');
          expect(options.data, {
            'name': 'Nama Baru',
            'jenis_pelapor': 'Eksternal',
            'unit_kerja': 'Rawat Inap',
            'ruangan': 'Ruang 2',
            'no_telepon': '08987654321',
          });
          return _jsonResponse({
            'success': true,
            'message': 'Profil berhasil diperbarui',
          }, 200);
        });
        final repository = AuthRepository(
          MobileApiClient(
            baseUrl: 'http://127.0.0.1:8000/api/v1',
            httpClientAdapter: adapter,
            tokenProvider: () => 'reporter-token',
            enableDebugLogging: false,
          ),
        );

        final profile = await repository.getProfile();
        expect(profile.name, 'Pelapor Unit');
        expect(profile.username, 'unit.1');
        expect(profile.email, 'unit@example.com');
        expect(profile.jenisPelapor, 'internal');
        expect(profile.unitKerja, 'Instalasi IT');
        expect(profile.extension, '123');

        await repository.updateProfile(
          name: 'Nama Baru',
          jenisPelapor: 'external',
          unitKerja: 'Rawat Inap',
          ruangan: 'Ruang 2',
          noTelepon: '08987654321',
          extension: ' ',
        );
      },
    );

    test(
      'AuthRepository.register sends the public registration payload',
      () async {
        final adapter = _MockDioAdapter((options) async {
          expect(options.uri.path, '/api/v1/register');
          expect(options.method, 'POST');
          expect(options.data, {
            'name': 'Pelapor Unit',
            'username': 'pelapor.unit',
            'email': 'pelapor@example.com',
            'password': 'secret',
            'jenis_pelapor': 'internal',
            'unit_kerja': 'Instalasi IT',
            'ruangan': 'Ruang 1',
            'no_telepon': '08123456789',
          });
          return _jsonResponse({
            'success': true,
            'message': 'Pendaftaran berhasil',
          }, 201);
        });

        final repo = AuthRepository(
          MobileApiClient(
            baseUrl: 'http://127.0.0.1:8000/api/v1',
            httpClientAdapter: adapter,
            enableDebugLogging: false,
          ),
        );

        await repo.register(
          name: 'Pelapor Unit',
          username: 'pelapor.unit',
          email: 'pelapor@example.com',
          password: 'secret',
          jenisPelapor: 'internal',
          unitKerja: 'Instalasi IT',
          ruangan: 'Ruang 1',
          noTelepon: '08123456789',
          extension: ' ',
        );
      },
    );

    test('AuthRepository.login parses common is_admin flag formats', () async {
      for (final flag in <Object?>[1, '1', 'true']) {
        final adapter = _MockDioAdapter((_) async {
          return _jsonResponse({
            'success': true,
            'data': {'is_admin': flag},
          }, 200);
        });
        final repo = AuthRepository(
          MobileApiClient(
            baseUrl: 'http://127.0.0.1:8000/api/v1',
            httpClientAdapter: adapter,
            enableDebugLogging: false,
          ),
        );

        final user = await repo.login(username: 'admin', password: 'secret');
        expect(user.isAdmin, isTrue, reason: 'is_admin=$flag');
      }

      final adapter = _MockDioAdapter((_) async {
        return _jsonResponse({
          'success': true,
          'data': {'is_admin': '0'},
        }, 200);
      });
      final repo = AuthRepository(
        MobileApiClient(
          baseUrl: 'http://127.0.0.1:8000/api/v1',
          httpClientAdapter: adapter,
          enableDebugLogging: false,
        ),
      );
      final user = await repo.login(username: 'user', password: 'secret');
      expect(user.isAdmin, isFalse);
    });

    test(
      'AuthRepository.login throws ApiException(401) & triggers onUnauthorized',
      () async {
        var unauthorizedCalled = false;
        final adapter = _MockDioAdapter((_) async {
          return _jsonResponse({
            'success': false,
            'message': 'Username atau password salah.',
          }, 401);
        });

        final repo = AuthRepository(
          MobileApiClient(
            baseUrl: 'http://127.0.0.1:8000/api/v1',
            httpClientAdapter: adapter,
            onUnauthorized: () => unauthorizedCalled = true,
            enableDebugLogging: false,
          ),
        );

        await expectLater(
          () => repo.login(username: 'admin', password: 'wrong'),
          throwsA(
            isA<ApiException>()
                .having((e) => e.statusCode, 'statusCode', 401)
                .having((e) => e.message, 'message', contains('salah')),
          ),
        );
        expect(unauthorizedCalled, isTrue);
      },
    );

    test(
      'AdminRepository.getDashboardKomplain parses 6 stats & teknisi_performa',
      () async {
        final adapter = _MockDioAdapter((options) async {
          expect(options.uri.path, '/api/v1/admin/dashboard-komplain');
          expect(options.uri.queryParameters['bulan'], '2026-11');
          return _jsonResponse({
            'success': true,
            'message': 'Dashboard komplain admin retrieved',
            'data': {
              'bulan': '2026-11',
              'summary': {
                'dibuat': 2,
                'proses': 1,
                'pending': 1,
                'menunggu_ulasan': 3,
                'selesai': 5,
                'total': 12,
              },
              'teknisi_performa': [
                {'id': 1, 'name': 'Test Teknisi', 'total_komplain': 5},
              ],
              'teknisi_list': [
                {'id': 1, 'name': 'Test Teknisi', 'email': 'test852@gmail.com'},
              ],
              'statuses': [
                {'id': 1, 'name': 'Dibuat'},
              ],
            },
          }, 200);
        });

        final repo = AdminRepository(
          MobileApiClient(
            baseUrl: 'http://127.0.0.1:8000/api/v1',
            httpClientAdapter: adapter,
            enableDebugLogging: false,
          ),
        );
        final dash = await repo.getDashboardKomplain(bulan: '2026-11');
        expect(dash.dibuat, 2);
        expect(dash.menungguUlasan, 3);
        expect(dash.selesai, 5);
        expect(dash.total, 12);
        expect(dash.teknisiPerforma.length, 1);
        expect(dash.teknisiList.first['name'], 'Test Teknisi');
      },
    );

    test(
      'TechnicianRepository loads queue and history with Bearer auth',
      () async {
        final adapter = _MockDioAdapter((options) async {
          expect(options.method, 'GET');
          expect(options.uri.queryParameters, isEmpty);
          expect(options.headers['Authorization'], 'Bearer technician-token');

          if (options.uri.path == '/api/v1/teknisi/antrean') {
            return _jsonResponse({
              'success': true,
              'data': {
                'assigned': [
                  {
                    'ticket_no': 'IT-2026-0142',
                    'kerusakan': 'Printer ruang perawat tidak bisa mencetak',
                    'unit_kerja_internal': 'Rawat Inap Melati',
                    'prioritas': 'Tinggi',
                    'status': {'id': 3, 'name': 'Proses'},
                    'proses_at': null,
                    'teknisi': [
                      {'id': 7, 'name': 'Andi Pratama'},
                    ],
                  },
                ],
                'available': [
                  {'ticket_no': 'IT-2026-0148', 'kerusakan': 'Tugas terbuka'},
                ],
                'mine': [
                  {
                    'ticket_no': 'IT-2026-0153',
                    'kerusakan': 'Monitor ruang tindakan tidak menyala',
                    'unit_kerja_internal': 'Poliklinik Anak',
                    'pic_internal': 'Sari Wulandari',
                    'status': {'id': 4, 'name': 'Selesai'},
                    'status_id': 4,
                    'is_end': 0,
                    'proses_at': '2026-12-09 15:10:00',
                  },
                ],
                'team_active': [
                  {
                    'ticket_no': 'IT-2026-0153',
                    'kerusakan': 'Monitor ruang tindakan tidak menyala',
                    'status': {'id': 4, 'name': 'Selesai'},
                    'status_id': 4,
                    'is_end': 1,
                  },
                ],
                'summary': {'assigned': 1, 'available': 1, 'mine': 1},
              },
            }, 200);
          }

          expect(options.uri.path, '/api/v1/teknisi/riwayat');
          return _jsonResponse({
            'success': true,
            'data': [
              {
                'ticket_no': 'IT-2026-0137',
                'kerusakan': 'Komputer ruang administrasi lambat',
                'status': 'Selesai',
                'my_rating': 4,
                'is_rating_eligible': true,
                'pic_internal': 'Nadia Kusuma',
                'created_at': '2026-11-30 13:55:00',
                'is_end': 1,
                'selesai_at': '2026-11-30 15:30:00',
              },
            ],
          }, 200);
        });
        final repository = TechnicianRepository(
          MobileApiClient(
            baseUrl: 'http://127.0.0.1:8000/api/v1',
            httpClientAdapter: adapter,
            tokenProvider: () => 'technician-token',
            enableDebugLogging: false,
          ),
        );

        final queue = await repository.getQueue();
        final history = await repository.getHistory();

        expect(queue.myTickets, hasLength(2));
        expect(
          queue.myTickets.first.title,
          'Printer ruang perawat tidak bisa mencetak',
        );
        expect(queue.myTickets.first.status, 'Menunggu pengerjaan');
        expect(queue.myTickets.first.isHighPriority, isTrue);
        expect(queue.myTickets.first.teknisiNames, ['Andi Pratama']);
        expect(queue.myTickets[1].status, 'Dalam pengerjaan');
        expect(queue.myTickets[1].unit, 'Poliklinik Anak');
        expect(queue.myTickets[1].reporterName, 'Sari Wulandari');
        expect(queue.myTickets[1].startedAt, '2026-12-09 15:10:00');
        expect(queue.myTickets[1].status, 'Dalam pengerjaan');
        expect(queue.myTickets[1].isAssignmentComplete, isFalse);
        expect(queue.myTickets[1].isCompleted, isFalse);
        expect(history, hasLength(1));
        expect(history.single.isCompleted, isTrue);
        expect(history.single.isAssignmentComplete, isTrue);
        expect(history.single.myRating, 4);
        expect(history.single.isRatingEligible, isTrue);
        expect(history.single.reporterName, 'Nadia Kusuma');
        expect(history.single.createdAt, '2026-11-30 13:55:00');
      },
    );

    test('TechnicianRepository loads notification records', () async {
      final adapter = _MockDioAdapter((options) async {
        expect(options.method, 'GET');
        expect(options.uri.path, '/api/v1/notifications');
        expect(options.headers['Authorization'], 'Bearer technician-token');
        return _jsonResponse({
          'success': true,
          'data': {
            'notifications': [
              {
                'id': 'notification-1',
                'type': 'App\\Notifications\\TicketAssigned',
                'data': {
                  'title': 'Tugas baru ditugaskan',
                  'message': 'Tiket IT-2026-0148 telah ditugaskan.',
                  'ticket_no': 'IT-2026-0148',
                },
                'read_at': null,
                'created_at': '2026-12-10T09:30:00Z',
              },
            ],
          },
        }, 200);
      });
      final repository = TechnicianRepository(
        MobileApiClient(
          baseUrl: 'http://127.0.0.1:8000/api/v1',
          httpClientAdapter: adapter,
          tokenProvider: () => 'technician-token',
          enableDebugLogging: false,
        ),
      );

      final notifications = await repository.getNotifications();

      expect(notifications, hasLength(1));
      expect(notifications.single['id'], 'notification-1');
      expect(notifications.single['read_at'], isNull);
    });

    test(
      'TechnicianRepository completes only the selected assignment',
      () async {
        final adapter = _MockDioAdapter((options) async {
          expect(options.method, 'POST');
          expect(
            options.uri.path,
            '/api/v1/admin/komplain/IT-2026-0142/complete',
          );
          expect(options.headers['Authorization'], 'Bearer technician-token');
          expect(options.data, {
            'assign_id': 42,
            'catatan': 'Pekerjaan teknisi ini selesai.',
          });
          return _jsonResponse({
            'success': true,
            'data': {'assign_id': 42, 'is_end': 1},
          }, 200);
        });
        final repository = TechnicianRepository(
          MobileApiClient(
            baseUrl: 'http://127.0.0.1:8000/api/v1',
            httpClientAdapter: adapter,
            tokenProvider: () => 'technician-token',
            enableDebugLogging: false,
          ),
        );

        final result = await repository.completeKomplain(
          'IT-2026-0142',
          assignId: 42,
          catatan: 'Pekerjaan teknisi ini selesai.',
        );

        expect(result['assign_id'], 42);
        expect(result['is_end'], 1);
      },
    );

    test(
      'AdminMonitoringRepository loads Smart, Users, and Aplikasi endpoints',
      () async {
        final adapter = _MockDioAdapter((options) async {
          if (options.uri.path.endsWith('/monitoring-smart')) {
            return _jsonResponse({
              'success': true,
              'data': {
                'apps': {
                  'smartV1': {
                    'status_code': 200,
                    'is_ok': true,
                    'latency_ms': 120,
                  },
                },
                'database': {
                  'ok': true,
                  'active_total': 4,
                  'active_over_2min': 0,
                },
              },
            }, 200);
          }
          if (options.uri.path.endsWith('/users')) {
            return _jsonResponse({
              'success': true,
              'data': [
                {'id': 1, 'name': 'Test Teknisi', 'is_active': 1},
              ],
            }, 200);
          }
          return _jsonResponse({
            'success': true,
            'data': [
              {
                'id': 10,
                'nama_aplikasi': 'SIMRS SmartV1',
                'url': 'https://smart.rsabhk.co.id',
              },
            ],
          }, 200);
        });

        final repo = AdminMonitoringRepository(
          MobileApiClient(
            baseUrl: 'http://127.0.0.1:8000/api/v1',
            httpClientAdapter: adapter,
            enableDebugLogging: false,
          ),
        );

        final smart = await repo.getMonitoringSmart();
        expect((smart['database'] as Map)['active_total'], 4);

        final users = await repo.getUsers();
        expect(users.single['name'], 'Test Teknisi');

        final apps = await repo.getAplikasi();
        expect(apps.single['nama_aplikasi'], 'SIMRS SmartV1');
      },
    );

    test('MobileApiClient injects Bearer token & retries idempotent GET on connectionError', () async {
      var attempts = 0;
      final adapter = _MockDioAdapter((options) async {
        expect(options.headers['Authorization'], 'Bearer rsab-token-123');
        attempts++;
        if (attempts == 1) {
          throw DioException.connectionError(
            requestOptions: options,
            reason: 'Simulated Wi-Fi drop',
          );
        }
        return _jsonResponse({
          'success': true,
          'data': {'ok': true},
        }, 200);
      });

      final client = MobileApiClient(
        baseUrl: 'http://127.0.0.1:8000/api/v1',
        httpClientAdapter: adapter,
        tokenProvider: () => 'rsab-token-123',
        enableDebugLogging: false,
      );

      final res = await client.get('ping');
      expect(attempts, 2);
      expect((res['data'] as Map)['ok'], isTrue);
    });

    test('MobileApiClient never retries POST requests to prevent duplicate tickets', () async {
      var attempts = 0;
      final adapter = _MockDioAdapter((options) async {
        attempts++;
        throw DioException.connectionError(
          requestOptions: options,
          reason: 'Simulated Wi-Fi drop',
        );
      });

      final client = MobileApiClient(
        baseUrl: 'http://127.0.0.1:8000/api/v1',
        httpClientAdapter: adapter,
        enableDebugLogging: false,
      );

      await expectLater(
        () => client.postJson('komplain', {'kerusakan': 'Printer offline'}),
        throwsA(
          isA<ApiException>().having(
            (e) => e.isConnectionError,
            'isConnectionError',
            isTrue,
          ),
        ),
      );
      expect(attempts, 1);
    });
  });
}
