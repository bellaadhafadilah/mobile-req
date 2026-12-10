import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/app/router/app_router.dart';
import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/shell/glass_floating_nav_bar.dart';
import 'package:req_rsab/core/ui/tokens/liquid_glass_tokens.dart';
import 'package:req_rsab/features/auth/presentation/pages/login_page.dart';
import 'package:req_rsab/features/auth/presentation/pages/pelapor_profile_page.dart';
import 'package:req_rsab/features/dashboard_req/presentation/pages/dashboard_req_page.dart';
import 'package:req_rsab/features/komplain/presentation/pages/komplain_form_page.dart';
import 'package:req_rsab/features/permintaan/presentation/pages/request_form_page.dart';
import 'package:req_rsab/features/status/presentation/pages/cek_status_page.dart';
import 'package:req_rsab/services/api_service.dart';

typedef DashboardProfileLoader = Future<PelaporProfile> Function();

class HomePage extends StatefulWidget {
  const HomePage({super.key, this.profileLoader});

  final DashboardProfileLoader? profileLoader;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentNavIndex = 0;
  bool _isNavVisible = true;
  bool _logoPrecached = false;
  int _permintaanTotal = 0;
  int _komplainTotal = 0;
  bool _summarySynced = false;
  List<_RecentTicketPreview> _recentTickets = const [];
  String? _reporterName;
  String? _reporterUnit;
  String? _profileHeaderError;
  bool _isLoadingProfile = true;

  static const String _logoAsset = 'icons/logo-fullname.png';

  @override
  void initState() {
    super.initState();
    _loadLiveSummary();
    _loadReporterProfile();
  }

  Future<void> _loadReporterProfile() async {
    try {
      final profile =
          await (widget.profileLoader?.call() ??
              ApiService.instance.getProfile());
      if (!mounted) return;
      setState(() {
        _reporterName = profile.name.trim().isEmpty
            ? null
            : profile.name.trim();
        _reporterUnit = profile.unitKerja.trim().isEmpty
            ? null
            : profile.unitKerja.trim();
        _profileHeaderError = null;
        _isLoadingProfile = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _profileHeaderError = error.message;
        _isLoadingProfile = false;
      });
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() {
        _profileHeaderError = error.message;
        _isLoadingProfile = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _profileHeaderError = error.toString();
        _isLoadingProfile = false;
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_logoPrecached) {
      _logoPrecached = true;
      precacheImage(const AssetImage(_logoAsset), context);
    }
  }

  Future<void> _loadLiveSummary() async {
    try {
      final dash = await ApiService.instance.getDashboard();
      final summary = dash.raw['summary'] as Map<String, dynamic>? ?? {};
      final previews = <_RecentTicketPreview>[];

      void collect(dynamic rawList, String jenis) {
        if (rawList is! List) return;
        for (final entry in rawList) {
          if (entry is! Map) continue;
          final map = Map<String, dynamic>.from(entry);
          final ticketNo = map['ticket_no']?.toString().trim() ?? '';
          if (ticketNo.isEmpty) continue;
          previews.add(
            _RecentTicketPreview(
              ticketNo: ticketNo,
              jenis: jenis,
              judul: (map['kerusakan'] ?? map['permintaan'] ?? 'Tiket IT')
                  .toString(),
              unit: (map['unit_kerja'] ?? '-').toString(),
              tanggal: (map['created_at'] ?? '').toString(),
            ),
          );
        }
      }

      collect(dash.raw['latest_komplains'], 'Komplain');
      collect(dash.raw['latest_permintaans'], 'Permintaan');

      if (!mounted) return;
      setState(() {
        _permintaanTotal = (summary['permintaan_total'] as num?)?.toInt() ?? 0;
        _komplainTotal = (summary['komplain_total'] as num?)?.toInt() ?? 0;
        _recentTickets = previews.take(3).toList();
        _summarySynced = true;
      });
    } catch (_) {
      // Tetap tampil bersih saat offline / test environment
    }
  }

  void _navigateTo(Widget page, int navIndex) {
    setState(() {
      _currentNavIndex = navIndex;
      _isNavVisible = true;
    });
    Navigator.push(context, MaterialPageRoute(builder: (context) => page)).then(
      (_) {
        if (mounted) {
          setState(() {
            _currentNavIndex = 0;
            _isNavVisible = true;
          });
          _loadLiveSummary();
        }
      },
    );
  }

  void _openProfilePage() {
    LiquidHaptics.tap();
    Navigator.of(context)
        .push<void>(
          MaterialPageRoute(builder: (_) => const PelaporProfilePage()),
        )
        .then((_) {
          if (mounted) _loadReporterProfile();
        });
  }

  Future<void> _handleLogout() async {
    LiquidHaptics.tap();
    final confirmed = await showLogoutConfirmDialog(context);
    if (!confirmed || !mounted) return;

    final router = GoRouter.maybeOf(context);
    if (router != null) {
      ProviderScope.containerOf(
        context,
        listen: false,
      ).read(authSessionProvider.notifier).signOut();
      router.go(AppRoutes.login);
      return;
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final padding = MediaQuery.paddingOf(context);
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14.0;

    // 4 tab utama di Bottom Bar — tanpa duplikasi kartu di body Beranda
    const navItems = [
      GlassNavItem(
        icon: Icons.dashboard_outlined,
        selectedIcon: Icons.dashboard_rounded,
        label: 'Beranda',
      ),
      GlassNavItem(
        icon: Icons.add_box_outlined,
        selectedIcon: Icons.add_box_rounded,
        label: 'Permintaan',
      ),
      GlassNavItem(
        icon: Icons.pending_actions_outlined,
        selectedIcon: Icons.pending_actions_rounded,
        label: 'Status',
      ),
      GlassNavItem(
        icon: Icons.build_circle_outlined,
        selectedIcon: Icons.build_circle_rounded,
        label: 'Komplain',
      ),
    ];

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBody: true,
      bottomNavigationBar: GlassFloatingNavBar(
        items: navItems,
        currentIndex: _currentNavIndex,
        visible: _isNavVisible,
        onTap: (index) {
          switch (index) {
            case 0:
              setState(() => _currentNavIndex = 0);
              _loadLiveSummary();
              break;
            case 1:
              _navigateTo(const RequestFormPage(), index);
              break;
            case 2:
              _navigateTo(const CekStatusPage(), index);
              break;
            case 3:
              _navigateTo(const KomplainFormPage(), index);
              break;
          }
        },
      ),
      body: AuroraBackground(
        child: NotificationListener<UserScrollNotification>(
          onNotification: (notification) {
            if (notification.metrics.pixels <= 8 ||
                notification.direction == ScrollDirection.forward) {
              if (!_isNavVisible) setState(() => _isNavVisible = true);
            } else if (notification.direction == ScrollDirection.reverse) {
              if (_isNavVisible) setState(() => _isNavVisible = false);
            }
            return false;
          },
          child: RefreshIndicator(
            color: DashboardV2Tokens.primaryIcon(context),
            onRefresh: _loadLiveSummary,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = constraints.maxWidth < 380;
                final horizontalPad = isCompact ? 16.0 : 20.0;
                final stackSideCards =
                    constraints.maxWidth < 340 ||
                    (isCompact && textScale >= 1.4);

                return SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    horizontalPad,
                    padding.top + 14,
                    horizontalPad,
                    72 + 26 + padding.bottom + 20,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 680),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 1. Header profil dan tombol Keluar
                          _HomeProfileHeader(
                            isDark: isDark,
                            reporterName: _reporterName,
                            reporterUnit: _reporterUnit,
                            isLoadingProfile: _isLoadingProfile,
                            profileHeaderError: _profileHeaderError,
                            onProfileTap: _openProfilePage,
                            onLogoutTap: _handleLogout,
                          ),

                          const SizedBox(height: 18),

                          // 2. Blok Judul & Identitas Institusi
                          LiquidStaggeredEntrance(
                            index: 0,
                            child: _HomeTitleHeader(
                              isDark: isDark,
                              isCompact: isCompact,
                              logoAsset: _logoAsset,
                            ),
                          ),

                          const SizedBox(height: 20),

                          // 3. Ringkasan Real-Time & Akses Dashboard Permintaan
                          LiquidStaggeredEntrance(
                            index: 1,
                            child: _HomeSummaryCard(
                              isDark: isDark,
                              isCompact: isCompact,
                              stackCounters: stackSideCards,
                              summarySynced: _summarySynced,
                              permintaanTotal: _permintaanTotal,
                              komplainTotal: _komplainTotal,
                              recentTickets: _recentTickets,
                              onTap: () =>
                                  _navigateTo(const DashboardReqPage(), 0),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeProfileHeader extends StatelessWidget {
  const _HomeProfileHeader({
    required this.isDark,
    required this.reporterName,
    required this.reporterUnit,
    required this.isLoadingProfile,
    required this.profileHeaderError,
    required this.onProfileTap,
    required this.onLogoutTap,
  });

  final bool isDark;
  final String? reporterName;
  final String? reporterUnit;
  final bool isLoadingProfile;
  final String? profileHeaderError;
  final VoidCallback onProfileTap;
  final VoidCallback onLogoutTap;

  @override
  Widget build(BuildContext context) {
    final accent = DashboardV2Tokens.primaryIcon(context);
    final unitText =
        reporterUnit ??
        (isLoadingProfile
            ? 'Memuat unit kerja...'
            : profileHeaderError == null
            ? 'Unit kerja belum tersedia'
            : 'Unit kerja gagal dimuat');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.08)
            : Colors.white.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.14)
              : Colors.white.withValues(alpha: 0.95),
        ),
        boxShadow: const [DashboardV2Tokens.logoCapsuleShadow],
      ),
      child: Row(
        children: [
          IconButton(
            key: const ValueKey('reporter-profile-button'),
            tooltip: 'Profil',
            constraints: const BoxConstraints.tightFor(width: 48, height: 48),
            padding: EdgeInsets.zero,
            onPressed: onProfileTap,
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: isDark
                          ? [
                              const Color(0xFF31B86B).withValues(alpha: 0.28),
                              const Color(0xFF009B8D).withValues(alpha: 0.18),
                            ]
                          : [
                              const Color(0xFF009B8D).withValues(alpha: 0.14),
                              const Color(0xFF007A38).withValues(alpha: 0.14),
                            ],
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: accent.withValues(alpha: isDark ? 0.45 : 0.25),
                    ),
                  ),
                  child: Icon(
                    Icons.person_rounded,
                    size: 22,
                    color: isDark ? Colors.white : const Color(0xFF007A38),
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 11,
                    height: 11,
                    decoration: BoxDecoration(
                      color: const Color(0xFF22C55E),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isDark ? const Color(0xFF0F2234) : Colors.white,
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: onProfileTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 4,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        reporterName ?? 'Profil Pelapor',
                        key: const ValueKey('dashboard-reporter-name'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: DashboardV2Tokens.primaryText(context),
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.15,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Icon(Icons.business_rounded, size: 13, color: accent),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              unitText,
                              key: const ValueKey('dashboard-reporter-unit'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: DashboardV2Tokens.subtitleText(context),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GlassSurface(
            variant: GlassSurfaceVariant.frosted,
            tier: GlassSurfaceTier.premium,
            width: 48,
            height: 48,
            borderRadius: BorderRadius.circular(24),
            tooltip: 'Keluar',
            semanticLabel: 'Keluar',
            onTap: onLogoutTap,
            child: Center(
              child: Icon(
                Icons.logout_rounded,
                size: 20,
                color: isDark ? Colors.white : DashboardV2Tokens.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeTitleHeader extends StatelessWidget {
  const _HomeTitleHeader({
    required this.isDark,
    required this.isCompact,
    required this.logoAsset,
  });

  final bool isDark;
  final bool isCompact;
  final String logoAsset;

  @override
  Widget build(BuildContext context) {
    final eyebrowColor = DashboardV2Tokens.eyebrow(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: eyebrowColor.withValues(alpha: isDark ? 0.16 : 0.10),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: eyebrowColor.withValues(alpha: isDark ? 0.30 : 0.18),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: eyebrowColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'DASHBOARD',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                      color: eyebrowColor,
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            RepaintBoundary(
              child: Container(
                height: 36,
                width: 104,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.96),
                  ),
                  boxShadow: const [DashboardV2Tokens.logoCapsuleShadow],
                ),
                alignment: Alignment.center,
                child: Image.asset(
                  logoAsset,
                  height: 28,
                  fit: BoxFit.contain,
                  semanticLabel: 'Logo Kemenkes RSAB Harapan Kita',
                  errorBuilder: (context, error, stackTrace) =>
                      const SizedBox(width: 84, height: 28),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Semantics(
          header: true,
          child: Text(
            'Portal Layanan IT',
            style: TextStyle(
              fontSize: isCompact ? 26 : 28,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
              height: 1.12,
              color: DashboardV2Tokens.primaryText(context),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Container(
              width: 18,
              height: 3.5,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: const LinearGradient(
                  colors: [Color(0xFF009B8D), Color(0xFF007A38)],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'RSAB Harapan Kita',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: DashboardV2Tokens.subheadingText(context),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _HomeSummaryCard extends StatelessWidget {
  const _HomeSummaryCard({
    required this.isDark,
    required this.isCompact,
    required this.stackCounters,
    required this.summarySynced,
    required this.permintaanTotal,
    required this.komplainTotal,
    required this.recentTickets,
    required this.onTap,
  });

  final bool isDark;
  final bool isCompact;
  final bool stackCounters;
  final bool summarySynced;
  final int permintaanTotal;
  final int komplainTotal;
  final List<_RecentTicketPreview> recentTickets;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primaryIcon = DashboardV2Tokens.primaryIcon(context);
    final permintaanColor = isDark
        ? const Color(0xFF34D399)
        : const Color(0xFF007A38);
    final komplainColor = isDark
        ? const Color(0xFFFBBF24)
        : const Color(0xFFC2410C);

    return GlassSurface(
      variant: GlassSurfaceVariant.frosted,
      tier: GlassSurfaceTier.simulated,
      borderRadius: BorderRadius.circular(24),
      constraints: const BoxConstraints(minHeight: 92),
      padding: EdgeInsets.all(isCompact ? 15 : 18),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: primaryIcon.withValues(alpha: isDark ? 0.18 : 0.11),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  Icons.grid_view_rounded,
                  size: 19,
                  color: primaryIcon,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Dashboard Permintaan',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: DashboardV2Tokens.primaryText(context),
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      'Ringkasan antrean & tiket terbaru',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: DashboardV2Tokens.subtitleText(context),
                      ),
                    ),
                  ],
                ),
              ),
              if (summarySynced) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: LiquidGlassTokens.accentGreen.withValues(
                      alpha: isDark ? 0.20 : 0.13,
                    ),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: LiquidGlassTokens.accentGreen.withValues(
                        alpha: isDark ? 0.35 : 0.24,
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isDark
                              ? const Color(0xFF4ADE80)
                              : LiquidGlassTokens.accentGreenAccessible,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Live',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? const Color(0xFF86EFAC)
                              : LiquidGlassTokens.accentGreenAccessible,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(width: 6),
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.black.withValues(alpha: 0.04),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: DashboardV2Tokens.chevronColor(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (stackCounters) ...[
            _LiveCounterTile(
              label: 'Permintaan IT',
              subtitle: 'Total pengajuan',
              value: '$permintaanTotal',
              icon: Icons.assignment_turned_in_rounded,
              color: permintaanColor,
            ),
            const SizedBox(height: 10),
            _LiveCounterTile(
              label: 'Komplain IT',
              subtitle: 'Total laporan',
              value: '$komplainTotal',
              icon: Icons.build_circle_rounded,
              color: komplainColor,
            ),
          ] else
            Row(
              children: [
                Expanded(
                  child: _LiveCounterTile(
                    label: 'Permintaan IT',
                    subtitle: 'Total pengajuan',
                    value: '$permintaanTotal',
                    icon: Icons.assignment_turned_in_rounded,
                    color: permintaanColor,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _LiveCounterTile(
                    label: 'Komplain IT',
                    subtitle: 'Total laporan',
                    value: '$komplainTotal',
                    icon: Icons.build_circle_rounded,
                    color: komplainColor,
                  ),
                ),
              ],
            ),
          if (recentTickets.isNotEmpty) ...[
            const SizedBox(height: 16),
            Divider(
              height: 1,
              color: isDark
                  ? Colors.white.withValues(alpha: 0.10)
                  : Colors.black.withValues(alpha: 0.06),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Tiket Terbaru',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: DashboardV2Tokens.primaryText(context),
                    ),
                  ),
                ),
                Text(
                  'Lihat semua',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: primaryIcon,
                  ),
                ),
                const SizedBox(width: 2),
                Icon(Icons.arrow_forward_rounded, size: 13, color: primaryIcon),
              ],
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < recentTickets.length; i++) ...[
              _RecentTicketRow(ticket: recentTickets[i], isDark: isDark),
              if (i < recentTickets.length - 1) const SizedBox(height: 8),
            ],
          ],
        ],
      ),
    );
  }
}

class _RecentTicketRow extends StatelessWidget {
  const _RecentTicketRow({required this.ticket, required this.isDark});

  final _RecentTicketPreview ticket;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final isKomplain = ticket.jenis == 'Komplain';
    final badgeColor = isKomplain
        ? (isDark ? const Color(0xFFFBBF24) : const Color(0xFFC2410C))
        : (isDark ? const Color(0xFF34D399) : const Color(0xFF007A38));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.05)
            : Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.09)
              : Colors.black.withValues(alpha: 0.05),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: isDark ? 0.18 : 0.11),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '#${ticket.ticketNo}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: badgeColor,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 7,
                  vertical: 2.5,
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.black.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  ticket.jenis,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: DashboardV2Tokens.subtitleText(context),
                  ),
                ),
              ),
              if (ticket.tanggal.trim().isNotEmpty) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    ticket.tanggal,
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                      color: DashboardV2Tokens.chevronColor(context),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${ticket.judul} • ${ticket.unit}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: DashboardV2Tokens.primaryText(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentTicketPreview {
  const _RecentTicketPreview({
    required this.ticketNo,
    required this.jenis,
    required this.judul,
    required this.unit,
    required this.tanggal,
  });

  final String ticketNo;
  final String jenis;
  final String judul;
  final String unit;
  final String tanggal;
}

class _LiveCounterTile extends StatelessWidget {
  const _LiveCounterTile({
    required this.label,
    required this.subtitle,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String subtitle;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [color.withValues(alpha: 0.18), color.withValues(alpha: 0.08)]
              : [color.withValues(alpha: 0.10), color.withValues(alpha: 0.04)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withValues(alpha: isDark ? 0.30 : 0.18),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: isDark ? 0.24 : 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 15, color: color),
              ),
              const Spacer(),
              Text(
                value,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  height: 1.0,
                  color: isDark ? Colors.white : color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: DashboardV2Tokens.primaryText(context),
            ),
          ),
          const SizedBox(height: 1),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: DashboardV2Tokens.subtitleText(context),
            ),
          ),
        ],
      ),
    );
  }
}
