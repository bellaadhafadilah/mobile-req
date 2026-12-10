import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/glass/liquid_glass_surface.dart';
import 'package:req_rsab/core/ui/tokens/liquid_glass_tokens.dart';
import 'package:req_rsab/features/technician/presentation/pages/technician_notifications_page.dart';
import 'package:req_rsab/features/technician/presentation/pages/technician_profile_page.dart';
import 'package:req_rsab/features/technician/presentation/pages/technician_qr_scanner_page.dart';
import 'package:req_rsab/features/technician/presentation/pages/technician_riwayat_page.dart';
import 'package:req_rsab/services/api_service.dart';

class TechnicianDashboardPage extends StatefulWidget {
  const TechnicianDashboardPage({
    super.key,
    required this.technicianName,
    this.technicianUsername = 'teknisi',
    this.queueLoader,
    this.historyLoader,
    this.notificationLoader,
    this.startWorkAction,
    this.completeWorkAction,
    this.ticketDetailLoader,
  });

  final String technicianName;
  final String technicianUsername;
  final Future<List<TechnicianTicket>> Function()? queueLoader;
  final Future<List<TechnicianTicket>> Function()? historyLoader;
  final Future<List<TechnicianNotification>> Function()? notificationLoader;
  final Future<void> Function(TechnicianTicket ticket)? startWorkAction;
  final Future<void> Function(TechnicianTicket ticket, String note)?
  completeWorkAction;
  final Future<Map<String, dynamic>> Function(String ticketNo)?
  ticketDetailLoader;

  @override
  State<TechnicianDashboardPage> createState() =>
      _TechnicianDashboardPageState();
}

class _TechnicianDashboardPageState extends State<TechnicianDashboardPage> {
  final Map<String, _SavedScanNote> _scanNotes = {};
  Uint8List? _technicianProfilePhoto;
  int _selectedTabIndex = 0;
  String _selectedStatusFilter = 'Semua';
  String _selectedHistoryDateFilter = 'Semua';
  DateTimeRange? _customHistoryDateRange;

  List<TechnicianTicket> _tickets = const [];
  List<TechnicianTicket> _historyTickets = const [];
  bool _isLoadingTickets = true;
  bool _isLoadingHistory = true;
  String? _ticketsError;
  String? _historyError;
  List<TechnicianNotification> _notifications = const [];
  String? _notificationsError;
  late Future<void> _notificationsFuture;

  @override
  void initState() {
    super.initState();
    _loadTickets();
    _notificationsFuture = _loadNotifications();
  }

  Future<void> _loadTickets() async {
    await Future.wait([_loadQueue(), _loadHistory()]);
  }

  Future<void> _loadQueue() async {
    setState(() {
      _isLoadingTickets = true;
      _ticketsError = null;
    });
    try {
      final tickets = widget.queueLoader != null
          ? await widget.queueLoader!.call()
          : (await ApiService.instance.getTechnicianQueue()).myTickets;
      if (!mounted) return;
      setState(() {
        _tickets = tickets;
        _isLoadingTickets = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _ticketsError = e.message;
        _isLoadingTickets = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _ticketsError = 'Gagal memuat tiket. Silakan coba lagi.';
        _isLoadingTickets = false;
      });
    }
  }

  Future<void> _loadHistory() async {
    setState(() {
      _isLoadingHistory = true;
      _historyError = null;
    });
    try {
      final tickets = widget.historyLoader != null
          ? await widget.historyLoader!.call()
          : await ApiService.instance.getTechnicianHistory();
      if (!mounted) return;
      setState(() {
        _historyTickets = tickets;
        _isLoadingHistory = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _historyError = e.message;
        _isLoadingHistory = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _historyError = 'Gagal memuat riwayat. Silakan coba lagi.';
        _isLoadingHistory = false;
      });
    }
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _notificationsError = null;
    });
    try {
      final notifications = widget.notificationLoader != null
          ? await widget.notificationLoader!.call()
          : (await ApiService.instance.getTechnicianNotifications())
                .map(TechnicianNotification.fromJson)
                .toList();
      if (!mounted) return;
      setState(() => _notifications = notifications);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _notificationsError = e.message);
    } on FormatException catch (e) {
      if (!mounted) return;
      setState(() => _notificationsError = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(
        () =>
            _notificationsError = 'Gagal memuat notifikasi. Silakan coba lagi.',
      );
    }
  }

  Future<void> _confirmStartWork(TechnicianTicket ticket) async {
    if (ticket.status != 'Menunggu pengerjaan') return;

    final confirmed = await showGlassDialog<bool>(
      context: context,
      icon: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: _kemenkesGreen.withValues(alpha: 0.12),
          shape: BoxShape.circle,
          border: Border.all(color: _kemenkesGreen.withValues(alpha: 0.24)),
        ),
        child: const Icon(
          Icons.play_arrow_rounded,
          color: _kemenkesGreen,
          size: 28,
        ),
      ),
      title: const Text('Mulai mengerjakan?'),
      content: Text(
        'Kamu akan mulai menangani tiket #${ticket.ticketNo}. '
        'Status tiket akan diperbarui di server.',
        textAlign: TextAlign.center,
      ),
      actions: [
        Expanded(
          child: GlassButton(
            variant: GlassButtonVariant.secondary,
            onPressed: () => Navigator.of(context).pop(false),
            label: 'Batal',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: GlassButton(
            icon: Icons.play_arrow_rounded,
            onPressed: () => Navigator.of(context).pop(true),
            label: 'Mulai kerja',
          ),
        ),
      ],
    );
    if (confirmed != true || !mounted) return;
    try {
      if (widget.startWorkAction != null) {
        await widget.startWorkAction!.call(ticket);
      } else if (widget.queueLoader != null) {
        setState(() {
          _tickets = _tickets
              .map(
                (current) => current.ticketNo == ticket.ticketNo
                    ? current.copyWith(status: 'Dalam pengerjaan')
                    : current,
              )
              .toList();
          _selectedStatusFilter = 'Dalam pengerjaan';
        });
      } else if (ticket.statusId == 1) {
        await ApiService.instance.claimTechnicianKomplain(ticket.ticketNo);
      } else {
        await ApiService.instance.startTechnicianKomplain(
          ticket.ticketNo,
          assignId: ticket.assignId,
        );
      }
      if (!mounted) return;
      if (widget.queueLoader == null) await _loadQueue();
      if (!mounted) return;
      if (widget.queueLoader == null) {
        setState(() => _selectedStatusFilter = 'Dalam pengerjaan');
      }
      LiquidHaptics.confirm();
      showGlassSnackBar(
        context,
        message: widget.queueLoader != null
            ? 'Tiket dipindahkan ke Dalam pengerjaan.'
            : 'Tiket #${ticket.ticketNo} berhasil dipindahkan ke Dalam pengerjaan.',
        icon: Icons.check_circle_outline_rounded,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      showGlassSnackBar(
        context,
        message: e.message,
        icon: Icons.error_outline_rounded,
      );
    } catch (_) {
      if (!mounted) return;
      showGlassSnackBar(
        context,
        message: 'Gagal memulai pengerjaan tiket.',
        icon: Icons.error_outline_rounded,
      );
    }
  }

  Future<void> _confirmCompleteWork(TechnicianTicket ticket) async {
    if (ticket.status != 'Dalam pengerjaan') return;

    var note = '';
    final confirmed = await showGlassDialog<bool>(
      context: context,
      icon: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: _kemenkesGreen.withValues(alpha: 0.12),
          shape: BoxShape.circle,
          border: Border.all(color: _kemenkesGreen.withValues(alpha: 0.24)),
        ),
        child: const Icon(
          Icons.check_circle_outline_rounded,
          color: _kemenkesGreen,
          size: 27,
        ),
      ),
      title: const Text('Selesaikan tiket?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Tiket #${ticket.ticketNo} akan ditandai selesai di server.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 128,
            child: TextField(
              key: const ValueKey('technician-completion-note'),
              expands: true,
              minLines: null,
              maxLines: null,
              maxLength: 300,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (value) => note = value,
              decoration: InputDecoration(
                labelText: 'Catatan penyelesaian (opsional)',
                hintText: 'Contoh: kendala atau tindak lanjut',
                alignLabelWithHint: true,
                filled: true,
                fillColor: Theme.of(context).colorScheme.surface
                    .withValues(alpha: 0.55),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
        ],
      ),
      actions: [
        Expanded(
          child: GlassButton(
            variant: GlassButtonVariant.secondary,
            onPressed: () => Navigator.of(context).pop(false),
            label: 'Batal',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: GlassButton(
            icon: Icons.check_rounded,
            onPressed: () => Navigator.of(context).pop(true),
            label: 'Selesaikan',
          ),
        ),
      ],
    );
    note = note.trim();
    if (confirmed != true || !mounted) return;
    try {
      if (widget.completeWorkAction != null) {
        await widget.completeWorkAction!.call(ticket, note);
      } else if (widget.queueLoader != null) {
        final completedTicket = ticket.copyWith(
          status: 'Selesai',
          isAssignmentComplete: true,
          completedAt: _formatCompletionTime(DateTime.now()),
          completionNote: note.isEmpty ? null : note,
          clearCompletionNote: note.isEmpty,
        );
        setState(() {
          _tickets = _tickets
              .where((current) => current.ticketNo != ticket.ticketNo)
              .toList();
          _historyTickets = [
            completedTicket,
            ..._historyTickets.where(
              (current) => current.ticketNo != ticket.ticketNo,
            ),
          ];
          _selectedTabIndex = 1;
        });
      } else {
        final assignId = ticket.assignId;
        if (assignId == null) {
          showGlassSnackBar(
            context,
            message: 'ID penugasan teknisi tidak tersedia. Muat ulang tiket sebelum menyelesaikannya.',
            icon: Icons.error_outline_rounded,
          );
          return;
        }
        await ApiService.instance.completeTechnicianKomplain(
          ticket.ticketNo,
          assignId: assignId,
          catatan: note,
        );
      }
      if (!mounted) return;
      if (widget.queueLoader == null) {
        await Future.wait([_loadQueue(), _loadHistory()]);
      }
      if (!mounted) return;
      if (widget.queueLoader == null) {
        setState(() => _selectedTabIndex = 1);
      }
      LiquidHaptics.confirm();
      showGlassSnackBar(
        context,
        message: 'Tiket #${ticket.ticketNo} berhasil diselesaikan.',
        icon: Icons.check_circle_outline_rounded,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      showGlassSnackBar(
        context,
        message: e.message,
        icon: Icons.error_outline_rounded,
      );
    } catch (_) {
      if (!mounted) return;
      showGlassSnackBar(
        context,
        message: 'Gagal menyelesaikan tiket.',
        icon: Icons.error_outline_rounded,
      );
    }
  }

  String _formatCompletionTime(DateTime dateTime) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final localTime = dateTime.toLocal();
    final hour = localTime.hour.toString().padLeft(2, '0');
    final minute = localTime.minute.toString().padLeft(2, '0');
    return '${localTime.day} ${months[localTime.month - 1]} ${localTime.year} • $hour.$minute WIB';
  }

  // Palet Standar Kemenkes RI (Hijau Kemenkes, Tosca/Turquoise, Lime)
  static const Color _kemenkesGreen = Color(0xFF007A38);
  static const Color _kemenkesGreenDeep = Color(0xFF005C2B);
  static const Color _kemenkesTosca = Color(0xFF009B8D);
  static const Color _kemenkesToscaDark = Color(0xFF2DD4BF);
  static const Color _kemenkesLime = Color(0xFFA8CF38);
  static const Color _amberAccent = Color(0xFFD97706);
  static const Color _amberAccentDark = Color(0xFFFBBF24);

  static const List<String> _statusFilterOptions = [
    'Semua',
    'Dalam pengerjaan',
    'Menunggu pengerjaan',
  ];

  List<TechnicianTicket> get _activeTickets =>
      _tickets.where((t) => !t.isCompleted).toList();

  List<TechnicianTicket> get _filteredActiveTickets {
    if (_selectedStatusFilter == 'Semua') return _activeTickets;
    return _activeTickets
        .where((t) => t.status == _selectedStatusFilter)
        .toList();
  }

  void _setHistoryDateFilter(String filter) {
    setState(() => _selectedHistoryDateFilter = filter);
  }

  void _setCustomHistoryDateRange(DateTimeRange range) {
    setState(() {
      _customHistoryDateRange = range;
      _selectedHistoryDateFilter = 'Pilih tanggal';
    });
  }

  IconData _ticketIcon(TechnicianTicket ticket) {
    final title = ticket.title.toLowerCase();
    if (title.contains('printer') || title.contains('cetak')) {
      return Icons.print_rounded;
    }
    if (title.contains('monitor') || title.contains('layar')) {
      return Icons.monitor_rounded;
    }
    if (title.contains('jaringan') || title.contains('network')) {
      return Icons.lan_rounded;
    }
    if (title.contains('komputer') || title.contains('pc')) {
      return Icons.computer_rounded;
    }
    return Icons.assignment_rounded;
  }

  String _teamLabel(TechnicianTicket ticket) {
    final names = ticket.teknisiNames;
    if (names.length <= 1) return 'Kamu ditugaskan';

    final currentName = widget.technicianName
        .split('(')
        .first
        .trim()
        .toLowerCase();
    final includesCurrentTechnician = names.any(
      (name) => name.split('(').first.trim().toLowerCase() == currentName,
    );
    return includesCurrentTechnician
        ? 'Kamu dan ${names.length - 1} teknisi'
        : '${names.length} teknisi ditugaskan';
  }

  Future<void> _openQrScanner() async {
    final result = await Navigator.of(context).push<TechnicianQrScanResult>(
      MaterialPageRoute<TechnicianQrScanResult>(
        builder: (_) =>
            TechnicianQrScannerPage(technicianName: widget.technicianName),
      ),
    );
    if (result == null || !mounted) return;

    setState(() {
      _scanNotes[result.ticketCode] = _SavedScanNote(
        technicianName: result.technicianName,
        note: result.note,
      );
    });
    showGlassSnackBar(
      context,
      message:
          'Hasil scan tiket ${result.ticketCode} disimpan di demo ini saja.',
      icon: Icons.check_circle_outline_rounded,
    );
  }

  Future<void> _openTicket(TechnicianTicket ticket) async {
    final Future<Map<String, dynamic>>? detailFuture;
    if (widget.ticketDetailLoader != null) {
      detailFuture = widget.ticketDetailLoader!.call(ticket.ticketNo);
    } else if (widget.queueLoader == null) {
      detailFuture = ApiService.instance
          .getKomplainStatus(ticket.ticketNo)
          .then((detail) => detail.detail);
    } else {
      detailFuture = null;
    }
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (context) {
        final mediaQuery = MediaQuery.of(context);
        final maxHeight =
            mediaQuery.size.height - mediaQuery.viewInsets.bottom - 48;
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 24,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 520,
                maxHeight: maxHeight > 0
                    ? maxHeight
                    : mediaQuery.size.height * 0.8,
              ),
              child: FutureBuilder<Map<String, dynamic>>(
                future: detailFuture,
                builder: (context, snapshot) {
                  final resolvedTicket = snapshot.data == null
                      ? ticket
                      : ticket.withDetails(snapshot.data!);
                  final detailError = snapshot.error;
                  return _TechnicianTicketSheet(
                    ticket: resolvedTicket,
                    icon: _ticketIcon(ticket),
                    teamLabel: ticket.teknisiNames.isEmpty
                        ? 'Kamu ditugaskan'
                        : ticket.teknisiNames.join(' • '),
                    scanNote: _scanNotes[ticket.ticketNo],
                    isLoadingDetails:
                        detailFuture != null &&
                        snapshot.connectionState == ConnectionState.waiting,
                    detailError: detailError == null
                        ? null
                        : detailError is ApiException
                        ? detailError.message
                        : 'Gagal memuat detail pelapor dan tanggal pengajuan.',
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _openNotifications() async {
    LiquidHaptics.selection();
    await _notificationsFuture;
    if (!mounted) return;

    if (_notificationsError != null) {
      _notificationsFuture = _loadNotifications();
      await _notificationsFuture;
      if (!mounted) return;
    }
    if (_notificationsError != null) {
      showGlassSnackBar(
        context,
        message: 'Gagal memuat notifikasi: $_notificationsError',
        icon: Icons.error_outline_rounded,
      );
      return;
    }

    final selectedNotification = await Navigator.of(context)
        .push<TechnicianNotification>(
          MaterialPageRoute<TechnicianNotification>(
            builder: (_) => TechnicianNotificationsPage(
              notifications: _notifications,
              onNotificationsChanged: (updated) {
                if (!mounted) return;
                setState(() => _notifications = updated);
              },
            ),
          ),
        );
    if (!mounted || selectedNotification == null) return;

    for (final ticket in _tickets) {
      if (ticket.ticketNo == selectedNotification.ticketNumber) {
        await _openTicket(ticket);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bool highContrast =
        MediaQuery.maybeOf(context)?.highContrast ?? false;

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBody: true,
      bottomNavigationBar: _buildBottomNavigationBar(context),
      body: Stack(
        fit: StackFit.expand,
        children: [
          _buildKemenkesBackground(isDark: isDark, highContrast: highContrast),
          SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final bool isCompact = constraints.maxWidth < 380;
                    final double hPad = isCompact ? 14.0 : 20.0;
                    return CustomScrollView(
                      key: PageStorageKey<int>(_selectedTabIndex),
                      slivers: [
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(0, 10, 0, 0),
                          sliver: SliverToBoxAdapter(
                            child: _buildHeader(context, isCompact: isCompact),
                          ),
                        ),
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 130),
                          sliver: SliverList(
                            delegate: SliverChildListDelegate([
                              if (_selectedTabIndex == 0)
                                ..._buildTasksTab(context, isCompact: isCompact)
                              else
                                TechnicianRiwayatPage(
                                  tickets: _historyTickets,
                                  isLoading: _isLoadingHistory,
                                  error: _historyError,
                                  selectedDateFilter:
                                      _selectedHistoryDateFilter,
                                  customDateRange: _customHistoryDateRange,
                                  onRetry: _loadHistory,
                                  onTicketTap: _openTicket,
                                  onDateFilterChanged: _setHistoryDateFilter,
                                  onCustomDateRangeChanged:
                                      _setCustomHistoryDateRange,
                                ),
                            ]),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKemenkesBackground({
    required bool isDark,
    required bool highContrast,
  }) {
    if (highContrast) {
      return ColoredBox(
        color: isDark
            ? DashboardV2Tokens.backgroundDark
            : DashboardV2Tokens.backgroundLight,
      );
    }

    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? const [
                        Color(0xFF071B1E),
                        Color(0xFF0B1725),
                        Color(0xFF0C231D),
                      ]
                    : const [
                        Color(0xFFE9F8F6),
                        Color(0xFFF6FBF8),
                        Color(0xFFF1F8E9),
                      ],
                stops: const [0, 0.52, 1],
              ),
            ),
          ),
          Positioned(
            top: -120,
            right: -90,
            child: _AmbientOrb(
              size: 300,
              color: _kemenkesTosca,
              opacity: isDark ? 0.20 : 0.14,
            ),
          ),
          Positioned(
            top: 160,
            left: -130,
            child: _AmbientOrb(
              size: 280,
              color: _kemenkesLime,
              opacity: isDark ? 0.10 : 0.15,
            ),
          ),
          Positioned(
            bottom: -90,
            right: -80,
            child: _AmbientOrb(
              size: 280,
              color: _kemenkesGreen,
              opacity: isDark ? 0.16 : 0.11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, {required bool isCompact}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tosca = isDark ? _kemenkesToscaDark : _kemenkesTosca;
    final double hPad = isCompact ? 14.0 : 20.0;

    return Container(
      key: const ValueKey('technician-header'),
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 10),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: 'Buka profil teknisi',
            child: LiquidTapScale(
              child: Tooltip(
                message: 'Buka profil teknisi',
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: const ValueKey('technician-profile-button'),
                    borderRadius: BorderRadius.circular(18),
                    onTap: () {
                      LiquidHaptics.selection();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => TechnicianProfilePage(
                            technicianName: widget.technicianName,
                            username: widget.technicianUsername,
                            profilePhotoBytes: _technicianProfilePhoto,
                            onProfilePhotoChanged: (photoBytes) {
                              if (!mounted) return;
                              setState(
                                () => _technicianProfilePhoto = photoBytes,
                              );
                            },
                          ),
                        ),
                      );
                    },
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 50,
                          height: 50,
                          padding: const EdgeInsets.all(2.5),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(17),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                _kemenkesTosca.withValues(alpha: 0.35),
                                _kemenkesLime.withValues(alpha: 0.45),
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: _kemenkesTosca.withValues(alpha: 0.18),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(15),
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  _kemenkesTosca,
                                  _kemenkesGreen,
                                  _kemenkesGreenDeep,
                                ],
                              ),
                            ),
                            child: const Icon(
                              Icons.engineering_rounded,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                        ),
                        Positioned(
                          right: -2,
                          bottom: -2,
                          child: Container(
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                              color: _kemenkesLime,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isDark
                                    ? const Color(0xFF0B1725)
                                    : Colors.white,
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 14,
                      height: 3.5,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: const LinearGradient(
                          colors: [_kemenkesTosca, _kemenkesLime],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Dashboard Teknisi',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: tosca,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  widget.technicianName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: isCompact ? 17 : 19,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    color: DashboardV2Tokens.primaryText(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          LiquidTapScale(
            child: Material(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.white.withValues(alpha: 0.85),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: tosca.withValues(alpha: isDark ? 0.28 : 0.22),
                ),
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  IconButton(
                    key: const ValueKey('technician-notification-button'),
                    tooltip: 'Notifikasi',
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    onPressed: _openNotifications,
                    icon: Icon(
                      Icons.notifications_none_rounded,
                      size: 20,
                      color: isDark ? _kemenkesToscaDark : _kemenkesGreen,
                    ),
                  ),
                  if (_notifications.any(
                    (notification) => !notification.isRead,
                  ))
                    Positioned(
                      right: 3,
                      top: 3,
                      child: Container(
                        key: const ValueKey(
                          'technician-unread-notification-count',
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 16,
                          minHeight: 16,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: LiquidGlassTokens.accentRed,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: isDark
                                ? const Color(0xFF0B1725)
                                : Colors.white,
                            width: 1.5,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '${_notifications.where((n) => !n.isRead).length}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          LiquidTapScale(
            child: Material(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.white.withValues(alpha: 0.85),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: tosca.withValues(alpha: isDark ? 0.28 : 0.22),
                ),
              ),
              child: IconButton(
                tooltip: 'Keluar dari akun teknisi',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: () async {
                  LiquidHaptics.tap();
                  final navigator = Navigator.of(context);
                  final confirmed = await showLogoutConfirmDialog(context);
                  if (!confirmed) return;
                  if (!mounted) return;
                  await ApiService.instance.logout();
                  navigator.pop();
                },
                icon: Icon(
                  Icons.logout_rounded,
                  size: 20,
                  color: isDark ? _kemenkesToscaDark : _kemenkesGreen,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildTasksTab(BuildContext context, {required bool isCompact}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tosca = isDark ? _kemenkesToscaDark : _kemenkesTosca;
    final amber = isDark ? _amberAccentDark : _amberAccent;
    final limeGreen = isDark ? _kemenkesLime : _kemenkesGreen;
    final filteredTickets = _filteredActiveTickets;
    final int notesCount = _scanNotes.values
        .where((entry) => entry.note.isNotEmpty)
        .length;
    final int pendingNoteCount = (1 - notesCount).clamp(0, 1);

    return [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Ringkasan tugas',
            style: TextStyle(
              fontSize: 17.5,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
              color: DashboardV2Tokens.primaryText(context),
            ),
          ),
          _buildTriColorDots(),
        ],
      ),
      const SizedBox(height: 10),
      LayoutBuilder(
        builder: (context, constraints) {
          final bool stackCards = constraints.maxWidth < 290;
          final cards = [
            _buildSummaryCard(
              context,
              label: 'Tugas aktif',
              value: '${_activeTickets.length}',
              icon: Icons.assignment_rounded,
              color: tosca,
              tintColor: _kemenkesTosca,
              onTap: () {
                LiquidHaptics.selection();
                setState(() => _selectedStatusFilter = 'Semua');
              },
            ),
            _buildSummaryCard(
              context,
              label: 'Perlu catatan',
              value: '$pendingNoteCount',
              icon: Icons.edit_note_rounded,
              color: amber,
              tintColor: _amberAccent,
              onTap: () {
                LiquidHaptics.selection();
                if (_activeTickets.isNotEmpty) {
                  _openTicket(_activeTickets.first);
                }
              },
            ),
            _buildSummaryCard(
              context,
              label: 'Selesai',
              value: '${_historyTickets.length}',
              icon: Icons.check_circle_rounded,
              color: limeGreen,
              tintColor: _kemenkesLime,
              onTap: () {
                LiquidHaptics.selection();
                setState(() => _selectedTabIndex = 1);
              },
            ),
          ];

          if (stackCards) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                cards[0],
                const SizedBox(height: 10),
                cards[1],
                const SizedBox(height: 10),
                cards[2],
              ],
            );
          }

          return Row(
            children: [
              Expanded(child: cards[0]),
              SizedBox(width: isCompact ? 8 : 10),
              Expanded(child: cards[1]),
              SizedBox(width: isCompact ? 8 : 10),
              Expanded(child: cards[2]),
            ],
          );
        },
      ),
      const SizedBox(height: 22),
      Row(
        children: [
          Expanded(
            child: Text(
              'Tugas saya',
              style: TextStyle(
                fontSize: 17.5,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
                color: DashboardV2Tokens.primaryText(context),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: tosca.withValues(alpha: isDark ? 0.16 : 0.10),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: tosca.withValues(alpha: isDark ? 0.30 : 0.20),
              ),
            ),
            child: Text(
              '${filteredTickets.length} tiket',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isDark ? _kemenkesToscaDark : const Color(0xFF006D62),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: _statusFilterOptions.map((status) {
            final selected = _selectedStatusFilter == status;
            final Color chipAccent = switch (status) {
              'Dalam pengerjaan' => tosca,
              'Menunggu pengerjaan' => amber,
              _ => isDark ? _kemenkesLime : _kemenkesGreen,
            };
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: LiquidTapScale(
                child: Material(
                  color: selected
                      ? chipAccent.withValues(alpha: isDark ? 0.24 : 0.14)
                      : (isDark
                            ? Colors.white.withValues(alpha: 0.06)
                            : Colors.white.withValues(alpha: 0.72)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                    side: BorderSide(
                      color: selected
                          ? chipAccent.withValues(alpha: 0.55)
                          : (isDark
                                ? Colors.white.withValues(alpha: 0.14)
                                : Colors.black.withValues(alpha: 0.08)),
                    ),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () {
                      LiquidHaptics.selection();
                      setState(() => _selectedStatusFilter = status);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 7,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: chipAccent,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            status,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: selected
                                  ? (isDark
                                        ? Colors.white
                                        : DashboardV2Tokens.primaryText(
                                            context,
                                          ))
                                  : DashboardV2Tokens.subtitleText(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
      const SizedBox(height: 12),
      if (_isLoadingTickets)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 28),
          child: Center(child: CircularProgressIndicator()),
        )
      else if (_ticketsError != null)
        _buildStatusMessage(
          context,
          icon: Icons.cloud_off_rounded,
          message: _ticketsError!,
          actionLabel: 'Coba lagi',
          onAction: _loadQueue,
        )
      else if (filteredTickets.isEmpty)
        _buildStatusMessage(
          context,
          icon: Icons.assignment_turned_in_rounded,
          message: _selectedStatusFilter == 'Semua'
              ? 'Belum ada tiket yang ditugaskan ke kamu.'
              : 'Tidak ada tiket dengan status "$_selectedStatusFilter".',
        )
      else
        for (var i = 0; i < filteredTickets.length; i++) ...[
          LiquidStaggeredEntrance(
            index: i.clamp(0, 4),
            child: _buildTicketCard(context, filteredTickets[i]),
          ),
          const SizedBox(height: 10),
        ],
    ];
  }

  Widget _buildStatusMessage(
    BuildContext context, {
    required IconData icon,
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tosca = isDark ? _kemenkesToscaDark : _kemenkesTosca;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
      child: Column(
        children: [
          Icon(icon, size: 38, color: tosca.withValues(alpha: 0.7)),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: DashboardV2Tokens.subtitleText(context),
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(actionLabel),
              style: TextButton.styleFrom(foregroundColor: tosca),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSummaryCard(
    BuildContext context, {
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    required Color tintColor,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return LiquidTapScale(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [
                    tintColor.withValues(alpha: 0.18),
                    LiquidGlassTokens.surfaceSolidDark.withValues(alpha: 0.90),
                  ]
                : [
                    Colors.white.withValues(alpha: 0.95),
                    tintColor.withValues(alpha: 0.08),
                  ],
          ),
          border: Border.all(
            color: tintColor.withValues(alpha: isDark ? 0.30 : 0.20),
          ),
          boxShadow: [
            BoxShadow(
              color: tintColor.withValues(alpha: isDark ? 0.12 : 0.08),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: isDark ? 0.22 : 0.13),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Icon(icon, size: 17, color: color),
                      ),
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      height: 1.05,
                      color: DashboardV2Tokens.primaryText(context),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: DashboardV2Tokens.subtitleText(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavigationBar(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tosca = isDark ? _kemenkesToscaDark : _kemenkesTosca;
    return SafeArea(
      top: false,
      child: SizedBox(
        height: 92,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: SizedBox(
              width: double.infinity,
              height: 92,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 4,
                    height: 64,
                    child: GlassCard(
                      quality: GlassQuality.standard,
                      borderColor: isDark
                          ? Colors.white.withValues(alpha: 0.18)
                          : Colors.white.withValues(alpha: 0.92),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      borderRadius: BorderRadius.circular(26),
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildNavigationItem(
                              context,
                              index: 0,
                              label: 'Tugas Saya',
                              icon: Icons.assignment_outlined,
                              selectedIcon: Icons.assignment_rounded,
                            ),
                          ),
                          const SizedBox(width: 82),
                          Expanded(
                            child: _buildNavigationItem(
                              context,
                              index: 1,
                              label: 'Riwayat',
                              icon: Icons.history_rounded,
                              selectedIcon: Icons.history_rounded,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          LiquidTapScale(
                            child: Tooltip(
                              message: 'Scan QR',
                              child: Container(
                                width: 60,
                                height: 60,
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [_kemenkesLime, _kemenkesTosca],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: _kemenkesTosca.withValues(
                                        alpha: 0.35,
                                      ),
                                      blurRadius: 16,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: Material(
                                  color: Colors.transparent,
                                  shape: const CircleBorder(),
                                  clipBehavior: Clip.antiAlias,
                                  child: Ink(
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          _kemenkesTosca,
                                          _kemenkesGreen,
                                          _kemenkesGreenDeep,
                                        ],
                                      ),
                                    ),
                                    child: InkWell(
                                      customBorder: const CircleBorder(),
                                      splashColor: Colors.white.withValues(
                                        alpha: 0.22,
                                      ),
                                      onTap: () {
                                        LiquidHaptics.tap();
                                        _openQrScanner();
                                      },
                                      child: const SizedBox(
                                        width: 56,
                                        height: 56,
                                        child: Icon(
                                          Icons.qr_code_scanner_rounded,
                                          color: Colors.white,
                                          size: 26,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Scan QR',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: tosca,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavigationItem(
    BuildContext context, {
    required int index,
    required String label,
    required IconData icon,
    required IconData selectedIcon,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selected = _selectedTabIndex == index;
    final activeColor = isDark ? _kemenkesToscaDark : _kemenkesTosca;
    final foreground = selected
        ? activeColor
        : DashboardV2Tokens.subtitleText(context);

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            if (_selectedTabIndex == index) return;
            LiquidHaptics.selection();
            setState(() => _selectedTabIndex = index);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minHeight: 52),
            decoration: BoxDecoration(
              gradient: selected
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        _kemenkesTosca.withValues(alpha: isDark ? 0.22 : 0.12),
                        _kemenkesLime.withValues(alpha: isDark ? 0.10 : 0.08),
                      ],
                    )
                  : null,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 160),
                  child: Icon(
                    selected ? selectedIcon : icon,
                    key: ValueKey<bool>(selected),
                    size: 21,
                    color: foreground,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: foreground,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTicketCard(BuildContext context, TechnicianTicket ticket) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tosca = isDark ? _kemenkesToscaDark : _kemenkesTosca;
    final amber = isDark ? _amberAccentDark : _amberAccent;
    final isHighPriority = ticket.isHighPriority;

    final Color statusColor;
    final Color statusBg;
    if (ticket.status == 'Dalam pengerjaan') {
      statusColor = isDark ? _kemenkesToscaDark : const Color(0xFF006D62);
      statusBg = _kemenkesTosca.withValues(alpha: isDark ? 0.20 : 0.12);
    } else if (ticket.status == 'Selesai') {
      statusColor = isDark ? _kemenkesLime : const Color(0xFF15803D);
      statusBg = _kemenkesGreen.withValues(alpha: isDark ? 0.22 : 0.11);
    } else {
      statusColor = isDark ? _amberAccentDark : const Color(0xFF92400E);
      statusBg = _amberAccent.withValues(alpha: isDark ? 0.20 : 0.13);
    }

    final Color stripeColor = isHighPriority
        ? LiquidGlassTokens.accentRed
        : (ticket.status == 'Dalam pengerjaan'
              ? tosca
              : (ticket.status == 'Selesai' ? _kemenkesGreen : amber));

    final Color iconColor = ticket.status == 'Selesai'
        ? (isDark ? _kemenkesLime : _kemenkesGreen)
        : (ticket.status == 'Dalam pengerjaan' ? tosca : amber);

    return LiquidTapScale(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: isDark
              ? LiquidGlassTokens.surfaceSolidDark.withValues(alpha: 0.88)
              : Colors.white.withValues(alpha: 0.90),
          border: Border.all(
            color: stripeColor.withValues(alpha: isDark ? 0.28 : 0.18),
          ),
          boxShadow: [
            BoxShadow(
              color: stripeColor.withValues(alpha: isDark ? 0.10 : 0.06),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () {
              LiquidHaptics.tap();
              _openTicket(ticket);
            },
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Garis aksen status vertikal
                    Container(
                      width: 4,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            stripeColor,
                            stripeColor.withValues(alpha: 0.45),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                iconColor.withValues(
                                  alpha: isDark ? 0.24 : 0.15,
                                ),
                                iconColor.withValues(
                                  alpha: isDark ? 0.12 : 0.06,
                                ),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Icon(
                            _ticketIcon(ticket),
                            color: iconColor,
                            size: 21,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '#${ticket.ticketNo}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: tosca,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ),
                              if (isHighPriority)
                                _buildTag(
                                  context,
                                  'Prioritas tinggi',
                                  isDark
                                      ? const Color(0xFFFCA5A5)
                                      : const Color(0xFFB91C1C),
                                  bgColor: LiquidGlassTokens.accentRed
                                      .withValues(alpha: isDark ? 0.22 : 0.11),
                                ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            ticket.title,
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.3,
                              fontWeight: FontWeight.w700,
                              color: DashboardV2Tokens.primaryText(context),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Icon(
                                Icons.location_on_outlined,
                                size: 13.5,
                                color: DashboardV2Tokens.chevronColor(context),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  ticket.unit,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: DashboardV2Tokens.subtitleText(
                                      context,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 9),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              _buildTag(
                                context,
                                ticket.status,
                                statusColor,
                                bgColor: statusBg,
                              ),
                              _buildTag(
                                context,
                                _teamLabel(ticket),
                                DashboardV2Tokens.chevronColor(context),
                              ),
                              if (_scanNotes[ticket.ticketNo]
                                      ?.note
                                      .isNotEmpty ??
                                  false)
                                _buildTag(
                                  context,
                                  'Catatan tersimpan',
                                  isDark
                                      ? _kemenkesLime
                                      : const Color(0xFF15803D),
                                  bgColor: _kemenkesLime.withValues(
                                    alpha: isDark ? 0.22 : 0.18,
                                  ),
                                ),
                            ],
                          ),
                          if (ticket.status == 'Menunggu pengerjaan') ...[
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: GlassButton(
                                key: ValueKey(
                                  'technician-start-work-${ticket.ticketNo}',
                                ),
                                icon: Icons.play_arrow_rounded,
                                label: 'Kerjakan',
                                onPressed: () => _confirmStartWork(ticket),
                              ),
                            ),
                          ],
                          if (ticket.status == 'Dalam pengerjaan') ...[
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: GlassButton(
                                key: ValueKey(
                                  'technician-complete-work-${ticket.ticketNo}',
                                ),
                                icon: Icons.check_circle_outline_rounded,
                                label: 'Selesai',
                                onPressed: () => _confirmCompleteWork(ticket),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    Center(
                      child: Icon(
                        Icons.chevron_right_rounded,
                        color: tosca.withValues(alpha: 0.75),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTag(
    BuildContext context,
    String label,
    Color color, {
    Color? bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
      decoration: BoxDecoration(
        color: bgColor ?? color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }

  Widget _buildTriColorDots() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _dot(_kemenkesTosca),
        const SizedBox(width: 5),
        _dot(_kemenkesGreen),
        const SizedBox(width: 5),
        _dot(_kemenkesLime),
      ],
    );
  }

  Widget _dot(Color color) {
    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _AmbientOrb extends StatelessWidget {
  const _AmbientOrb({
    required this.size,
    required this.color,
    required this.opacity,
  });

  final double size;
  final Color color;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: opacity),
              color.withValues(alpha: opacity * 0.28),
              color.withValues(alpha: 0),
            ],
            stops: const [0, 0.56, 1],
          ),
        ),
      ),
    );
  }
}

class _SavedScanNote {
  const _SavedScanNote({required this.technicianName, required this.note});

  final String technicianName;
  final String note;
}

class _TechnicianTicketSheet extends StatelessWidget {
  const _TechnicianTicketSheet({
    required this.ticket,
    required this.icon,
    required this.teamLabel,
    required this.scanNote,
    required this.isLoadingDetails,
    required this.detailError,
  });

  final TechnicianTicket ticket;
  final IconData icon;
  final String teamLabel;
  final _SavedScanNote? scanNote;
  final bool isLoadingDetails;
  final String? detailError;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tosca = isDark
        ? _TechnicianDashboardPageState._kemenkesToscaDark
        : _TechnicianDashboardPageState._kemenkesTosca;
    final isHighPriority = ticket.isHighPriority;
    final missingDetailLabel = isLoadingDetails
        ? 'Memuat...'
        : detailError != null
        ? 'Gagal dimuat'
        : 'Tidak tersedia';
    final reporterName = ticket.reporterName?.isNotEmpty == true
        ? ticket.reporterName!
        : missingDetailLabel;
    final createdAt = ticket.createdAt?.isNotEmpty == true
        ? _formatTicketDateTime(ticket.createdAt!)
        : missingDetailLabel;

    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 12,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 18,
      ),
      child: GlassCard(
        quality: GlassQuality.standard,
        borderRadius: BorderRadius.circular(26),
        padding: EdgeInsets.zero,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Pita aksen 3 warna Kemenkes
              Container(
                height: 5,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      _TechnicianDashboardPageState._kemenkesTosca,
                      _TechnicianDashboardPageState._kemenkesGreen,
                      _TechnicianDashboardPageState._kemenkesLime,
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: DashboardV2Tokens.chevronColor(context)
                              .withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                tosca.withValues(alpha: isDark ? 0.25 : 0.14),
                                _TechnicianDashboardPageState._kemenkesLime
                                    .withValues(alpha: isDark ? 0.16 : 0.14),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(icon, size: 20, color: tosca),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '#${ticket.ticketNo}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: tosca,
                            ),
                          ),
                        ),
                        if (isHighPriority)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: LiquidGlassTokens.accentRed.withValues(
                                alpha: isDark ? 0.22 : 0.12,
                              ),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Prioritas tinggi',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: isDark
                                    ? const Color(0xFFFCA5A5)
                                    : const Color(0xFFB91C1C),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      ticket.title,
                      style: TextStyle(
                        fontSize: 18,
                        height: 1.3,
                        fontWeight: FontWeight.w800,
                        color: DashboardV2Tokens.primaryText(context),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildDetailRow(
                      context,
                      Icons.location_on_outlined,
                      'Unit: ${ticket.unit}',
                      tosca,
                    ),
                    const SizedBox(height: 8),
                    _buildDetailRow(
                      context,
                      Icons.person_outline_rounded,
                      'Pelapor: $reporterName',
                      tosca,
                    ),
                    const SizedBox(height: 8),
                    _buildDetailRow(
                      context,
                      Icons.calendar_today_rounded,
                      'Tanggal diajukan: $createdAt',
                      tosca,
                    ),
                    if (ticket.startedAt?.isNotEmpty ?? false) ...[
                      const SizedBox(height: 8),
                      _buildDetailRow(
                        context,
                        Icons.play_circle_outline_rounded,
                        'Mulai dikerjakan: ${_formatTicketDateTime(ticket.startedAt!)}',
                        tosca,
                      ),
                    ],
                    if (isLoadingDetails) ...[
                      const SizedBox(height: 10),
                      const LinearProgressIndicator(minHeight: 2),
                    ],
                    if (detailError != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        'Detail tambahan tidak dapat dimuat: $detailError',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                          fontSize: 11,
                        ),
                      ),
                    ],
                    if (ticket.isCompleted) ...[
                      const SizedBox(height: 8),
                      _buildDetailRow(
                        context,
                        Icons.check_circle_outline_rounded,
                        'Status: ${ticket.status}',
                        tosca,
                      ),
                      if (ticket.completedAt != null) ...[
                        const SizedBox(height: 8),
                        _buildDetailRow(
                          context,
                          Icons.schedule_rounded,
                          'Waktu selesai: ${_formatTicketDateTime(ticket.completedAt!)}',
                          tosca,
                        ),
                      ],
                      if (ticket.completionNote?.isNotEmpty ?? false) ...[
                        const SizedBox(height: 14),
                        Text(
                          'Catatan penyelesaian',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: DashboardV2Tokens.primaryText(context),
                          ),
                        ),
                        const SizedBox(height: 7),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            color: tosca.withValues(
                              alpha: isDark ? 0.14 : 0.08,
                            ),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: tosca.withValues(alpha: 0.22),
                            ),
                          ),
                          child: Text(
                            ticket.completionNote!,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.4,
                              color: DashboardV2Tokens.primaryText(context),
                            ),
                          ),
                        ),
                      ],
                    ] else ...[
                      const SizedBox(height: 8),
                      _buildDetailRow(
                        context,
                        Icons.people_outline_rounded,
                        teamLabel,
                        tosca,
                      ),
                    ],
                    if (scanNote != null && scanNote!.note.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      Text(
                        'Catatan hasil scan',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: DashboardV2Tokens.primaryText(context),
                        ),
                      ),
                      const SizedBox(height: 7),
                      _buildDetailRow(
                        context,
                        Icons.person_outline_rounded,
                        'Teknisi: ${scanNote!.technicianName}',
                        tosca,
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: tosca.withValues(alpha: isDark ? 0.14 : 0.08),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: tosca.withValues(alpha: 0.22),
                          ),
                        ),
                        child: Text(
                          scanNote!.note,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            color: DashboardV2Tokens.primaryText(context),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    LiquidTapScale(
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(15),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              _TechnicianDashboardPageState._kemenkesTosca,
                              _TechnicianDashboardPageState._kemenkesGreen,
                              _TechnicianDashboardPageState._kemenkesGreenDeep,
                            ],
                          ),
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(15),
                            onTap: () => Navigator.of(context).pop(),
                            child: const Center(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: Colors.white,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'Tutup',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(
    BuildContext context,
    IconData icon,
    String text,
    Color iconColor,
  ) {
    return Row(
      children: [
        Icon(icon, size: 17, color: iconColor),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: DashboardV2Tokens.subtitleText(context),
            ),
          ),
        ),
      ],
    );
  }
}

String _formatTicketDateTime(String value) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})(.*)$')
      .firstMatch(value.trim());
  if (match == null) return value;
  final suffix = match.group(4)!.replaceFirst('T', ' ');
  return '${match.group(3)}-${match.group(2)}-${match.group(1)}$suffix';
}
