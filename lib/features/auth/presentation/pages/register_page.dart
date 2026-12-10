import 'package:flutter/material.dart';

import 'package:req_rsab/core/network/api_client.dart';
import 'package:req_rsab/core/ui/background/login_backdrop.dart';
import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/glass/liquid_glass_surface.dart';
import 'package:req_rsab/services/api_service.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _unitController = TextEditingController();
  final _roomController = TextEditingController();
  final _phoneController = TextEditingController();
  final _extensionController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  String _jenisPelapor = 'Internal';
  bool _isSubmitting = false;
  bool _obscurePassword = true;
  bool _obscureConfirmation = true;

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _unitController.dispose();
    _roomController.dispose();
    _phoneController.dispose();
    _extensionController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    try {
      await ApiService.instance.register(
        name: _nameController.text.trim(),
        username: _usernameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        jenisPelapor: _jenisPelapor == 'Internal' ? 'internal' : 'external',
        unitKerja: _unitController.text.trim(),
        ruangan: _roomController.text.trim(),
        noTelepon: _phoneController.text.trim(),
        extension: _extensionController.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      final fieldErrors = error.fieldErrors.values
          .expand((messages) => messages)
          .toList();
      showGlassSnackBar(
        context,
        message: fieldErrors.isNotEmpty ? fieldErrors.first : error.message,
        icon: Icons.error_outline_rounded,
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 720;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: LoginBackdrop(
        child: SafeArea(
          child: Stack(
            children: [
              Align(
                alignment: Alignment.topLeft,
                child: IconButton(
                  tooltip: 'Kembali ke login',
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
              ),
              SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 64,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: isWide ? 560 : 480),
                    child: GlassCard(
                      quality: GlassQuality.standard,
                      borderRadius: BorderRadius.circular(24),
                      padding: const EdgeInsets.all(24),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.person_add_alt_1_rounded,
                              size: 38,
                              color: Color(0xFF007A38),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Daftar Akun Unit',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Isi data pelapor untuk membuat akun.',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            const SizedBox(height: 24),
                            _field(
                              label: 'Nama lengkap',
                              controller: _nameController,
                              icon: Icons.badge_outlined,
                              capitalization: TextCapitalization.words,
                              validator: _required('Nama lengkap'),
                            ),
                            _field(
                              label: 'Username',
                              controller: _usernameController,
                              icon: Icons.person_outline_rounded,
                              validator: _required('Username'),
                            ),
                            _field(
                              label: 'Email',
                              controller: _emailController,
                              icon: Icons.email_outlined,
                              keyboardType: TextInputType.emailAddress,
                              validator: (value) {
                                final email = value?.trim() ?? '';
                                if (email.isEmpty) return 'Email wajib diisi';
                                if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                    .hasMatch(email)) {
                                  return 'Format email tidak valid';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'Jenis pelapor',
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                            const SizedBox(height: 8),
                            GlassDropdownField<String>(
                              value: _jenisPelapor,
                              items: const ['Internal', 'Eksternal'],
                              prefixIcon: Icons.groups_outlined,
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _jenisPelapor = value);
                                }
                              },
                            ),
                            _field(
                              label: 'Unit kerja',
                              controller: _unitController,
                              icon: Icons.apartment_rounded,
                              capitalization: TextCapitalization.words,
                              validator: _required('Unit kerja'),
                            ),
                            _field(
                              label: 'Ruangan',
                              controller: _roomController,
                              icon: Icons.meeting_room_outlined,
                              capitalization: TextCapitalization.words,
                              validator: _required('Ruangan'),
                            ),
                            _field(
                              label: 'Nomor telepon',
                              controller: _phoneController,
                              icon: Icons.phone_outlined,
                              keyboardType: TextInputType.phone,
                              validator: _required('Nomor telepon'),
                            ),
                            _field(
                              label: 'Extension (opsional)',
                              controller: _extensionController,
                              icon: Icons.call_outlined,
                              keyboardType: TextInputType.phone,
                            ),
                            _field(
                              label: 'Password',
                              controller: _passwordController,
                              icon: Icons.lock_outline_rounded,
                              obscureText: _obscurePassword,
                              suffixIcon: IconButton(
                                tooltip: _obscurePassword
                                    ? 'Tampilkan password'
                                    : 'Sembunyikan password',
                                onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword,
                                ),
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                ),
                              ),
                              validator: _required('Password'),
                            ),
                            _field(
                              label: 'Konfirmasi password',
                              controller: _confirmPasswordController,
                              icon: Icons.lock_reset_rounded,
                              obscureText: _obscureConfirmation,
                              suffixIcon: IconButton(
                                tooltip: _obscureConfirmation
                                    ? 'Tampilkan password'
                                    : 'Sembunyikan password',
                                onPressed: () => setState(
                                  () => _obscureConfirmation =
                                      !_obscureConfirmation,
                                ),
                                icon: Icon(
                                  _obscureConfirmation
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Konfirmasi password wajib diisi';
                                }
                                if (value != _passwordController.text) {
                                  return 'Konfirmasi password tidak cocok';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 20),
                            GlassButton(
                              onPressed: _isSubmitting ? null : _submit,
                              label: 'Daftar',
                              icon: Icons.person_add_alt_1_rounded,
                              isLoading: _isSubmitting,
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
      ),
    );
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    FormFieldValidator<String>? validator,
    TextInputType? keyboardType,
    TextCapitalization capitalization = TextCapitalization.none,
    bool obscureText = false,
    Widget? suffixIcon,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GlassTextFormField(
        controller: controller,
        keyboardType: keyboardType,
        textCapitalization: capitalization,
        obscureText: obscureText,
        autocorrect: false,
        enableSuggestions: !obscureText,
        validator: validator,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          suffixIcon: suffixIcon,
        ),
      ),
    );
  }

  FormFieldValidator<String> _required(String label) => (value) {
    if (value == null || value.trim().isEmpty) return '$label wajib diisi';
    return null;
  };
}
