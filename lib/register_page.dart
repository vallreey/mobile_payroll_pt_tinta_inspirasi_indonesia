import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_validators.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _nikController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  static const _blue = Color(0xFF2563EB);
  static const _navy = Color(0xFF172554);
  static const _muted = Color(0xFF64748B);
  static const _border = Color(0xFFE2E8F0);

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _registered = false;
  String? _signOutError;
  String? _registrationError;

  @override
  void dispose() {
    _nameController.dispose();
    _nikController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _registrationError = null;
    });
    try {
      final response = await Supabase.instance.client.auth.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        data: {
          'registration_source': 'mobile_employee_registration',
          'nama_lengkap': _nameController.text.trim(),
          'nik': _nikController.text.trim(),
        },
      );
      if (response.user == null) {
        throw StateError('Supabase tidak mengembalikan akun baru.');
      }

      if (response.session != null) {
        try {
          await Supabase.instance.client.auth.signOut();
        } catch (error) {
          _signOutError = error.toString();
        }
      }
      if (!mounted) return;
      setState(() => _registered = true);
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _registrationError = _registrationFailureMessage(error.message);
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _registrationError = 'Pendaftaran gagal: $error';
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _registrationFailureMessage(String message) {
    final normalized = message.toLowerCase();
    if (normalized.contains('rate limit') ||
        normalized.contains('over_email_send_rate_limit')) {
      return 'Pengiriman email verifikasi sedang dibatasi oleh Supabase. '
          'Periksa inbox dan coba login untuk memastikan akun belum dibuat. '
          'Jika belum terdaftar, tunggu sampai batas pulih atau atur SMTP '
          'khusus di Supabase Dashboard > Authentication > SMTP Settings.';
    }
    return 'Pendaftaran gagal: $message';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildBrand(),
                  const SizedBox(height: 22),
                  _registered ? _buildSuccessCard() : _buildRegisterCard(),
                  const SizedBox(height: 22),
                  const Text(
                    '© 2026 PT. Tinta Inspirasi Indonesia · v1.0',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _muted, fontSize: 11),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBrand() {
    return Column(
      children: [
        Container(
          width: 68,
          height: 68,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _border),
            boxShadow: [
              BoxShadow(
                color: _navy.withValues(alpha: 0.05),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Image.asset(
            'assets/images/logoPT.png',
            fit: BoxFit.contain,
            semanticLabel: 'Logo PT. Tinta Inspirasi Indonesia',
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'PT. TINTA INSPIRASI INDONESIA',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: _navy,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.8,
          ),
        ),
      ],
    );
  }

  Widget _buildRegisterCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: _navy.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Register',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF0F172A),
              fontSize: 23,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Selamat Datang di Perusahaan',
            textAlign: TextAlign.center,
            style: TextStyle(color: _muted, fontSize: 13),
          ),
          if (_registrationError != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: Text(
                _registrationError!,
                style: const TextStyle(
                  color: Color(0xFF991B1B),
                  fontSize: 12,
                  height: 1.45,
                ),
              ),
            ),
          ],
          const SizedBox(height: 22),
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _fieldLabel('Nama Lengkap'),
                const SizedBox(height: 6),
                TextFormField(
                  key: const Key('register-name'),
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  maxLength: 150,
                  validator: (value) {
                    final name = value?.trim() ?? '';
                    if (name.length < 2) {
                      return 'Nama lengkap wajib diisi.';
                    }
                    return null;
                  },
                  decoration: _inputDecoration(
                    hint: 'Nama Lengkap',
                    icon: Icons.person_outline,
                  ),
                ),
                const SizedBox(height: 12),
                _fieldLabel('NIK'),
                const SizedBox(height: 6),
                TextFormField(
                  key: const Key('register-nik'),
                  controller: _nikController,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  maxLength: 20,
                  validator: (value) {
                    final nik = value?.trim() ?? '';
                    if (!RegExp(r'^\d{1,20}$').hasMatch(nik)) {
                      return 'NIK harus berisi 1–20 angka.';
                    }
                    return null;
                  },
                  decoration: _inputDecoration(
                    hint: 'NIK',
                    icon: Icons.badge_outlined,
                  ),
                ),
                const SizedBox(height: 12),
                _fieldLabel('Email'),
                const SizedBox(height: 6),
                TextFormField(
                  key: const Key('register-email'),
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  validator: (value) {
                    final email = value?.trim() ?? '';
                    if (email.isEmpty) return 'Email wajib diisi.';
                    if (email.length > 150 || !isValidEmail(email)) {
                      return 'Masukkan alamat email yang valid.';
                    }
                    return null;
                  },
                  decoration: _inputDecoration(
                    hint: 'nama@domain.com',
                    icon: Icons.mail_outline,
                  ),
                ),
                const SizedBox(height: 12),
                _fieldLabel('Password'),
                const SizedBox(height: 6),
                TextFormField(
                  key: const Key('register-password'),
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.newPassword],
                  onFieldSubmitted: (_) => _register(),
                  validator: (value) {
                    if (value == null || value.length < 8) {
                      return 'Password minimal 8 karakter.';
                    }
                    return null;
                  },
                  decoration: _inputDecoration(
                    hint: 'Masukkan password',
                    icon: Icons.lock_outline,
                    suffixIcon: IconButton(
                      tooltip: _obscurePassword
                          ? 'Tampilkan password'
                          : 'Sembunyikan password',
                      onPressed: () {
                        setState(() => _obscurePassword = !_obscurePassword);
                      },
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: _muted,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 50,
                  child: FilledButton(
                    onPressed: _isLoading ? null : _register,
                    style: FilledButton.styleFrom(
                      backgroundColor: _blue,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 21,
                            height: 21,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Register',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            children: [
              const Text(
                'Sudah memiliki akun?',
                style: TextStyle(color: Color(0xFF475569), fontSize: 13),
              ),
              TextButton(
                onPressed: _isLoading ? null : () => Navigator.pop(context),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  foregroundColor: _blue,
                ),
                child: const Text(
                  'Login',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: _navy.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          const Icon(
            Icons.hourglass_top_rounded,
            color: Color(0xFFA56A07),
            size: 46,
          ),
          const SizedBox(height: 14),
          const Text(
            'Menunggu Persetujuan Admin',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _navy,
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Pendaftaran berhasil dikirim. Anda dapat masuk setelah admin '
            'menyetujui akun.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _muted, fontSize: 13, height: 1.5),
          ),
          const SizedBox(height: 8),
          const Text(
            'Jika verifikasi email aktif, silakan periksa kotak masuk Anda.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _muted, fontSize: 12),
          ),
          if (_signOutError != null) ...[
            const SizedBox(height: 12),
            Text(
              'Sesi belum dapat ditutup: $_signOutError',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFD13B3B), fontSize: 11),
            ),
          ],
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.pop(context),
              style: FilledButton.styleFrom(
                backgroundColor: _blue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text('Kembali ke Login'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fieldLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        color: Color(0xFF0F172A),
        fontSize: 13,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: _muted, size: 20),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white,
      counterText: '',
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: const TextStyle(color: _muted, fontSize: 13),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _blue, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFD13B3B)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFD13B3B), width: 1.5),
      ),
    );
  }
}
