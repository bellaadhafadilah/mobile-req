import 'package:flutter/material.dart';

import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/shell/glass_app_bar.dart';
import 'package:req_rsab/core/ui/shell/glass_scaffold.dart';
import 'package:req_rsab/services/api_service.dart';

typedef PelaporProfilePageLoader = Future<PelaporProfile> Function();
typedef PelaporProfilePageUpdater = Future<void> Function({
  required String name,
  required String jenisPelapor,
  required String unitKerja,
  required String ruangan,
  required String noTelepon,
  String? extension,
});

class PelaporProfilePage extends StatefulWidget {
  const PelaporProfilePage({
    super.key,
    this.profileLoader,
    this.profileUpdater,
  });

  final PelaporProfilePageLoader? profileLoader;
  final PelaporProfilePageUpdater? profileUpdater;

  @override
  State<PelaporProfilePage> createState() => _PelaporProfilePageState();
}

class _PelaporProfilePageState extends State<PelaporProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _unitController = TextEditingController();
  final _roomController = TextEditingController();
  final _phoneController = TextEditingController();
  final _extensionController = TextEditingController();

  String? _username;
  String? _email;
  String? _jenisPelapor;
  String? _jenisError;
  String? _loadError;
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _unitController.dispose();
    _roomController.dispose();
    _phoneController.dispose();
    _extensionController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final profile =
          await (widget.profileLoader?.call() ??
              ApiService.instance.getProfile());
      if (!mounted) return;
      setState(() {
        _nameController.text = profile.name;
        _unitController.text = profile.unitKerja;
        _roomController.text = profile.ruangan;
        _phoneController.text = profile.noTelepon;
        _extensionController.text = profile.extension;
        _username = profile.username;
        _email = profile.email;
        _jenisPelapor = profile.jenisPelapor;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _loadError = error.message);
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() => _loadError = error.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveProfile() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    if (_jenisPelapor == null) {
      setState(() => _jenisError = 'Pilih jenis pelapor');
      return;
    }
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
      _jenisError = null;
    });
    try {
      final updater = widget.profileUpdater;
      if (updater != null) {
        await updater(
          name: _nameController.text.trim(),
          jenisPelapor: _jenisPelapor!,
          unitKerja: _unitController.text.trim(),
          ruangan: _roomController.text.trim(),
          noTelepon: _phoneController.text.trim(),
          extension: _extensionController.text.trim(),
        );
      } else {
        await ApiService.instance.updateProfile(
          name: _nameController.text.trim(),
          jenisPelapor: _jenisPelapor!,
          unitKerja: _unitController.text.trim(),
          ruangan: _roomController.text.trim(),
          noTelepon: _phoneController.text.trim(),
          extension: _extensionController.text.trim(),
        );
      }
      if (!mounted) return;
      showGlassSnackBar(
        context,
        message: 'Profil berhasil diperbarui.',
        icon: Icons.check_circle_outline_rounded,
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      final fieldErrors = error.fieldErrors.entries
          .expand(
            (entry) => entry.value.map((message) => '${entry.key}: $message'),
          )
          .toList();
      showGlassSnackBar(
        context,
        message: fieldErrors.isNotEmpty
            ? fieldErrors.join('\n')
            : error.message,
        icon: Icons.error_outline_rounded,
      );
    } on FormatException catch (error) {
      if (!mounted) return;
      showGlassSnackBar(
        context,
        message: error.message,
        icon: Icons.error_outline_rounded,
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GlassScaffold(
      appBar: const GlassAppBar(title: Text('Profil Pelapor')),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 380;
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                compact ? 14 : 20,
                16,
                compact ? 14 : 20,
                28,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: _buildContent(context),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 80),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_loadError != null) {
      return GlassCard(
        borderRadius: BorderRadius.circular(24),
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 38,
              color: Color(0xFFB91C1C),
            ),
            const SizedBox(height: 12),
            Text(
              'Profil gagal dimuat',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              _loadError!,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: DashboardV2Tokens.subtitleText(context),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 18),
            GlassButton(
              onPressed: _loadProfile,
              label: 'Coba Lagi',
              icon: Icons.refresh_rounded,
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassCard(
          borderRadius: BorderRadius.circular(24),
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: const Color(0xFF007A38).withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFF007A38).withValues(alpha: 0.18),
                  ),
                ),
                child: const Icon(
                  Icons.person_rounded,
                  color: Color(0xFF007A38),
                  size: 30,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _nameController.text.isEmpty
                          ? 'Pelapor'
                          : _nameController.text,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    if ((_username ?? '').isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        '@$_username',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: DashboardV2Tokens.subtitleText(context),
                          fontSize: 12,
                        ),
                      ),
                    ],
                    if ((_email ?? '').isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        _email!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: DashboardV2Tokens.subtitleText(context),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GlassCard(
          borderRadius: BorderRadius.circular(24),
          padding: EdgeInsets.all(
            MediaQuery.sizeOf(context).width < 380 ? 16 : 22,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Informasi Akun',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  'Ubah data yang diperlukan, lalu tekan Simpan Profil.',
                  style: TextStyle(
                    color: DashboardV2Tokens.subtitleText(context),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 14),
                _field(
                  label: 'Nama lengkap',
                  fieldKey: const ValueKey('profile-name-field'),
                  controller: _nameController,
                  icon: Icons.badge_outlined,
                  capitalization: TextCapitalization.words,
                  validator: _required('Nama lengkap'),
                ),
                const SizedBox(height: 6),
                Text(
                  'Jenis pelapor',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                GlassDropdownField<String>(
                  value: _jenisPelapor,
                  items: const ['internal', 'external'],
                  hintText: 'Pilih jenis pelapor',
                  prefixIcon: Icons.groups_outlined,
                  itemLabel: (value) =>
                      value == 'internal' ? 'Internal' : 'Eksternal',
                  onChanged: (value) {
                    setState(() {
                      _jenisPelapor = value;
                      _jenisError = null;
                    });
                  },
                ),
                if (_jenisError != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _jenisError!,
                    style: const TextStyle(
                      color: Color(0xFFB91C1C),
                      fontSize: 12,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                _field(
                  label: 'Unit kerja',
                  fieldKey: const ValueKey('profile-unit-field'),
                  controller: _unitController,
                  icon: Icons.apartment_rounded,
                  capitalization: TextCapitalization.words,
                  validator: _required('Unit kerja'),
                ),
                _field(
                  label: 'Ruangan',
                  fieldKey: const ValueKey('profile-room-field'),
                  controller: _roomController,
                  icon: Icons.meeting_room_outlined,
                  capitalization: TextCapitalization.words,
                  validator: _required('Ruangan'),
                ),
                _field(
                  label: 'Nomor telepon',
                  fieldKey: const ValueKey('profile-phone-field'),
                  controller: _phoneController,
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  validator: _required('Nomor telepon'),
                ),
                _field(
                  label: 'Extension (opsional)',
                  fieldKey: const ValueKey('profile-extension-field'),
                  controller: _extensionController,
                  icon: Icons.call_outlined,
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 8),
                GlassButton(
                  onPressed: _isSaving ? null : _saveProfile,
                  label: 'Simpan Profil',
                  icon: Icons.save_outlined,
                  isLoading: _isSaving,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _field({
    required String label,
    required Key fieldKey,
    required TextEditingController controller,
    required IconData icon,
    FormFieldValidator<String>? validator,
    TextInputType? keyboardType,
    TextCapitalization capitalization = TextCapitalization.none,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GlassTextFormField(
        key: fieldKey,
        controller: controller,
        keyboardType: keyboardType,
        textCapitalization: capitalization,
        textInputAction: TextInputAction.next,
        autocorrect: false,
        validator: validator,
        decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
      ),
    );
  }

  FormFieldValidator<String> _required(String label) => (value) {
    if (value == null || value.trim().isEmpty) return '$label wajib diisi';
    return null;
  };
}
