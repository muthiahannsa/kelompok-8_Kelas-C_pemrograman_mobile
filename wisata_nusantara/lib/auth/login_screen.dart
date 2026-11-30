import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../theme/app_theme.dart';
import '../utils/input_sanitizer.dart';
import '../wisata/wisata_widgets.dart';
import 'auth_provider.dart';

/// Halaman Login & Daftar: latar gelap atmosferik, judul Inter dua warna,
/// panel kaca gelap membulat, input pil, dan tombol aksen neon pistachio.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoginMode = true;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.danger : null,
      ),
    );
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    final authProvider = context.read<AuthProvider>();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showSnack('Email dan password wajib diisi!', isError: true);
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    final String? errorMessage = _isLoginMode
        ? await authProvider.login(email: email, password: password)
        : await authProvider.register(email: email, password: password);

    if (!mounted) return;

    if (errorMessage != null) {
      _showSnack('Gagal: $errorMessage', isError: true);
    } else if (_isLoginMode) {
      _showSnack(
        'Berhasil masuk sebagai ${authProvider.role.toUpperCase()}!',
      );
    } else {
      _showSnack(
        'Registrasi berhasil! Silakan periksa email untuk verifikasi.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.select<AuthProvider, bool>((a) => a.isLoading);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: AmbientBackground(
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.edge,
                  14,
                  AppSpacing.edge,
                  18,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.accent.withValues(alpha: 0.14),
                            border: Border.all(
                              color: AppColors.accent.withValues(alpha: 0.42),
                            ),
                          ),
                          padding: const EdgeInsets.all(6),
                          child: ClipOval(
                            child: Image.asset(
                              'assets/images/nura_logo.png',
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'NURA',
                        textAlign: TextAlign.center,
                        style: Theme.of(context)
                            .textTheme
                            .displaySmall
                            ?.copyWith(
                              fontSize: 36,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 4,
                              height: 1.1,
                              color: AppColors.accent,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Nuansa Nusantara',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.muted,
                              fontSize: 12,
                              letterSpacing: 1.5,
                              fontWeight: FontWeight.w500,
                            ),
                      ),
                      const SizedBox(height: 16),

                      // Panel kaca gelap membulat
                      GlassCard(
                        radius: AppRadii.cardLarge,
                        padding: const EdgeInsets.all(18),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Toggle Masuk / Daftar
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.05),
                                  borderRadius:
                                      BorderRadius.circular(AppRadii.pill),
                                  border: Border.all(color: AppColors.line),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: _ModeTab(
                                        label: 'Masuk',
                                        selected: _isLoginMode,
                                        onTap: () => setState(
                                          () => _isLoginMode = true,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: _ModeTab(
                                        label: 'Daftar',
                                        selected: !_isLoginMode,
                                        onTap: () => setState(
                                          () => _isLoginMode = false,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),

                              Text(
                                _isLoginMode
                                    ? 'Selamat datang kembali'
                                    : 'Buat akun baru',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(fontSize: 19),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _isLoginMode
                                    ? 'Masuk untuk mengakses destinasi favoritmu'
                                    : 'Daftar untuk mulai menjelajahi Indonesia',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              const SizedBox(height: 14),

                              // Email pil
                              TextFormField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                decoration: InputDecoration(
                                  hintText: 'Email',
                                  fillColor: AppColors.surfaceElevated,
                                  prefixIcon:
                                      const Icon(Icons.mail_outline_rounded),
                                  border: _pillBorder(Colors.transparent),
                                  enabledBorder: _pillBorder(AppColors.line),
                                  focusedBorder: _pillBorder(
                                    AppColors.accent,
                                    width: 1.5,
                                  ),
                                  errorBorder: _pillBorder(AppColors.danger),
                                  focusedErrorBorder: _pillBorder(
                                    AppColors.danger,
                                    width: 1.5,
                                  ),
                                ),
                                validator: (value) {
                                  final v = value?.trim() ?? '';
                                  if (v.isEmpty) return 'Email wajib diisi';
                                  if (!InputSanitizer.isValidEmail(v)) {
                                    return 'Format email tidak valid';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 12),

                              // Password pil
                              TextFormField(
                                controller: _passwordController,
                                obscureText: _obscurePassword,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _submit(),
                                decoration: InputDecoration(
                                  hintText: 'Password',
                                  fillColor: AppColors.surfaceElevated,
                                  prefixIcon:
                                      const Icon(Icons.lock_outline_rounded),
                                  suffixIcon: IconButton(
                                    tooltip: _obscurePassword
                                        ? 'Tampilkan password'
                                        : 'Sembunyikan password',
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                    ),
                                    onPressed: () => setState(
                                      () =>
                                          _obscurePassword = !_obscurePassword,
                                    ),
                                  ),
                                  border: _pillBorder(Colors.transparent),
                                  enabledBorder: _pillBorder(AppColors.line),
                                  focusedBorder: _pillBorder(
                                    AppColors.accent,
                                    width: 1.5,
                                  ),
                                  errorBorder: _pillBorder(AppColors.danger),
                                  focusedErrorBorder: _pillBorder(
                                    AppColors.danger,
                                    width: 1.5,
                                  ),
                                ),
                                validator: (value) {
                                  final v = value?.trim() ?? '';
                                  if (v.isEmpty) return 'Password wajib diisi';
                                  if (v.length < 6) {
                                    return 'Password minimal 6 karakter';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 20),

                              // Tombol utama aksen selebar panel
                              SizedBox(
                                height: 54,
                                child: ElevatedButton(
                                  onPressed: isLoading ? null : _submit,
                                  child: isLoading
                                      ? const SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.2,
                                            color: AppColors.accentText,
                                          ),
                                        )
                                      : Text(
                                          _isLoginMode ? 'Masuk' : 'Daftar',
                                        ),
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
        ),
      ),
    );
  }

  OutlineInputBorder _pillBorder(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadii.pill),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}

class _ModeTab extends StatelessWidget {
  const _ModeTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.accent : Colors.transparent,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Container(
          height: AppSpacing.touchMin,
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: selected ? AppColors.accentText : AppColors.muted,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
