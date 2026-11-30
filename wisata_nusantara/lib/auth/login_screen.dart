import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../theme/app_theme.dart';
import '../utils/input_sanitizer.dart';
import 'auth_provider.dart';

/// Halaman Login & Daftar: gradasi teal di atas dengan lengkungan,
/// panel putih membulat, input pil, dan tombol aksen selebar layar.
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

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          const _TealHeroBackground(),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.edge,
                  20,
                  AppSpacing.edge,
                  28,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 10),
                      Center(
                        child: Text(
                          'Wisata Nusantara',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.caveat(
                            color: Colors.white,
                            fontSize: 40,
                            fontWeight: FontWeight.w700,
                            fontStyle: FontStyle.italic,
                            height: 1.05,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Jelajahi keindahan nusantara dalam genggaman',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.90),
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 26),

                      // Panel putih membulat
                      Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius:
                              BorderRadius.circular(AppRadii.cardLarge),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.ink.withValues(alpha: 0.08),
                              blurRadius: 24,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Toggle Masuk / Daftar
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: AppColors.background,
                                  borderRadius:
                                      BorderRadius.circular(AppRadii.pill),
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
                              const SizedBox(height: 20),

                              Text(
                                _isLoginMode
                                    ? 'Selamat datang kembali'
                                    : 'Buat akun baru',
                                style: const TextStyle(
                                  color: AppColors.ink,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _isLoginMode
                                    ? 'Masuk untuk mengakses destinasi favoritmu'
                                    : 'Daftar untuk mulai menjelajahi Indonesia',
                                style: const TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 18),

                              // Email pil
                              TextFormField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                decoration: InputDecoration(
                                  hintText: 'Email',
                                  fillColor: AppColors.background,
                                  prefixIcon:
                                      const Icon(Icons.mail_outline_rounded),
                                  border: _pillBorder(Colors.transparent),
                                  enabledBorder: _pillBorder(AppColors.line),
                                  focusedBorder: _pillBorder(
                                    AppColors.accent,
                                    width: 1.6,
                                  ),
                                  errorBorder: _pillBorder(AppColors.danger),
                                  focusedErrorBorder: _pillBorder(
                                    AppColors.danger,
                                    width: 1.6,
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
                                  fillColor: AppColors.background,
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
                                    width: 1.6,
                                  ),
                                  errorBorder: _pillBorder(AppColors.danger),
                                  focusedErrorBorder: _pillBorder(
                                    AppColors.danger,
                                    width: 1.6,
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
                                            color: Colors.white,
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
        ],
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
              color: selected ? Colors.white : AppColors.muted,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

/// Latar belakang gradasi teal di bagian atas dengan lengkungan halus.
class _TealHeroBackground extends StatelessWidget {
  const _TealHeroBackground();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 300,
      width: double.infinity,
      child: ClipPath(
        clipper: _CurveBottomClipper(),
        child: const DecoratedBox(
          decoration: BoxDecoration(gradient: AppColors.headerGradient),
        ),
      ),
    );
  }
}

class _CurveBottomClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path()
      ..lineTo(0, size.height - 44)
      ..quadraticBezierTo(
        size.width * 0.5,
        size.height + 24,
        size.width,
        size.height - 44,
      )
      ..lineTo(size.width, 0)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
