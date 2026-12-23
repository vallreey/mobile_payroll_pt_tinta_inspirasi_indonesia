import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'profile_data.dart';
import 'security_page.dart';

typedef UploadPhotoCallback =
    Future<String> Function({
      required ProfileData original,
      required Uint8List bytes,
      required String fileName,
    });

typedef SaveProfileCallback =
    Future<ProfileSaveResult> Function({
      required ProfileData original,
      required String username,
      required String email,
      String? fullName,
      String? phone,
      String? address,
      String? gender,
      String? birthDate,
    });

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    this.initialProfile,
    this.onLoadProfile,
    this.onSaveProfile,
    this.onUploadPhoto,
    this.onUpdatePassword,
    this.onSignOut,
    this.onMenuTap,
  });

  final ProfileData? initialProfile;
  final Future<ProfileData> Function()? onLoadProfile;
  final SaveProfileCallback? onSaveProfile;
  final UploadPhotoCallback? onUploadPhoto;
  final UpdatePasswordCallback? onUpdatePassword;
  final Future<void> Function()? onSignOut;
  final VoidCallback? onMenuTap;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  static const _blue = Color(0xFF2563EB);
  static const _indigo = Color(0xFF4F46E5);
  static const _cyan = Color(0xFF0EA5E9);
  static const _navy = Color(0xFF172554);
  static const _ink = Color(0xFF0F172A);
  static const _muted = Color(0xFF64748B);
  static const _border = Color(0xFFE2E8F0);
  static const _danger = Color(0xFFD13B3B);
  static const _success = Color(0xFF12883E);

  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _birthDateController = TextEditingController();

  final _imagePicker = ImagePicker();
  ProfileData? _profile;
  String? _selectedGender;
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isUploadingPhoto = false;
  bool _isDirty = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    for (final controller in [
      _usernameController,
      _emailController,
      _fullNameController,
      _phoneController,
      _addressController,
      _birthDateController,
    ]) {
      controller.addListener(_handleFieldChanged);
    }

    if (widget.initialProfile != null) {
      _applyProfile(widget.initialProfile!);
      _isLoading = false;
    } else {
      _loadProfile();
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _fullNameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _birthDateController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final loader = widget.onLoadProfile ?? ProfileData.load;
      final data = await loader();
      if (!mounted) return;
      _applyProfile(data);
      setState(() => _isLoading = false);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _isLoading = false;
      });
    }
  }

  void _applyProfile(ProfileData data) {
    _profile = data;
    _usernameController.text = data.username;
    _emailController.text = data.email;
    _fullNameController.text = data.fullName ?? '';
    _phoneController.text = data.phone ?? '';
    _addressController.text = data.address ?? '';
    _birthDateController.text = data.birthDate ?? '';
    _selectedGender = data.gender;
    _isDirty = false;
  }

  void _handleFieldChanged() {
    final profile = _profile;
    if (profile == null) return;
    final dirty =
        _usernameController.text != profile.username ||
        _emailController.text != profile.email ||
        (profile.hasEmployeeData &&
            (_fullNameController.text != (profile.fullName ?? '') ||
                _phoneController.text != (profile.phone ?? '') ||
                _addressController.text != (profile.address ?? '') ||
                _birthDateController.text != (profile.birthDate ?? '') ||
                _selectedGender != profile.gender));
    if (dirty != _isDirty && mounted) {
      setState(() => _isDirty = dirty);
    }
  }

  void _resetChanges() {
    final profile = _profile;
    if (profile == null) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _applyProfile(profile);
    });
    _formKey.currentState?.validate();
  }

  Future<void> _saveChanges() async {
    final profile = _profile;
    if (profile == null) return;
    if (!_formKey.currentState!.validate()) return;
    if (!_isDirty) {
      FocusScope.of(context).unfocus();
      _showMessage('Tidak ada perubahan untuk disimpan.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);
    try {
      final saver = widget.onSaveProfile ?? ProfileData.saveChanges;
      final result = await saver(
        original: profile,
        username: _usernameController.text,
        email: _emailController.text,
        fullName: profile.hasEmployeeData ? _fullNameController.text : null,
        phone: profile.hasEmployeeData ? _phoneController.text : null,
        address: profile.hasEmployeeData ? _addressController.text : null,
        gender: profile.hasEmployeeData ? _selectedGender : null,
        birthDate: profile.hasEmployeeData ? _birthDateController.text : null,
      );
      if (!mounted) return;
      setState(() {
        _applyProfile(result.profile);
      });
      _showMessage(
        result.emailConfirmationPending
            ? 'Profil disimpan. Cek email baru Anda untuk konfirmasi perubahan.'
            : 'Perubahan profil berhasil disimpan.',
      );
    } catch (error) {
      if (!mounted) return;
      _showMessage('Gagal menyimpan perubahan: $error', isError: true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _pickBirthDate() async {
    final current = DateTime.tryParse(_birthDateController.text);
    final initialDate = current ?? DateTime(1998, 1, 1);
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
    );
    if (picked == null || !mounted) return;
    final formatted =
        '${picked.year.toString().padLeft(4, '0')}-'
        '${picked.month.toString().padLeft(2, '0')}-'
        '${picked.day.toString().padLeft(2, '0')}';
    _birthDateController.text = formatted;
  }

  Future<void> _pickAndUploadPhoto(ImageSource source) async {
    final profile = _profile;
    if (profile == null || _isUploadingPhoto) return;

    XFile? picked;
    try {
      picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 92,
      );
    } catch (error) {
      if (!mounted) return;
      _showMessage('Gagal membuka pemilih foto: $error', isError: true);
      return;
    }

    if (picked == null || !mounted) return;

    final bytes = await picked.readAsBytes();
    if (!mounted) return;

    final fileName = picked.name.isNotEmpty ? picked.name : picked.path;
    final dotIndex = fileName.lastIndexOf('.');
    final extension = dotIndex >= 0
        ? fileName.substring(dotIndex + 1).toLowerCase()
        : '';

    if (!ProfileData.allowedPhotoExtensions.contains(extension)) {
      _showMessage(
        'Format foto tidak didukung. Gunakan JPG, JPEG, PNG, atau WEBP.',
        isError: true,
      );
      return;
    }

    if (bytes.length > ProfileData.maxPhotoBytes) {
      _showMessage('Ukuran foto maksimal 2 MB.', isError: true);
      return;
    }

    setState(() => _isUploadingPhoto = true);
    try {
      final uploader = widget.onUploadPhoto ?? ProfileData.uploadProfilePhoto;
      final newPhotoUrl = await uploader(
        original: profile,
        bytes: bytes,
        fileName: fileName,
      );
      if (!mounted) return;
      setState(() {
        _profile = profile.copyWith(photoUrl: newPhotoUrl);
      });
      _showMessage('Foto profil berhasil diperbarui.');
    } on StorageException catch (error) {
      if (!mounted) return;
      _showMessage(
        'Gagal mengunggah foto ke bucket "${ProfileData.photoBucket}": '
        '${error.message}',
        isError: true,
      );
    } on FormatException catch (error) {
      if (!mounted) return;
      _showMessage(error.message, isError: true);
    } catch (error) {
      if (!mounted) return;
      _showMessage('Gagal mengunggah foto: $error', isError: true);
    } finally {
      if (mounted) setState(() => _isUploadingPhoto = false);
    }
  }

  void _showPhotoSheet() {
    if (_isUploadingPhoto) return;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Unggah Foto Baru',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Format JPG, JPEG, PNG, WEBP. Maksimal 2 MB. '
                  'Foto akan dipotong persegi sebelum disimpan.',
                  style: TextStyle(color: _muted, fontSize: 12, height: 1.4),
                ),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.photo_library_outlined,
                      color: _blue,
                    ),
                  ),
                  title: const Text(
                    'Pilih dari Galeri',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'JPG, JPEG, PNG, WEBP',
                    style: TextStyle(fontSize: 11, color: _muted),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _pickAndUploadPhoto(ImageSource.gallery);
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.camera_alt_outlined, color: _blue),
                  ),
                  title: const Text(
                    'Ambil Foto',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Potong otomatis persegi 1:1',
                    style: TextStyle(fontSize: 11, color: _muted),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _pickAndUploadPhoto(ImageSource.camera);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openSecurityPage() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) =>
            SecurityPage(onUpdatePassword: widget.onUpdatePassword),
      ),
    );
  }

  Future<void> _confirmSignOut() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Keluar dari Akun?',
          style: TextStyle(
            color: _ink,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: const Text(
          'Anda perlu login kembali untuk mengakses aplikasi.',
          style: TextStyle(color: _muted, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: _danger),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (shouldLogout != true) return;
    try {
      if (widget.onSignOut != null) {
        await widget.onSignOut!();
      } else {
        await Supabase.instance.client.auth.signOut();
      }
    } on AuthException catch (error) {
      if (!mounted) return;
      _showMessage('Gagal keluar: ${error.message}', isError: true);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? _danger : _navy,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: _blue));
    }

    if (_error != null || _profile == null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_outlined, color: _danger, size: 44),
              const SizedBox(height: 14),
              const Text(
                'Data profil tidak dapat dimuat',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _navy,
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _error ?? 'Terjadi kesalahan tidak diketahui.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: _muted, fontSize: 13),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: _loadProfile,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final profile = _profile!;

    return Column(
      children: [
        _buildHeader(),
        Expanded(
          child: RefreshIndicator(
            color: _blue,
            onRefresh: _loadProfile,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildProfileHeroCard(profile),
                    const SizedBox(height: 16),
                    _buildAccountInfoCard(profile),
                    if (profile.hasEmployeeData) ...[
                      const SizedBox(height: 16),
                      _buildPersonalDataCard(),
                      const SizedBox(height: 16),
                      _buildEmploymentInfoCard(profile),
                      if (_hasBankInfo(profile)) ...[
                        const SizedBox(height: 16),
                        _buildBankInfoCard(profile),
                      ],
                    ],
                    const SizedBox(height: 16),
                    _buildSecurityShortcutCard(),
                    const SizedBox(height: 18),
                    _buildFormActions(),
                    const SizedBox(height: 14),
                    _buildLogoutButton(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: _border)),
      ),
      child: Row(
        children: [
          if (widget.onMenuTap != null) ...[
            InkWell(
              onTap: widget.onMenuTap,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  border: Border.all(color: _border),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.menu, color: _navy),
              ),
            ),
            const SizedBox(width: 12),
          ],
          const Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Profil Akun',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Kelola informasi akun, data pribadi, dan kepegawaian Anda.',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: _muted, fontSize: 11),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Muat ulang profil',
            onPressed: _loadProfile,
            icon: const Icon(Icons.refresh_rounded, color: _navy),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileHeroCard(ProfileData profile) {
    return _sectionCard(
      child: Column(
        children: [
          Row(
            children: [
              Stack(
                children: [
                  Container(
                    width: 74,
                    height: 74,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFEFF6FF),
                      border: Border.all(color: _border, width: 2),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _isUploadingPhoto
                        ? const Center(
                            child: SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: _blue,
                              ),
                            ),
                          )
                        : profile.photoUrl != null
                        ? Image.network(
                            profile.photoUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                _buildAvatarFallback(profile),
                          )
                        : _buildAvatarFallback(profile),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: InkWell(
                      onTap: _showPhotoSheet,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: _blue,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(
                          Icons.camera_alt_rounded,
                          color: Colors.white,
                          size: 14,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      profile.jobTitle?.isNotEmpty == true
                          ? '${profile.jobTitle} • ${profile.roleLabel}'
                          : profile.roleLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: _muted, fontSize: 12),
                    ),
                    const SizedBox(height: 8),
                    _StatusPill(
                      label: profile.isActive ? 'Aktif' : 'Nonaktif',
                      isActive: profile.isActive,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: _border),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Foto Profil',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Format JPG, JPEG, PNG, WEBP. Maksimal 2 MB. '
                      'Foto akan dipotong persegi sebelum disimpan.',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 11,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                key: const Key('upload-photo-button'),
                onPressed: _isUploadingPhoto ? null : _showPhotoSheet,
                icon: _isUploadingPhoto
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: _blue,
                        ),
                      )
                    : const Icon(Icons.upload_rounded, size: 17),
                label: Text(_isUploadingPhoto ? 'Mengunggah...' : 'Unggah'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _blue,
                  side: const BorderSide(color: Color(0xFFBFDBFE)),
                  backgroundColor: const Color(0xFFEFF6FF),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAvatarFallback(ProfileData profile) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_cyan, _indigo],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        profile.initials,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildAccountInfoCard(ProfileData profile) {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _CardTitle(
            icon: Icons.manage_accounts_outlined,
            title: 'Informasi Akun',
            subtitle: 'Informasi login yang digunakan untuk mengakses aplikasi.',
          ),
          const SizedBox(height: 16),
          _fieldLabel('Username'),
          const SizedBox(height: 6),
          TextFormField(
            key: const Key('profile-username'),
            controller: _usernameController,
            textInputAction: TextInputAction.next,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Username wajib diisi.';
              }
              if (value.trim().length < 3) {
                return 'Username minimal 3 karakter.';
              }
              return null;
            },
            decoration: _inputDecoration(
              hint: 'Masukkan username',
              icon: Icons.alternate_email_rounded,
            ),
          ),
          const SizedBox(height: 14),
          _fieldLabel('Email'),
          const SizedBox(height: 6),
          TextFormField(
            key: const Key('profile-email'),
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Email wajib diisi.';
              }
              if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                  .hasMatch(value.trim())) {
                return 'Format email tidak valid.';
              }
              return null;
            },
            decoration: _inputDecoration(
              hint: 'nama@perusahaan.co.id',
              icon: Icons.mail_outline_rounded,
            ),
          ),
          const SizedBox(height: 14),
          _fieldLabel('Role Pengguna'),
          const SizedBox(height: 6),
          TextFormField(
            key: const Key('profile-role'),
            initialValue: profile.roleLabel,
            enabled: false,
            decoration: _inputDecoration(
              hint: '',
              icon: Icons.admin_panel_settings_outlined,
              readOnlyFill: true,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Role hanya dapat diubah oleh Super Admin melalui Manajemen Pengguna.',
            style: TextStyle(color: _muted, fontSize: 11, height: 1.35),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Text(
                'Status Akun',
                style: TextStyle(
                  color: _ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              _StatusPill(
                label: profile.isActive ? 'Aktif' : 'Nonaktif',
                isActive: profile.isActive,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPersonalDataCard() {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _CardTitle(
            icon: Icons.badge_outlined,
            title: 'Data Pribadi',
            subtitle: 'Data kontak dan identitas pribadi karyawan.',
          ),
          const SizedBox(height: 16),
          _fieldLabel('Nama Lengkap'),
          const SizedBox(height: 6),
          TextFormField(
            controller: _fullNameController,
            textInputAction: TextInputAction.next,
            decoration: _inputDecoration(
              hint: 'Masukkan nama lengkap',
              icon: Icons.person_outline_rounded,
            ),
          ),
          const SizedBox(height: 14),
          _fieldLabel('No. Telepon'),
          const SizedBox(height: 6),
          TextFormField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            decoration: _inputDecoration(
              hint: '08xxxxxxxxxx',
              icon: Icons.phone_outlined,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _fieldLabel('Jenis Kelamin'),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue:
                          (_selectedGender == 'L' || _selectedGender == 'P')
                          ? _selectedGender
                          : null,
                      decoration: _inputDecoration(hint: 'Pilih'),
                      items: const [
                        DropdownMenuItem(value: 'L', child: Text('Laki-laki')),
                        DropdownMenuItem(value: 'P', child: Text('Perempuan')),
                      ],
                      onChanged: (value) {
                        setState(() => _selectedGender = value);
                        _handleFieldChanged();
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _fieldLabel('Tanggal Lahir'),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _birthDateController,
                      readOnly: true,
                      onTap: _pickBirthDate,
                      decoration: _inputDecoration(
                        hint: 'YYYY-MM-DD',
                        suffixIcon: const Icon(
                          Icons.calendar_today_outlined,
                          size: 17,
                          color: _muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _fieldLabel('Alamat'),
          const SizedBox(height: 6),
          TextFormField(
            controller: _addressController,
            maxLines: 3,
            minLines: 2,
            decoration: _inputDecoration(hint: 'Masukkan alamat lengkap'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmploymentInfoCard(ProfileData profile) {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _CardTitle(
            icon: Icons.work_outline_rounded,
            title: 'Informasi Kepegawaian',
            subtitle: 'Data resmi dari HRD (hanya baca).',
          ),
          const SizedBox(height: 14),
          _InfoTileRow(label: 'NIK', value: profile.nik ?? '—'),
          _InfoTileRow(label: 'Jabatan', value: profile.jobTitle ?? '—'),
          _InfoTileRow(
            label: 'Departemen',
            value: profile.departmentName ?? '—',
          ),
          _InfoTileRow(
            label: 'Status Kepegawaian',
            value: profile.employmentStatusLabel,
          ),
          _InfoTileRow(label: 'Tanggal Masuk', value: profile.joinDate ?? '—'),
          _InfoTileRow(
            label: 'Sisa Cuti Tahunan',
            value: profile.annualLeaveQuota != null
                ? '${profile.leaveBalance ?? 0} / ${profile.annualLeaveQuota} hari'
                : '${profile.leaveBalance ?? 0} hari',
            showDivider: false,
          ),
        ],
      ),
    );
  }

  Widget _buildBankInfoCard(ProfileData profile) {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _CardTitle(
            icon: Icons.account_balance_outlined,
            title: 'Rekening Penggajian',
            subtitle: 'Tujuan transfer gaji karyawan.',
          ),
          const SizedBox(height: 14),
          _InfoTileRow(label: 'Bank', value: profile.bankName ?? '—'),
          _InfoTileRow(
            label: 'No. Rekening',
            value: profile.bankAccountNumber ?? '—',
          ),
          _InfoTileRow(
            label: 'Nama Pemilik',
            value: profile.bankAccountHolder ?? '—',
            showDivider: false,
          ),
        ],
      ),
    );
  }

  Widget _buildSecurityShortcutCard() {
    return _sectionCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        key: const Key('open-security-page'),
        onTap: _openSecurityPage,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.shield_outlined, color: _blue),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Keamanan Akun',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Ubah password dan kelola keamanan login Anda.',
                      style: TextStyle(color: _muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: _muted),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFormActions() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            key: const Key('profile-cancel'),
            onPressed: (_isSaving || !_isDirty) ? null : _resetChanges,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
              foregroundColor: _ink,
              side: const BorderSide(color: _border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Batal',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: SizedBox(
            height: 50,
            child: FilledButton(
              key: const Key('profile-save'),
              onPressed: _isSaving ? null : _saveChanges,
              style: FilledButton.styleFrom(
                backgroundColor: _blue,
                foregroundColor: Colors.white,
                disabledBackgroundColor: _blue.withValues(alpha: 0.7),
                disabledForegroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isSaving
                  ? const SizedBox(
                      width: 21,
                      height: 21,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_rounded, size: 18),
                        SizedBox(width: 6),
                        Text(
                          'Simpan Perubahan',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLogoutButton() {
    return OutlinedButton.icon(
      onPressed: _confirmSignOut,
      icon: const Icon(Icons.logout_rounded, size: 18),
      label: const Text(
        'Keluar dari Akun',
        style: TextStyle(fontWeight: FontWeight.w600),
      ),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        foregroundColor: _danger,
        side: const BorderSide(color: Color(0xFFFECACA)),
        backgroundColor: const Color(0xFFFEF2F2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  bool _hasBankInfo(ProfileData profile) {
    return (profile.bankName?.isNotEmpty ?? false) ||
        (profile.bankAccountNumber?.isNotEmpty ?? false) ||
        (profile.bankAccountHolder?.isNotEmpty ?? false);
  }

  Widget _sectionCard({required Widget child, EdgeInsets? padding}) {
    return Container(
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: _navy.withValues(alpha: 0.035),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _fieldLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        color: _ink,
        fontSize: 12,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    IconData? icon,
    Widget? suffixIcon,
    bool readOnlyFill = false,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: _muted, fontSize: 13),
      prefixIcon: icon != null ? Icon(icon, color: _muted, size: 19) : null,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: readOnlyFill ? const Color(0xFFF1F5F9) : Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _border),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _blue, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _danger, width: 1.5),
      ),
    );
  }
}

class _CardTitle extends StatelessWidget {
  const _CardTitle({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: _ProfilePageState._blue, size: 18),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: _ProfilePageState._ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                subtitle,
                style: const TextStyle(
                  color: _ProfilePageState._muted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.isActive});

  final String label;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final fg = isActive
        ? _ProfilePageState._success
        : _ProfilePageState._danger;
    final bg = isActive ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _InfoTileRow extends StatelessWidget {
  const _InfoTileRow({
    required this.label,
    required this.value,
    this.showDivider = true,
  });

  final String label;
  final String value;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: Text(
                  label,
                  style: const TextStyle(
                    color: _ProfilePageState._muted,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 3,
                child: Text(
                  value,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: _ProfilePageState._ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (showDivider)
          const Divider(height: 1, color: _ProfilePageState._border),
      ],
    );
  }
}
