import 'package:flutter/material.dart';

import 'package:req_rsab/core/ui/background/login_backdrop.dart';
import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/glass/liquid_glass_surface.dart';
import 'package:req_rsab/core/ui/tokens/liquid_glass_tokens.dart';
import 'package:req_rsab/features/technician/presentation/pages/technician_dashboard_page.dart';
import 'package:req_rsab/services/api_service.dart';

class TechnicianLoginPage extends StatefulWidget {
  const TechnicianLoginPage({super.key});

  @override
  State<TechnicianLoginPage> createState() => _TechnicianLoginPageState();
}

class _TechnicianLoginPageState extends State<TechnicianLoginPage> {
  // Palet Standar Kemenkes RI (Hijau Kemenkes, Tosca/Turquoise, Lime)
  static const Color _kemenkesGreen = Color(0xFF007A38);
  static const Color _kemenkesGreenDeep = Color(0xFF005C2B);
  static const Color _kemenkesTosca = Color(0xFF009B8D);
  static const Color _kemenkesToscaDark = Color(0xFF2DD4BF);
  static const Color _kemenkesLime = Color(0xFFA8CF38);

  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final FocusNode _usernameFocusNode = FocusNode();
  final FocusNode _passwordFocusNode = FocusNode();

  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _usernameFocused = false;
  bool _passwordFocused = false;
  bool _hasUsernameText = false;

  @override
  void initState() {
    super.initState();
    _usernameFocusNode.addListener(_onFocusChanged);
    _passwordFocusNode.addListener(_onFocusChanged);
    _usernameController.addListener(_onUsernameTextChanged);
  }

  void _onFocusChanged() {
    if (!mounted) return;
    setState(() {
      _usernameFocused = _usernameFocusNode.hasFocus;
      _passwordFocused = _passwordFocusNode.hasFocus;
    });
  }

  void _onUsernameTextChanged() {
    final hasText = _usernameController.text.isNotEmpty;
    if (_hasUsernameText != hasText && mounted) {
      setState(() => _hasUsernameText = hasText);
    }
  }

  @override
  void dispose() {
    _usernameFocusNode.removeListener(_onFocusChanged);
    _passwordFocusNode.removeListener(_onFocusChanged);
    _usernameController.removeListener(_onUsernameTextChanged);
    _usernameFocusNode.dispose();
    _passwordFocusNode.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_isLoading || !_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    try {
      final user = await ApiService.instance.login(
        username: _usernameController.text.trim(),
        password: _passwordController.text,
      );
      if (!mounted) return;

      if (user.isTeknisi != 1) {
        setState(() => _isLoading = false);
        showGlassSnackBar(
          context,
          message: 'Akun ini tidak terdaftar sebagai teknisi.',
          backgroundColor: LiquidGlassTokens.accentRed,
          icon: Icons.error_outline_rounded,
        );
        return;
      }

      if (user.token.trim().isEmpty) {
        setState(() => _isLoading = false);
        showGlassSnackBar(
          context,
          message: 'Token login teknisi tidak diterima dari server.',
          backgroundColor: LiquidGlassTokens.accentRed,
          icon: Icons.error_outline_rounded,
        );
        return;
      }

      ApiService.instance.setAuthToken(user.token);
      setState(() => _isLoading = false);
      LiquidHaptics.confirm();
      showGlassSnackBar(
        context,
        message: 'Login teknisi berhasil. Selamat datang, ${user.name}!',
        backgroundColor: LiquidGlassTokens.accentGreenAccessible,
        icon: Icons.check_circle_rounded,
        duration: const Duration(seconds: 2),
      );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => TechnicianDashboardPage(
            technicianName: user.name.isNotEmpty ? user.name : user.username,
            technicianUsername: user.username,
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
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
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      showGlassSnackBar(
        context,
        message: 'Login teknisi gagal: $e',
        backgroundColor: LiquidGlassTokens.accentRed,
        icon: Icons.error_outline_rounded,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bool highContrast =
        MediaQuery.maybeOf(context)?.highContrast ?? false;
    final tosca = isDark ? _kemenkesToscaDark : _kemenkesTosca;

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
                  final double cardPadV = isCompact ? 20.0 : 26.0;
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
                                    // Header card bernuansa tosca-mint
                                    Container(
                                      width: double.infinity,
                                      padding: EdgeInsets.fromLTRB(
                                        cardPadH,
                                        isCompact ? 16 : 20,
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
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              _buildBackButton(
                                                context: context,
                                                isDark: isDark,
                                                tosca: tosca,
                                              ),
                                              _buildRoleChip(
                                                isDark: isDark,
                                                tosca: tosca,
                                              ),
                                            ],
                                          ),
                                          SizedBox(height: isCompact ? 12 : 16),
                                          _buildTechnicianHeroBadge(
                                            isDark: isDark,
                                            isCompact: isCompact,
                                          ),
                                          SizedBox(height: isCompact ? 14 : 16),
                                          Semantics(
                                            header: true,
                                            child: Text(
                                              'Login Teknisi',
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontSize: isCompact ? 22 : 24,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: -0.4,
                                                color:
                                                    DashboardV2Tokens.primaryText(
                                                      context,
                                                    ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            'Masuk ke dashboard pengerjaan tiket.',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                              color:
                                                  DashboardV2Tokens.subtitleText(
                                                    context,
                                                  ),
                                            ),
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
                                            _buildFieldHeader(
                                              label: 'Username',
                                              isFocused: _usernameFocused,
                                              isFilled: _hasUsernameText,
                                              tosca: tosca,
                                            ),
                                            GlassTextFormField(
                                              key: const ValueKey(
                                                'technician-demo-username',
                                              ),
                                              controller: _usernameController,
                                              focusNode: _usernameFocusNode,
                                              textInputAction:
                                                  TextInputAction.next,
                                              decoration: InputDecoration(
                                                hintText: 'Masukkan username',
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
                                                  isActive: _usernameFocused,
                                                  isDark: isDark,
                                                  tosca: tosca,
                                                ),
                                                suffixIcon: _hasUsernameText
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
                                                          _usernameController
                                                              .clear();
                                                        },
                                                      )
                                                    : null,
                                              ),
                                              validator: (value) =>
                                                  value == null ||
                                                      value.trim().isEmpty
                                                  ? 'Username wajib diisi'
                                                  : null,
                                            ),
                                            const SizedBox(height: 16),
                                            _buildFieldHeader(
                                              label: 'Password',
                                              isFocused: _passwordFocused,
                                              isFilled: false,
                                              tosca: tosca,
                                            ),
                                            GlassTextFormField(
                                              key: const ValueKey(
                                                'technician-demo-password',
                                              ),
                                              controller: _passwordController,
                                              focusNode: _passwordFocusNode,
                                              obscureText: _obscurePassword,
                                              textInputAction:
                                                  TextInputAction.done,
                                              onFieldSubmitted: (_) => _login(),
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
                                                  onPressed: () {
                                                    LiquidHaptics.selection();
                                                    setState(
                                                      () => _obscurePassword =
                                                          !_obscurePassword,
                                                    );
                                                  },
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
                                                ),
                                              ),
                                              validator: (value) =>
                                                  value == null || value.isEmpty
                                                  ? 'Password wajib diisi'
                                                  : null,
                                            ),
                                            const SizedBox(height: 20),
                                            _buildKemenkesSubmitButton(
                                              highContrast: highContrast,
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
                          const SizedBox(height: 20),
                          LiquidStaggeredEntrance(
                            index: 1,
                            child: Column(
                              children: [
                                _buildTriColorDots(),
                                const SizedBox(height: 8),
                                Text(
                                  'RSAB Harapan Kita © 2026',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: isDark
                                        ? DashboardV2Tokens.chevronDark
                                        : DashboardV2Tokens.subheadingText(
                                            context,
                                          ),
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

  Widget _buildBackButton({
    required BuildContext context,
    required bool isDark,
    required Color tosca,
  }) {
    return LiquidTapScale(
      child: Tooltip(
        message: 'Kembali',
        child: Material(
          color: tosca.withValues(alpha: isDark ? 0.16 : 0.09),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: tosca.withValues(alpha: isDark ? 0.30 : 0.20),
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              LiquidHaptics.tap();
              Navigator.of(context).pop();
            },
            child: SizedBox(
              width: 48,
              height: 48,
              child: Icon(
                Icons.arrow_back_rounded,
                size: 20,
                color: isDark ? _kemenkesToscaDark : const Color(0xFF006D62),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRoleChip({required bool isDark, required Color tosca}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: tosca.withValues(alpha: isDark ? 0.16 : 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: tosca.withValues(alpha: isDark ? 0.35 : 0.24),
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
          Text(
            'Portal Teknisi IT',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: isDark ? _kemenkesToscaDark : const Color(0xFF006D62),
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTechnicianHeroBadge({
    required bool isDark,
    required bool isCompact,
  }) {
    final double outerSize = isCompact ? 68 : 76;
    final double iconSize = isCompact ? 34 : 38;
    return Container(
      width: outerSize,
      height: outerSize,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _kemenkesTosca.withValues(alpha: isDark ? 0.35 : 0.25),
            _kemenkesLime.withValues(alpha: isDark ? 0.25 : 0.30),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: _kemenkesTosca.withValues(alpha: 0.22),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Container(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_kemenkesTosca, _kemenkesGreen, _kemenkesGreenDeep],
          ),
        ),
        child: Icon(
          Icons.engineering_rounded,
          size: iconSize,
          color: Colors.white,
        ),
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
                fontWeight: FontWeight.w700,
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

  Widget _buildKemenkesSubmitButton({required bool highContrast}) {
    const radius = BorderRadius.all(Radius.circular(16));
    return Semantics(
      key: const ValueKey('technician-login-submit'),
      button: true,
      enabled: !_isLoading,
      label: 'Masuk ke Dashboard',
      child: LiquidTapScale(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 52),
          child: Container(
            height: 52,
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_kemenkesTosca, _kemenkesGreen, _kemenkesGreenDeep],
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
                onTap: _isLoading
                    ? null
                    : () {
                        LiquidHaptics.tap();
                        _login();
                      },
                child: Center(
                  child: _isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.login_rounded,
                                size: 19,
                                color: Colors.white,
                              ),
                              SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'Login',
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
