import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/app_colors.dart';
import '../services/payroll_service.dart';
import '../widgets/app_text_field.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/google_button.dart';
import '../widgets/gradient_button.dart';
import 'home/main_shell.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _nik = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _nama.dispose();
    _nik.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  String? _wajib(String? v, String nama) =>
      (v == null || v.trim().isEmpty) ? '$nama wajib diisi' : null;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      final response = await PayrollService.signUp(
        name: _nama.text.trim(),
        nik: _nik.text.trim(),
        email: _email.text.trim(),
        password: _password.text,
      );
      if (!mounted) return;
      if (response.session != null) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const MainShell()),
          (_) => false,
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cek email untuk mengonfirmasi akun Anda.'),
          ),
        );
        Navigator.pop(context);
      }
    } on AuthException catch (error) {
      _showError(error.message);
    } catch (error) {
      _showError(error.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _registerWithGoogle() async {
    try {
      await PayrollService.signInWithGoogle();
    } on AuthException catch (error) {
      _showError(error.message);
    } catch (error) {
      _showError(error.toString());
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Register',
      children: [
        Form(
          key: _formKey,
          child: Column(
            children: [
              AppTextField(
                hint: 'Nama Lengkap',
                controller: _nama,
                validator: (v) => _wajib(v, 'Nama'),
              ),
              const SizedBox(height: 16),
              AppTextField(
                hint: 'NIK',
                controller: _nik,
                keyboardType: TextInputType.number,
                validator: (v) {
                  if (_wajib(v, 'NIK') != null) return 'NIK wajib diisi';
                  final nik = v!.trim();
                  if (!RegExp(r'^\d{8,20}$').hasMatch(nik)) {
                    return 'NIK harus 8-20 digit';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              AppTextField(
                hint: 'Email',
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                validator: (v) {
                  if (_wajib(v, 'Email') != null) return 'Email wajib diisi';
                  if (!v!.contains('@')) return 'Format email tidak valid';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              AppTextField(
                hint: 'Password',
                controller: _password,
                isPassword: true,
                validator: (v) =>
                    (v == null || v.length < 8) ? 'Minimal 8 karakter' : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: GradientButton(
            label: _submitting ? 'Memproses...' : 'Register',
            onPressed: _submitting ? null : _submit,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Sudah Memiliki akun? ',
              style: GoogleFonts.poppins(fontSize: 12),
            ),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Text(
                'Login',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: AppColors.indigo,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(child: Divider(color: Colors.grey.shade400)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                'atau',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                ),
              ),
            ),
            Expanded(child: Divider(color: Colors.grey.shade400)),
          ],
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: GoogleButton(
            label: 'Register dengan Google',
            onPressed: _submitting ? null : _registerWithGoogle,
          ),
        ),
      ],
    );
  }
}
