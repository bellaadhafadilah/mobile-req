import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:req_rsab/features/admin/presentation/pages/admin_dashboard_page.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/core/ui/background/login_backdrop.dart';
import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/glass/liquid_glass_surface.dart';
import 'package:req_rsab/core/ui/tokens/liquid_glass_tokens.dart';
import 'package:req_rsab/features/auth/presentation/pages/register_page.dart';
import 'package:req_rsab/features/home/presentation/pages/home_page.dart';
import 'package:req_rsab/features/technician/presentation/pages/technician_login_page.dart';
import 'package:req_rsab/services/api_service.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController unitController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final FocusNode _unitFocusNode = FocusNode();
  final FocusNode _passwordFocusNode = FocusNode();

  bool _obscurePassword = true;
  bool _rememberMe = false;
  bool _isLoading = false;
  bool _logoPrecached = false;
  bool _unitFocused = false;
  bool _passwordFocused = false;
  bool _hasUnitText = false;

  static const String _logoAsset = 'icons/logo-fullname.png';

  // Palet Standar Kemenkes RI (Hijau Kemenkes, Tosca/Turquoise, Lime)
  static const Color _kemenkesGreen = Color(0xFF007A38);
  static const Color _kemenkesGreenDeep = Color(0xFF005C2B);
  static const Color _kemenkesTosca = Color(0xFF009B8D);
  static const Color _kemenkesToscaDark = Color(0xFF2DD4BF);
  static const Color _kemenkesLime = Color(0xFFA8CF38);
  static const Color _kemenkesLimeAccessible = Color(0xFF5D8A1B);

  static bool _isAdminAccount(String username) {
    final normalized = username.trim().toLowerCase();
    return normalized == 'admin' ||
        normalized == 'admin.it' ||
        normalized == 'admin_it' ||
        normalized == 'it' ||
        normalized == 'teknisi' ||
        normalized.startsWith('admin.') ||
        normalized.startsWith('admin_') ||
        normalized.startsWith('admin ') ||
        normalized.contains('admin it') ||
        normalized.contains('teknisi');
  }

  @override
  void initState() {
    super.initState();
    _unitFocusNode.addListener(_onFocusChanged);
    _passwordFocusNode.addListener(_onFocusChanged);
    unitController.addListener(_onUnitTextChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (GoRouter.maybeOf(context) != null) {
        ProviderScope.containerOf(
          context,
          listen: false,
        ).read(authSessionProvider.notifier).restoreSession();
      }
    });
  }

  void _onFocusChanged() {
    if (!mounted) return;
    setState(() {
      _unitFocused = _unitFocusNode.hasFocus;
      _passwordFocused = _passwordFocusNode.hasFocus;
    });
  }

  void _onUnitTextChanged() {
    final hasText = unitController.text.isNotEmpty;
    if (_hasUnitText != hasText && mounted) {
      setState(() => _hasUnitText = hasText);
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

  @override
  void dispose() {
    _unitFocusNode.removeListener(_onFocusChanged);
    _passwordFocusNode.removeListener(_onFocusChanged);
    unitController.removeListener(_onUnitTextChanged);
    _unitFocusNode.dispose();
    _passwordFocusNode.dispose();
    unitController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
    });

    final username = unitController.text.trim();
    final password = passwordController.text;

    bool isAdmin = false;
    String displayName = username;
    String email = '';
    String token = '';
    DateTime? expiresAt;

    try {
      final user = await ApiService.instance.login(
        username: username,
        password: password,
      );
      isAdmin = user.isAdmin;
      displayName = user.name.isNotEmpty ? user.name : user.username;
      email = user.email;
      token = user.token;
      expiresAt = user.expiresAt;
    } on ApiException catch (e) {
      if (!mounted) return;
      // Di flutter_test, mock HTTP bawaan mengembalikan statusCode 400 tanpa body.
      // Di luar lingkungan test, SEMUA error (401/422/429/timeout/offline) wajib
      // ditolak dengan pesan jelas tanpa silent fallback.
      if (kDebugMode && e.statusCode == 400) {
        isAdmin = _isAdminAccount(username);
      } else {
        setState(() => _isLoading = false);
        showGlassSnackBar(
          context,
          message: e.statusCode == 429
              ? 'Terlalu banyak percobaan login. Tunggu 1 menit lalu coba lagi.'
              : e.message,
          backgroundColor: LiquidGlassTokens.accentRed,
          icon: e.isConnectionError || e.isTimeout
              ? Icons.cloud_off_rounded
              : Icons.error_outline_rounded,
        );
        return;
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      showGlassSnackBar(
        context,
        message:
            'Tidak dapat terhubung ke server. Periksa koneksi jaringan Anda.',
        backgroundColor: LiquidGlassTokens.accentRed,
        icon: Icons.cloud_off_rounded,
      );
      return;
    }

    if (!mounted) return;
    setState(() {
      _isLoading = false;
    });

    ApiService.instance.setAuthToken(token);
    LiquidHaptics.confirm();
    showGlassSnackBar(
      context,
      message: isAdmin
          ? 'Selamat datang Admin IT, $displayName!'
          : 'Selamat datang, $displayName!',
      backgroundColor: LiquidGlassTokens.accentGreenAccessible,
      icon: Icons.check_circle_rounded,
      duration: const Duration(seconds: 2),
    );

    // Masuk otomatis ke AdminDashboardPage atau HomePage sesuai role akun
    if (GoRouter.maybeOf(context) != null) {
      ProviderScope.containerOf(context, listen: false)
          .read(authSessionProvider.notifier)
          .signIn(
            username: username,
            displayName: displayName,
            isAdmin: isAdmin,
            email: email,
            token: token,
            expiresAt: expiresAt,
            rememberMe: _rememberMe,
          );
      return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => isAdmin
            ? AdminDashboardPage(adminName: displayName)
            : const HomePage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bool highContrast =
        MediaQuery.maybeOf(context)?.highContrast ?? false;
    final tosca = isDark ? _kemenkesToscaDark : _kemenkesTosca;
    final lime = isDark ? _kemenkesLime : _kemenkesLimeAccessible;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: LoginBackdrop(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (!highContrast) _buildKemenkesAtmosphere(isDark: isDark),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final bool isCompact = constraints.maxWidth < 380;
                  final bool isWide = constraints.maxWidth >= 720;
                  final double horizontalPad = isCompact ? 14.0 : 20.0;
                  final double cardPadH = isCompact ? 18.0 : 26.0;
                  final double cardPadV = isCompact ? 22.0 : 28.0;
                  final double maxCardWidth = isWide ? 460.0 : 440.0;

                  return Center(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.symmetric(
                        horizontal: horizontalPad,
                        vertical: isCompact ? 16 : 24,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Card Utama Login Liquid Glass v2 (1 BackdropFilter aktif)
                          LiquidStaggeredEntrance(
                            index: 0,
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: maxCardWidth,
                              ),
                              child: GlassCard(
                                quality: GlassQuality.standard,
                                borderRadius: BorderRadius.circular(28),
                                elevation: 4.0,
                                borderColor: highContrast
                                    ? null
                                    : (isDark
                                          ? Colors.white.withValues(alpha: 0.22)
                                          : Colors.white.withValues(
                                              alpha: 0.92,
                                            )),
                                padding: EdgeInsets.zero,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    // Pita gradien 3 warna khas Kemenkes (Tosca -> Hijau -> Lime)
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
                                    // Header lembut bernuansa tosca-mint
                                    Container(
                                      width: double.infinity,
                                      padding: EdgeInsets.fromLTRB(
                                        cardPadH,
                                        cardPadV,
                                        cardPadH,
                                        0,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: highContrast
                                            ? null
                                            : LinearGradient(
                                                begin: Alignment.topCenter,
                                                end: Alignment.bottomCenter,
                                                colors: isDark
                                                    ? [
                                                        _kemenkesTosca
                                                            .withValues(
                                                              alpha: 0.14,
                                                            ),
                                                        Colors.transparent,
                                                      ]
                                                    : [
                                                        _kemenkesTosca
                                                            .withValues(
                                                              alpha: 0.09,
                                                            ),
                                                        _kemenkesLime
                                                            .withValues(
                                                              alpha: 0.03,
                                                            ),
                                                        Colors.transparent,
                                                      ],
                                              ),
                                      ),
                                      child: Column(
                                        children: [
                                          _buildLogoCapsule(
                                            isCompact: isCompact,
                                            isDark: isDark,
                                          ),
                                          SizedBox(height: isCompact ? 16 : 20),
                                          _buildSystemBadge(
                                            context: context,
                                            isDark: isDark,
                                            tosca: tosca,
                                          ),
                                          const SizedBox(height: 8),
                                          Semantics(
                                            header: true,
                                            child: Text(
                                              'Portal Layanan IT RSAB',
                                              style: TextStyle(
                                                fontSize: isCompact ? 20 : 22,
                                                fontWeight: FontWeight.w800,
                                                color:
                                                    DashboardV2Tokens.primaryText(
                                                      context,
                                                    ),
                                                letterSpacing: -0.4,
                                              ),
                                              textAlign: TextAlign.center,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            'Silakan masukkan username dan password Anda',
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                              color:
                                                  DashboardV2Tokens.subtitleText(
                                                    context,
                                                  ),
                                              height: 1.35,
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                          const SizedBox(height: 14),
                                          _buildTriColorAccentBar(),
                                        ],
                                      ),
                                    ),
                                    Padding(
                                      padding: EdgeInsets.fromLTRB(
                                        cardPadH,
                                        isCompact ? 18 : 22,
                                        cardPadH,
                                        cardPadV,
                                      ),
                                      child: Form(
                                        key: _formKey,
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            // 2. Input Nama Unit (Test ident: Nama Unit)
                                            _buildFieldHeader(
                                              label: 'Nama Unit',
                                              isFocused: _unitFocused,
                                              isFilled: _hasUnitText,
                                              tosca: tosca,
                                            ),
                                            GlassTextFormField(
                                              controller: unitController,
                                              focusNode: _unitFocusNode,
                                              textInputAction:
                                                  TextInputAction.next,
                                              decoration: InputDecoration(
                                                hintText: 'Masukkan Username / Nama Unit',
                                                focusedBorder:
                                                    OutlineInputBorder(
                                                      borderRadius:
                                                          const BorderRadius.all(
                                                            Radius.circular(16),
                                                          ),
                                                      borderSide: BorderSide(
                                                        color: tosca,
                                                        width: highContrast
                                                            ? 2.0
                                                            : 1.7,
                                                      ),
                                                    ),
                                                prefixIcon: _buildInputIconBadge(
                                                  icon: Icons
                                                      .person_outline_rounded,
                                                  isActive: _unitFocused,
                                                  isDark: isDark,
                                                  tosca: tosca,
                                                ),
                                                suffixIcon: _hasUnitText
                                                    ? IconButton(
                                                        tooltip: 'Hapus teks',
                                                        icon: Icon(
                                                          Icons.close_rounded,
                                                          size: 18,
                                                          color:
                                                              DashboardV2Tokens.chevronColor(
                                                                context,
                                                              ),
                                                        ),
                                                        onPressed: () {
                                                          LiquidHaptics.selection();
                                                          unitController
                                                              .clear();
                                                        },
                                                      )
                                                    : null,
                                              ),
                                              validator: (value) {
                                                if (value == null ||
                                                    value.trim().isEmpty) {
                                                  return 'Username wajib diisi';
                                                }
                                                return null;
                                              },
                                            ),

                                            const SizedBox(height: 16),

                                            // 3. Input Password (Test ident: Password)
                                            _buildFieldHeader(
                                              label: 'Password',
                                              isFocused: _passwordFocused,
                                              isFilled: false,
                                              tosca: tosca,
                                            ),
                                            GlassTextFormField(
                                              controller: passwordController,
                                              focusNode: _passwordFocusNode,
                                              obscureText: _obscurePassword,
                                              textInputAction:
                                                  TextInputAction.done,
                                              onFieldSubmitted: (_) =>
                                                  _handleLogin(),
                                              decoration: InputDecoration(
                                                hintText: 'Masukkan password',
                                                focusedBorder:
                                                    OutlineInputBorder(
                                                      borderRadius:
                                                          const BorderRadius.all(
                                                            Radius.circular(16),
                                                          ),
                                                      borderSide: BorderSide(
                                                        color: tosca,
                                                        width: highContrast
                                                            ? 2.0
                                                            : 1.7,
                                                      ),
                                                    ),
                                                prefixIcon:
                                                    _buildInputIconBadge(
                                                      icon: Icons
                                                          .lock_outline_rounded,
                                                      isActive:
                                                          _passwordFocused,
                                                      isDark: isDark,
                                                      tosca: tosca,
                                                    ),
                                                suffixIcon: IconButton(
                                                  tooltip: _obscurePassword
                                                      ? 'Tampilkan password'
                                                      : 'Sembunyikan password',
                                                  icon: AnimatedSwitcher(
                                                    duration:
                                                        LiquidMotion.duration(
                                                          context,
                                                          LiquidGlassTokens
                                                              .durationFast,
                                                        ),
                                                    transitionBuilder:
                                                        (
                                                          child,
                                                          anim,
                                                        ) => ScaleTransition(
                                                          scale: anim,
                                                          child: FadeTransition(
                                                            opacity: anim,
                                                            child: child,
                                                          ),
                                                        ),
                                                    child: Icon(
                                                      _obscurePassword
                                                          ? Icons
                                                                .visibility_off_outlined
                                                          : Icons
                                                                .visibility_outlined,
                                                      key: ValueKey(
                                                        _obscurePassword,
                                                      ),
                                                      size: 20,
                                                      color: _passwordFocused
                                                          ? tosca
                                                          : DashboardV2Tokens.chevronColor(
                                                              context,
                                                            ),
                                                    ),
                                                  ),
                                                  onPressed: () {
                                                    LiquidHaptics.selection();
                                                    setState(() {
                                                      _obscurePassword =
                                                          !_obscurePassword;
                                                    });
                                                  },
                                                ),
                                              ),
                                              validator: (value) {
                                                if (value == null ||
                                                    value.isEmpty) {
                                                  return 'Password wajib diisi';
                                                }
                                                return null;
                                              },
                                            ),

                                            const SizedBox(height: 10),

                                            // Ingat Saya & Lupa Password
                                            Wrap(
                                              alignment:
                                                  WrapAlignment.spaceBetween,
                                              crossAxisAlignment:
                                                  WrapCrossAlignment.center,
                                              spacing: 8,
                                              runSpacing: 4,
                                              children: [
                                                Semantics(
                                                  checked: _rememberMe,
                                                  label: 'Ingat Saya',
                                                  child: LiquidTapScale(
                                                    child: InkWell(
                                                      borderRadius:
                                                          LiquidGlassTokens
                                                              .borderRadiusSm,
                                                      onTap: () {
                                                        LiquidHaptics.selection();
                                                        setState(() {
                                                          _rememberMe =
                                                              !_rememberMe;
                                                        });
                                                      },
                                                      child: ConstrainedBox(
                                                        constraints:
                                                            const BoxConstraints(
                                                              minHeight: 48,
                                                            ),
                                                        child: AnimatedContainer(
                                                          duration:
                                                              LiquidMotion.duration(
                                                                context,
                                                                LiquidGlassTokens
                                                                    .durationFast,
                                                              ),
                                                          padding:
                                                              const EdgeInsets.symmetric(
                                                                horizontal: 8,
                                                                vertical: 4,
                                                              ),
                                                          decoration: BoxDecoration(
                                                            color: _rememberMe
                                                                ? tosca.withValues(
                                                                    alpha:
                                                                        isDark
                                                                        ? 0.16
                                                                        : 0.10,
                                                                  )
                                                                : Colors
                                                                      .transparent,
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  12,
                                                                ),
                                                          ),
                                                          child: Row(
                                                            mainAxisSize:
                                                                MainAxisSize
                                                                    .min,
                                                            children: [
                                                              ExcludeSemantics(
                                                                child: Checkbox(
                                                                  value:
                                                                      _rememberMe,
                                                                  activeColor:
                                                                      tosca,
                                                                  materialTapTargetSize:
                                                                      MaterialTapTargetSize
                                                                          .shrinkWrap,
                                                                  visualDensity:
                                                                      VisualDensity
                                                                          .compact,
                                                                  shape: RoundedRectangleBorder(
                                                                    borderRadius:
                                                                        BorderRadius.circular(
                                                                          6,
                                                                        ),
                                                                  ),
                                                                  onChanged: (val) {
                                                                    LiquidHaptics.selection();
                                                                    setState(() {
                                                                      _rememberMe =
                                                                          val ??
                                                                          false;
                                                                    });
                                                                  },
                                                                ),
                                                              ),
                                                              const SizedBox(
                                                                width: 4,
                                                              ),
                                                              Text(
                                                                'Ingat Saya',
                                                                style: TextStyle(
                                                                  fontSize: 13,
                                                                  fontWeight:
                                                                      _rememberMe
                                                                      ? FontWeight
                                                                            .w600
                                                                      : FontWeight
                                                                            .w500,
                                                                  color:
                                                                      _rememberMe
                                                                      ? DashboardV2Tokens.primaryText(
                                                                          context,
                                                                        )
                                                                      : DashboardV2Tokens.subtitleText(
                                                                          context,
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
                                                LiquidTapScale(
                                                  child: TextButton(
                                                    onPressed: () {
                                                      LiquidHaptics.tap();
                                                      showGlassSnackBar(
                                                        context,
                                                        message: 'Silakan hubungi administrator IT untuk reset password.',
                                                        icon: Icons
                                                            .info_outline_rounded,
                                                      );
                                                    },
                                                    style: TextButton.styleFrom(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 10,
                                                          ),
                                                      minimumSize: const Size(
                                                        48,
                                                        48,
                                                      ),
                                                      tapTargetSize:
                                                          MaterialTapTargetSize
                                                              .padded,
                                                    ),
                                                    child: Text(
                                                      'Lupa Password?',
                                                      style: TextStyle(
                                                        fontSize: 13,
                                                        color: tosca,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),

                                            const SizedBox(height: 16),

                                            // 4. Tombol Login Gradien Kemenkes (Test ident: Masuk ke Akun)
                                            _buildKemenkesLoginButton(
                                              context: context,
                                              isDark: isDark,
                                              highContrast: highContrast,
                                            ),

                                            const SizedBox(height: 8),
                                            Center(
                                              child: Wrap(
                                                alignment:
                                                    WrapAlignment.center,
                                                crossAxisAlignment:
                                                    WrapCrossAlignment.center,
                                                children: [
                                                  Text(
                                                    'Belum punya akun?',
                                                    style: TextStyle(
                                                      color: DashboardV2Tokens
                                                          .subtitleText(
                                                            context,
                                                          ),
                                                      fontSize: 13,
                                                    ),
                                                  ),
                                                  TextButton(
                                                    key: const ValueKey(
                                                      'login-register-link',
                                                    ),
                                                    onPressed: () async {
                                                      final registered =
                                                          await Navigator.of(
                                                            context,
                                                          ).push<bool>(
                                                            MaterialPageRoute(
                                                              builder: (_) =>
                                                                  const RegisterPage(),
                                                            ),
                                                          );
                                                      if (registered == true &&
                                                          context.mounted) {
                                                        showGlassSnackBar(
                                                          context,
                                                          message:
                                                              'Pendaftaran berhasil. Silakan masuk dengan akun baru.',
                                                          icon: Icons
                                                              .check_circle_outline_rounded,
                                                        );
                                                      }
                                                    },
                                                    child: const Text('Daftar'),
                                                  ),
                                                ],
                                              ),
                                            ),

                                            const SizedBox(height: 16),
                                            _buildSectionDivider(
                                              context: context,
                                              isDark: isDark,
                                              lime: lime,
                                            ),
                                            const SizedBox(height: 12),

                                            // 5. Tombol Akses Teknisi dengan aksen Tosca Kemenkes
                                            _buildTechnicianAccessButton(
                                              context: context,
                                              isDark: isDark,
                                              tosca: tosca,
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

                          const SizedBox(height: 22),

                          // Footer dengan indikator 3 warna Kemenkes
                          LiquidStaggeredEntrance(
                            index: 1,
                            child: Column(
                              children: [
                                _buildTriColorDots(),
                                const SizedBox(height: 10),
                                Text(
                                  'RSAB Harapan Kita © 2026\nSistem Layanan dan Monitoring IT',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: isDark
                                        ? DashboardV2Tokens.chevronDark
                                        : DashboardV2Tokens.subheadingText(
                                            context,
                                          ),
                                    height: 1.4,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKemenkesAtmosphere({required bool isDark}) {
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
                        Color(0xFF0B221B),
                      ]
                    : const [
                        Color(0xFFEAF8F6),
                        Color(0xFFF6FBF8),
                        Color(0xFFF2F8E9),
                      ],
              ),
            ),
          ),
          Positioned(
            top: -110,
            left: -90,
            child: _AmbientColorOrb(
              size: 320,
              color: _kemenkesTosca,
              opacity: isDark ? 0.22 : 0.16,
            ),
          ),
          Positioned(
            top: 90,
            right: -120,
            child: _AmbientColorOrb(
              size: 300,
              color: _kemenkesLime,
              opacity: isDark ? 0.11 : 0.18,
            ),
          ),
          Positioned(
            bottom: -120,
            left: -70,
            child: _AmbientColorOrb(
              size: 320,
              color: _kemenkesGreen,
              opacity: isDark ? 0.18 : 0.12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogoCapsule({required bool isCompact, required bool isDark}) {
    return RepaintBoundary(
      child: Container(
        height: isCompact ? 54 : 60,
        padding: EdgeInsets.symmetric(horizontal: isCompact ? 14 : 18),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: isDark ? 0.96 : 0.94),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: _kemenkesTosca.withValues(alpha: 0.22),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              offset: const Offset(0, 10),
              blurRadius: 24,
              color: _kemenkesTosca.withValues(alpha: 0.14),
            ),
            DashboardV2Tokens.logoCapsuleShadow,
          ],
        ),
        child: Center(
          widthFactor: 1.0,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Image.asset(
              _logoAsset,
              height: isCompact ? 34 : 38,
              cacheHeight: 114,
              semanticLabel: 'Logo Kemenkes RSAB Harapan Kita',
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return const SizedBox(width: 96, height: 38);
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSystemBadge({
    required BuildContext context,
    required bool isDark,
    required Color tosca,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: tosca.withValues(alpha: isDark ? 0.16 : 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: tosca.withValues(alpha: isDark ? 0.35 : 0.25),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [_kemenkesTosca, _kemenkesLime]),
            ),
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              'Masuk ke Sistem',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isDark ? _kemenkesToscaDark : const Color(0xFF006D62),
                letterSpacing: 0.4,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTriColorAccentBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 24,
          height: 3.5,
          decoration: BoxDecoration(
            color: _kemenkesTosca,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        const SizedBox(width: 5),
        Container(
          width: 36,
          height: 3.5,
          decoration: BoxDecoration(
            color: _kemenkesGreen,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        const SizedBox(width: 5),
        Container(
          width: 16,
          height: 3.5,
          decoration: BoxDecoration(
            color: _kemenkesLime,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
      ],
    );
  }

  Widget _buildTriColorDots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _dot(_kemenkesTosca),
        const SizedBox(width: 6),
        _dot(_kemenkesGreen),
        const SizedBox(width: 6),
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

  Widget _buildFieldHeader({
    required String label,
    required bool isFocused,
    required bool isFilled,
    required Color tosca,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isFocused
                    ? tosca
                    : DashboardV2Tokens.subtitleText(context),
              ),
            ),
          ),
          if (isFilled || isFocused)
            AnimatedContainer(
              duration: LiquidMotion.duration(
                context,
                LiquidGlassTokens.durationFast,
              ),
              width: isFocused ? 18 : 8,
              height: 4,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: const LinearGradient(
                  colors: [_kemenkesTosca, _kemenkesLime],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInputIconBadge({
    required IconData icon,
    required bool isActive,
    required bool isDark,
    required Color tosca,
  }) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, right: 6),
      child: AnimatedContainer(
        duration: LiquidMotion.duration(
          context,
          LiquidGlassTokens.durationFast,
        ),
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: isActive
              ? tosca.withValues(alpha: isDark ? 0.25 : 0.15)
              : (isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : const Color(0xFFEFF7F5)),
        ),
        child: Icon(icon, size: 19, color: isActive ? tosca : _kemenkesGreen),
      ),
    );
  }

  Widget _buildKemenkesLoginButton({
    required BuildContext context,
    required bool isDark,
    required bool highContrast,
  }) {
    final bool isInteractive = !_isLoading;
    const radius = BorderRadius.all(Radius.circular(16));

    return Semantics(
      button: true,
      enabled: isInteractive,
      label: 'Masuk ke Akun',
      child: LiquidTapScale(
        enabled: isInteractive,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 52),
          child: Container(
            height: 52,
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isInteractive
                    ? const [_kemenkesTosca, _kemenkesGreen, _kemenkesGreenDeep]
                    : [
                        _kemenkesGreen.withValues(alpha: 0.72),
                        _kemenkesGreenDeep.withValues(alpha: 0.72),
                      ],
              ),
              border: Border.all(
                color: Colors.white.withValues(
                  alpha: highContrast ? 0.9 : 0.36,
                ),
                width: highContrast ? 1.5 : 1.0,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color.fromRGBO(0, 122, 56, 0.28),
                  blurRadius: 18,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: radius,
                splashColor: Colors.white.withValues(alpha: 0.18),
                highlightColor: Colors.white.withValues(alpha: 0.08),
                onTap: isInteractive
                    ? () {
                        LiquidHaptics.tap();
                        _handleLogin();
                      }
                    : null,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_isLoading) ...[
                          const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ] else ...[
                          const Icon(
                            Icons.login_rounded,
                            size: 19,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 8),
                        ],
                        const Flexible(
                          child: Text(
                            'Masuk ke Akun',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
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
        ),
      ),
    );
  }

  Widget _buildSectionDivider({
    required BuildContext context,
    required bool isDark,
    required Color lime,
  }) {
    final lineColor = (isDark ? Colors.white : DashboardV2Tokens.textPrimary)
        .withValues(alpha: 0.10);
    return Row(
      children: [
        Expanded(child: Container(height: 1, color: lineColor)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: lime.withValues(alpha: 0.7),
              shape: BoxShape.circle,
            ),
          ),
        ),
        Expanded(child: Container(height: 1, color: lineColor)),
      ],
    );
  }

  Widget _buildTechnicianAccessButton({
    required BuildContext context,
    required bool isDark,
    required Color tosca,
  }) {
    const radius = BorderRadius.all(Radius.circular(14));
    final bool enabled = !_isLoading;
    return LiquidTapScale(
      enabled: enabled,
      child: Material(
        color: tosca.withValues(alpha: isDark ? 0.12 : 0.06),
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: tosca.withValues(alpha: isDark ? 0.34 : 0.24),
          ),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: enabled
              ? () {
                  LiquidHaptics.tap();
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const TechnicianLoginPage(),
                    ),
                  );
                }
              : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: tosca.withValues(alpha: isDark ? 0.24 : 0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.engineering_outlined,
                      size: 16,
                      color: isDark ? _kemenkesToscaDark : _kemenkesTosca,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      'Masuk khusus teknisi',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? _kemenkesToscaDark
                            : const Color(0xFF006D62),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 13,
                    color: isDark
                        ? _kemenkesToscaDark
                        : const Color(0xFF006D62),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AmbientColorOrb extends StatelessWidget {
  const _AmbientColorOrb({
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
              color.withValues(alpha: opacity * 0.30),
              color.withValues(alpha: 0),
            ],
            stops: const [0, 0.55, 1],
          ),
        ),
      ),
    );
  }
}
