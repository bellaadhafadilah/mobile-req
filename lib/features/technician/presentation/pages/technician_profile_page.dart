import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/glass/liquid_glass_surface.dart';
import 'package:req_rsab/core/ui/tokens/liquid_glass_tokens.dart';

class TechnicianProfilePage extends StatefulWidget {
  const TechnicianProfilePage({
    super.key,
    required this.technicianName,
    required this.username,
    this.profilePhotoBytes,
    this.onProfilePhotoChanged,
  });

  final String technicianName;
  final String username;
  final Uint8List? profilePhotoBytes;
  final ValueChanged<Uint8List>? onProfilePhotoChanged;

  @override
  State<TechnicianProfilePage> createState() => _TechnicianProfilePageState();
}

class _TechnicianProfilePageState extends State<TechnicianProfilePage> {
  static const int _maxPhotoSizeBytes = 5 * 1024 * 1024;

  // Palet Standar Kemenkes RI (Hijau Kemenkes, Tosca/Turquoise, Lime)
  static const Color _kemenkesGreen = Color(0xFF007A38);
  static const Color _kemenkesGreenDeep = Color(0xFF005C2B);
  static const Color _kemenkesTosca = Color(0xFF009B8D);
  static const Color _kemenkesToscaDark = Color(0xFF2DD4BF);
  static const Color _kemenkesLime = Color(0xFFA8CF38);
  static const Color _kemenkesLimeAccessible = Color(0xFF5D8A1B);
  static const Color _kemenkesCyan = Color(0xFF0284C7);
  static const Color _kemenkesCyanDark = Color(0xFF38BDF8);

  Uint8List? _profilePhotoBytes;

  String get _initials {
    final parts = widget.technicianName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2);
    final initials = parts.map((part) => part[0].toUpperCase()).join();
    return initials.isEmpty ? 'T' : initials;
  }

  @override
  void initState() {
    super.initState();
    _profilePhotoBytes = widget.profilePhotoBytes;
  }

  @override
  void didUpdateWidget(covariant TechnicianProfilePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.profilePhotoBytes != oldWidget.profilePhotoBytes) {
      _profilePhotoBytes = widget.profilePhotoBytes;
    }
  }

  Future<void> _pickProfilePhoto() async {
    FilePickerResult? result;
    try {
      result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        withData: kIsWeb,
      );
    } catch (error) {
      if (!mounted) return;
      showGlassSnackBar(
        context,
        message: 'Gagal memilih foto: $error',
        icon: Icons.error_outline_rounded,
      );
      return;
    }

    if (!mounted || result == null || result.files.isEmpty) return;
    final file = result.files.first;
    if (file.size > _maxPhotoSizeBytes) {
      showGlassSnackBar(
        context,
        message: 'Ukuran foto maksimal 5 MB.',
        icon: Icons.error_outline_rounded,
      );
      return;
    }

    Uint8List? bytes = file.bytes;
    if (bytes == null) {
      try {
        bytes = await file.xFile.readAsBytes();
      } catch (error) {
        if (!mounted) return;
        showGlassSnackBar(
          context,
          message: 'Foto tidak dapat dibaca: $error',
          icon: Icons.error_outline_rounded,
        );
        return;
      }
    }
    if (!mounted) return;
    if (bytes.isEmpty) {
      showGlassSnackBar(
        context,
        message: 'Foto tidak dapat dibaca. Silakan pilih foto lain.',
        icon: Icons.error_outline_rounded,
      );
      return;
    }
    if (bytes.lengthInBytes > _maxPhotoSizeBytes) {
      showGlassSnackBar(
        context,
        message: 'Ukuran foto maksimal 5 MB.',
        icon: Icons.error_outline_rounded,
      );
      return;
    }
    setState(() => _profilePhotoBytes = bytes);
    widget.onProfilePhotoChanged?.call(bytes);
    showGlassSnackBar(
      context,
      message: 'Foto profil diperbarui untuk sesi demo ini.',
      icon: Icons.check_circle_outline_rounded,
    );
  }

  Future<void> _copyInfo(String label, String value) async {
    LiquidHaptics.selection();
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    showGlassSnackBar(
      context,
      message: '$label disalin: $value',
      backgroundColor: _kemenkesTosca,
      icon: Icons.copy_rounded,
      duration: const Duration(seconds: 2),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bool highContrast =
        MediaQuery.maybeOf(context)?.highContrast ?? false;
    final tosca = isDark ? _kemenkesToscaDark : _kemenkesTosca;
    final backgroundColors = isDark
        ? const [Color(0xFF071B1E), Color(0xFF0B1725), Color(0xFF0C231D)]
        : const [Color(0xFFE9F8F6), Color(0xFFF6FBF8), Color(0xFFF1F8E9)];

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AuroraBackground(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: highContrast
                ? null
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: backgroundColors,
                  ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (!highContrast) ...[
                Positioned(
                  top: -90,
                  right: -90,
                  child: _ProfileGlow(
                    color: _kemenkesTosca.withValues(alpha: isDark ? 0.20 : 0.14),
                    size: 280,
                  ),
                ),
                Positioned(
                  top: 170,
                  left: -120,
                  child: _ProfileGlow(
                    color: _kemenkesLime.withValues(alpha: isDark ? 0.11 : 0.16),
                    size: 260,
                  ),
                ),
                Positioned(
                  right: -80,
                  bottom: -100,
                  child: _ProfileGlow(
                    color: _kemenkesGreen.withValues(alpha: isDark ? 0.16 : 0.11),
                    size: 280,
                  ),
                ),
              ],
              SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final bool isCompact = constraints.maxWidth < 380;
                        final double hPad = isCompact ? 14.0 : 20.0;

                        return CustomScrollView(
                          slivers: [
                            SliverPadding(
                              padding: EdgeInsets.fromLTRB(hPad, 10, hPad, 32),
                              sliver: SliverList(
                                delegate: SliverChildListDelegate([
                                  _buildHeader(context, isDark, tosca),
                                  const SizedBox(height: 16),
                                  LiquidStaggeredEntrance(
                                    index: 0,
                                    child: _buildProfileHero(
                                      context,
                                      isDark: isDark,
                                      isCompact: isCompact,
                                      tosca: tosca,
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  LiquidStaggeredEntrance(
                                    index: 1,
                                    child: _buildSectionTitle(context, tosca),
                                  ),
                                  const SizedBox(height: 12),
                                  LiquidStaggeredEntrance(
                                    index: 2,
                                    child: _buildAccountInfo(
                                      context,
                                      isDark: isDark,
                                      tosca: tosca,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  LiquidStaggeredEntrance(
                                    index: 3,
                                    child: _buildDemoNotice(
                                      context,
                                      isDark: isDark,
                                      tosca: tosca,
                                    ),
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
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, bool isDark, Color tosca) {
    return Row(
      children: [
        LiquidTapScale(
          child: Material(
            color: isDark
                ? Colors.white.withValues(alpha: 0.08)
                : Colors.white.withValues(alpha: 0.88),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: tosca.withValues(alpha: isDark ? 0.30 : 0.22),
              ),
            ),
            child: IconButton(
              tooltip: 'Kembali ke dashboard',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: () {
                LiquidHaptics.tap();
                Navigator.of(context).pop();
              },
              icon: Icon(
                Icons.arrow_back_rounded,
                color: isDark ? _kemenkesToscaDark : const Color(0xFF006D62),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            'Profil',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: DashboardV2Tokens.primaryText(context),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: tosca.withValues(alpha: isDark ? 0.16 : 0.10),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: tosca.withValues(alpha: isDark ? 0.32 : 0.22),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _dot(_kemenkesTosca),
              const SizedBox(width: 4),
              _dot(_kemenkesGreen),
              const SizedBox(width: 4),
              _dot(_kemenkesLime),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProfileHero(
    BuildContext context, {
    required bool isDark,
    required bool isCompact,
    required Color tosca,
  }) {
    final photoBytes = _profilePhotoBytes;
    final textColor = DashboardV2Tokens.primaryText(context);
    final subtitleColor = DashboardV2Tokens.subtitleText(context);
    final double avatarSize = isCompact ? 88 : 96;

    return Container(
      key: const ValueKey('technician-profile-hero'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: _kemenkesTosca.withValues(alpha: isDark ? 0.14 : 0.11),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? const [Color(0xFF152933), Color(0xFF122330)]
                  : const [Colors.white, Color(0xFFF3FAF7)],
            ),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.16)
                  : Colors.white.withValues(alpha: 0.92),
            ),
          ),
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned(
                top: -95,
                right: -75,
                child: _ProfileGlow(
                  color: _kemenkesTosca.withValues(alpha: isDark ? 0.14 : 0.10),
                  size: 210,
                ),
              ),
              Positioned(
                top: -70,
                left: -80,
                child: _ProfileGlow(
                  color: _kemenkesLime.withValues(alpha: isDark ? 0.08 : 0.11),
                  size: 180,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Pita gradien 3 warna standar Kemenkes
                  Container(
                    height: 5,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          _kemenkesTosca,
                          _kemenkesGreen,
                          _kemenkesLime,
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: isCompact ? 18 : 22,
                      vertical: isCompact ? 20 : 24,
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: Column(
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      _kemenkesTosca,
                                      _kemenkesGreen,
                                      _kemenkesLime,
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: _kemenkesTosca.withValues(
                                        alpha: 0.22,
                                      ),
                                      blurRadius: 18,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: isDark
                                        ? const Color(0xFF142536)
                                        : Colors.white,
                                  ),
                                  child: ClipOval(
                                    child: SizedBox(
                                      width: avatarSize,
                                      height: avatarSize,
                                      child: photoBytes == null
                                          ? _buildInitialsAvatar()
                                          : Image.memory(
                                              photoBytes,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, _, _) =>
                                                  _buildInitialsAvatar(),
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                right: -4,
                                bottom: -2,
                                child: LiquidTapScale(
                                  child: Tooltip(
                                    message: photoBytes == null
                                        ? 'Tambah foto profil'
                                        : 'Ubah foto profil',
                                    child: Material(
                                      color: isDark
                                          ? const Color(0xFF1B3340)
                                          : Colors.white,
                                      shape: CircleBorder(
                                        side: BorderSide(
                                          color: tosca.withValues(alpha: 0.35),
                                          width: 1.5,
                                        ),
                                      ),
                                      elevation: 5,
                                      shadowColor: _kemenkesTosca.withValues(
                                        alpha: 0.25,
                                      ),
                                      child: InkWell(
                                        key: const ValueKey(
                                          'edit-profile-photo-button',
                                        ),
                                        customBorder: const CircleBorder(),
                                        onTap: () {
                                          LiquidHaptics.tap();
                                          _pickProfilePhoto();
                                        },
                                        child: SizedBox(
                                          width: 40,
                                          height: 40,
                                          child: Icon(
                                            Icons.add_a_photo_outlined,
                                            size: 18,
                                            color: tosca,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            widget.technicianName,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: isCompact ? 20 : 22,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                              color: textColor,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            'Teknisi IT',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: subtitleColor,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  _kemenkesTosca.withValues(
                                    alpha: isDark ? 0.22 : 0.12,
                                  ),
                                  _kemenkesLime.withValues(
                                    alpha: isDark ? 0.14 : 0.12,
                                  ),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: tosca.withValues(
                                  alpha: isDark ? 0.34 : 0.22,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(
                                      colors: [_kemenkesTosca, _kemenkesLime],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 7),
                                Text(
                                  'Akun demo aktif',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: isDark
                                        ? _kemenkesToscaDark
                                        : const Color(0xFF006D62),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInitialsAvatar() {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_kemenkesTosca, _kemenkesGreen, _kemenkesGreenDeep],
        ),
      ),
      child: Center(
        child: Text(
          _initials,
          style: const TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, Color tosca) {
    return Row(
      children: [
        Container(
          width: 4.5,
          height: 22,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_kemenkesTosca, _kemenkesGreen, _kemenkesLime],
            ),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'Informasi akun',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
              color: DashboardV2Tokens.primaryText(context),
            ),
          ),
        ),
        Text(
          'Ketuk untuk salin',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: tosca,
          ),
        ),
      ],
    );
  }

  Widget _buildAccountInfo(
    BuildContext context, {
    required bool isDark,
    required Color tosca,
  }) {
    final limeColor = isDark ? _kemenkesLime : _kemenkesLimeAccessible;
    final cyanColor = isDark ? _kemenkesCyanDark : _kemenkesCyan;
    final greenColor = isDark ? const Color(0xFF34D399) : _kemenkesGreen;

    return GlassCard(
      quality: GlassQuality.fallback,
      elevation: 2.5,
      borderColor: isDark
          ? Colors.white.withValues(alpha: 0.14)
          : tosca.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(22),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Column(
        children: [
          _ProfileInfoRow(
            icon: Icons.badge_outlined,
            label: 'Nama lengkap',
            value: widget.technicianName,
            accentColor: tosca,
            onTap: () => _copyInfo('Nama lengkap', widget.technicianName),
          ),
          _buildDivider(context),
          _ProfileInfoRow(
            icon: Icons.alternate_email_rounded,
            label: 'Username',
            value: widget.username,
            accentColor: greenColor,
            onTap: () => _copyInfo('Username', widget.username),
          ),
          _buildDivider(context),
          _ProfileInfoRow(
            icon: Icons.work_outline_rounded,
            label: 'Peran',
            value: 'Teknisi IT',
            accentColor: limeColor,
          ),
          _buildDivider(context),
          _ProfileInfoRow(
            icon: Icons.storage_outlined,
            label: 'Jenis akun',
            value: 'Demo lokal',
            accentColor: cyanColor,
            trailingBadge: 'Sesi Demo',
          ),
        ],
      ),
    );
  }

  Widget _buildDemoNotice(
    BuildContext context, {
    required bool isDark,
    required Color tosca,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [
                  _kemenkesTosca.withValues(alpha: 0.15),
                  _kemenkesLime.withValues(alpha: 0.08),
                ]
              : [
                  const Color(0xFFEAF7F5),
                  const Color(0xFFF3F9E8),
                ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: tosca.withValues(alpha: isDark ? 0.30 : 0.22),
        ),
        boxShadow: [
          BoxShadow(
            color: _kemenkesTosca.withValues(alpha: 0.07),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: tosca.withValues(alpha: isDark ? 0.22 : 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.info_outline_rounded, color: tosca, size: 18),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              'Data profil dan foto hanya tersimpan sementara di sesi demo '
              'dan belum terhubung ke database.',
              style: TextStyle(
                fontSize: 12,
                height: 1.45,
                fontWeight: FontWeight.w500,
                color: DashboardV2Tokens.subtitleText(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider(BuildContext context) {
    return Divider(
      height: 1,
      color: DashboardV2Tokens.chevronColor(context).withValues(alpha: 0.14),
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

class _ProfileInfoRow extends StatelessWidget {
  const _ProfileInfoRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.accentColor,
    this.trailingBadge,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accentColor;
  final String? trailingBadge;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final rowContent = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  accentColor.withValues(alpha: isDark ? 0.25 : 0.16),
                  accentColor.withValues(alpha: isDark ? 0.12 : 0.06),
                ],
              ),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: accentColor.withValues(alpha: 0.16)),
            ),
            child: Icon(icon, size: 19, color: accentColor),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: DashboardV2Tokens.subtitleText(context),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: DashboardV2Tokens.primaryText(context),
                  ),
                ),
              ],
            ),
          ),
          if (trailingBadge != null) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: isDark ? 0.20 : 0.11),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                trailingBadge!,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: accentColor,
                ),
              ),
            ),
          ] else if (onTap != null) ...[
            const SizedBox(width: 8),
            Icon(
              Icons.copy_rounded,
              size: 16,
              color: DashboardV2Tokens.chevronColor(context),
            ),
          ],
        ],
      ),
    );

    if (onTap == null) return rowContent;

    return LiquidTapScale(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: rowContent,
        ),
      ),
    );
  }
}

class _ProfileGlow extends StatelessWidget {
  const _ProfileGlow({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SizedBox(
        width: size,
        height: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [color, color.withValues(alpha: 0)],
            ),
          ),
        ),
      ),
    );
  }
}
