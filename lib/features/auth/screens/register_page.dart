
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:faspro/core/theme/app_colors.dart';
import 'package:faspro/features/auth/services/auth_service.dart';

class RegisterPage extends StatefulWidget {
  final bool googleMode;

  const RegisterPage({
    super.key,
    this.googleMode = false,
  });

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  static const _teal = AppColors.primary;
  static const _ink = AppColors.ink;
  static const _muted = AppColors.muted;
  static const _radius = 18.0;

  final _formKey = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _nimNip = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();

  final _auth = AuthService();

  String _jenisAkun = 'mahasiswa';
  bool _loading = false;
  bool _googleLoading = false;
  bool _obscure = true;

  bool get _isMahasiswa => _jenisAkun == 'mahasiswa';
  bool get _busy => _loading || _googleLoading;

  @override
  void initState() {
    super.initState();

    if (widget.googleMode) {
      _nama.text = _auth.currentUser?.displayName ?? '';
      _email.text = _auth.currentUser?.email ?? '';
    }
  }

  @override
  void dispose() {
    _nama.dispose();
    _nimNip.dispose();
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  String _errorMessage(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'email-already-in-use':
          return 'Email sudah terdaftar. Silakan masuk.';
        case 'invalid-email':
          return 'Format email tidak valid.';
        case 'weak-password':
          return 'Kata sandi terlalu lemah.';
        case 'network-request-failed':
          return 'Tidak ada koneksi internet.';
        case 'popup-closed-by-user':
          return 'Pemilihan akun Google dibatalkan.';
        case 'popup-blocked':
          return 'Popup Google diblokir oleh browser.';
        case 'unauthorized-domain':
          return 'Domain belum diizinkan di Firebase.';
        case 'account-exists-with-different-credential':
          return 'Email sudah terdaftar dengan metode login lain.';
        default:
          return error.message ?? 'Terjadi kesalahan saat mendaftar.';
      }
    }

    return error.toString().replaceFirst('Exception: ', '');
  }

  Future<void> _showNotice(
    String title,
    String message, {
    bool success = false,
  }) async {
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                success
                    ? Icons.mark_email_read_outlined
                    : Icons.error_outline,
                color: success ? Colors.green : Colors.red,
                size: 52,
              ),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  // Registrasi manual atau melengkapi profil Google
  Future<void> _register() async {
    if (_busy) return;
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _loading = true);

    try {
      if (widget.googleMode) {
        await _auth.completeGoogleProfile(
          nama: _nama.text,
          nimNip: _nimNip.text,
          jenisAkun: _jenisAkun,
        );

        // AuthGate otomatis membuka dashboard.
        return;
      }

      await _auth.register(
        nama: _nama.text,
        nimNip: _nimNip.text,
        jenisAkun: _jenisAkun,
        email: _email.text,
        password: _password.text,
      );

      // Keluar agar pengguna verifikasi email dahulu.
      await _auth.logout();

      if (!mounted) return;

      await _showNotice(
        'Registrasi berhasil!',
        'Silakan cek kotak masuk email ${_email.text.trim()} '
            'untuk tautan verifikasi. Verifikasi dulu, '
            'lalu masuk dengan NIM/NIP atau email.',
        success: true,
      );

      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      await _showNotice(
        'Registrasi Gagal',
        _errorMessage(e),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // Registrasi menggunakan Google
  Future<void> _registerWithGoogle() async {
    if (_busy) return;

    FocusScope.of(context).unfocus();
    setState(() => _googleLoading = true);

    try {
      await _auth.signInWithGoogle();

      if (!mounted) return;

      // Kembali ke AuthGate untuk pengecekan profil.
      Navigator.of(context, rootNavigator: true)
          .popUntil((route) => route.isFirst);
    } catch (e) {
      if (!mounted) return;

      await _showNotice(
        'Google Sign-In Gagal',
        _errorMessage(e),
      );
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  // Kembali atau batalkan pengisian profil Google
  Future<void> _back() async {
    if (_busy) return;

    if (widget.googleMode) {
      setState(() => _loading = true);

      try {
        await _auth.logout();
      } catch (e) {
        await _showNotice(
          'Terjadi Kesalahan',
          _errorMessage(e),
        );
      } finally {
        if (mounted) setState(() => _loading = false);
      }
    } else {
      Navigator.pop(context);
    }
  }

  /// Dekorasi input yang sama dengan halaman login.
  InputDecoration _decoration({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    OutlineInputBorder border(Color c, [double w = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radius),
          borderSide: BorderSide(color: c, width: w),
        );

    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        fontSize: 14,
        color: _muted,
      ),
      prefixIcon: Icon(icon, color: _teal, size: 22),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(vertical: 18),
      border: border(Colors.transparent),
      enabledBorder: border(Colors.transparent),
      focusedBorder: border(_teal, 1.5),
      errorBorder: border(Colors.red.shade700),
      focusedErrorBorder: border(Colors.red.shade700, 1.5),
    );
  }

  /// Pembungkus bayangan lembut untuk setiap kolom.
  Widget _card(Widget child) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_radius),
        boxShadow: [
          BoxShadow(
            color: _teal.withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    bool obscure = false,
    bool readOnly = false,
    Widget? suffix,
    String? Function(String?)? validator,
  }) {
    return _card(
      TextFormField(
        controller: controller,
        enabled: !_busy,
        readOnly: readOnly,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        obscureText: obscure,
        validator: validator,
        style: const TextStyle(
          fontSize: 14,
          color: _ink,
        ),
        decoration: _decoration(
          hint: hint,
          icon: icon,
          suffix: suffix,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(_radius),
    );

    return PopScope(
      canPop: !_busy && !widget.googleMode,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.lightGreen,
                AppColors.background,
              ],
            ),
          ),
          child: SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      24, 16, 24, 16,
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.stretch,
                        children: [
                          // Tombol kembali
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Material(
                              color: Colors.white,
                              shape: const CircleBorder(),
                              elevation: 0,
                              child: IconButton(
                                icon: const Icon(
                                  Icons.arrow_back,
                                  color: _ink,
                                  size: 22,
                                ),
                                tooltip: 'Kembali',
                                onPressed: _busy ? null : _back,
                              ),
                            ),
                          ),

                          const SizedBox(height: 24),

                          Text(
                            widget.googleMode
                                ? 'Lengkapi profilmu,\nmulai melapor.'
                                : 'Buat akun baru,\nmulai melapor.',
                            style: const TextStyle(
                              fontSize: 28,
                              height: 1.25,
                              fontWeight: FontWeight.w700,
                              color: _ink,
                            ),
                          ),

                          const SizedBox(height: 22),
                          Divider(color: _teal.withOpacity(0.18)),
                          const SizedBox(height: 6),

                          Text(
                            widget.googleMode
                                ? 'Lengkapi informasi akun Google kamu.'
                                : 'Gunakan email aktif dan NIM/NIP kamu.',
                            style: const TextStyle(
                              fontSize: 13,
                              color: _muted,
                            ),
                          ),

                          const SizedBox(height: 22),

                          // Nama lengkap
                          _field(
                            controller: _nama,
                            hint: 'Nama lengkap',
                            icon: Icons.person_outline,
                            validator: (v) {
                              final t = v?.trim() ?? '';

                              if (t.length < 3) {
                                return 'Nama minimal 3 karakter';
                              }

                              if (t.length > 60) {
                                return 'Nama terlalu panjang';
                              }

                              if (!RegExp(
                                r"^[\p{L} .,'-]+$",
                                unicode: true,
                              ).hasMatch(t)) {
                                return 'Nama hanya boleh berisi huruf';
                              }

                              return null;
                            },
                          ),

                          const SizedBox(height: 14),

                          // Jenis akun
                          _card(
                            DropdownButtonFormField<String>(
                              value: _jenisAkun,
                              isExpanded: true,
                              icon: const Icon(
                                Icons.keyboard_arrow_down,
                                color: _muted,
                              ),
                              dropdownColor: Colors.white,
                              borderRadius:
                                  BorderRadius.circular(_radius),
                              style: const TextStyle(
                                fontSize: 14,
                                color: _ink,
                              ),
                              decoration: _decoration(
                                hint: 'Jenis akun',
                                icon: Icons.school_outlined,
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'mahasiswa',
                                  child: Text('Mahasiswa'),
                                ),
                                DropdownMenuItem(
                                  value: 'pegawai',
                                  child: Text('Dosen / Pegawai'),
                                ),
                              ],
                              onChanged: _busy
                                  ? null
                                  : (value) {
                                      if (value != null) {
                                        setState(() {
                                          _jenisAkun = value;
                                          _nimNip.clear();
                                        });
                                      }
                                    },
                            ),
                          ),

                          const SizedBox(height: 14),

                          // NIM / NIP
                          _field(
                            controller: _nimNip,
                            hint: _isMahasiswa
                                ? 'NIM'
                                : 'NIP (opsional)',
                            icon: Icons.badge_outlined,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(
                                _isMahasiswa ? 9 : 18,
                              ),
                            ],
                            validator: (v) {
                              final t = v?.trim() ?? '';

                              if (_isMahasiswa) {
                                if (t.length != 9) {
                                  return 'NIM harus 9 digit';
                                }
                              } else if (t.isNotEmpty && t.length < 8) {
                                return 'NIP minimal 8 digit';
                              }

                              return null;
                            },
                          ),

                          const SizedBox(height: 14),

                          // Email
                          _field(
                            controller: _email,
                            hint: widget.googleMode
                                ? 'Email Google'
                                : 'Email aktif',
                            icon: Icons.mail_outline,
                            keyboardType: TextInputType.emailAddress,
                            readOnly: widget.googleMode,
                            suffix: widget.googleMode
                                ? const Icon(
                                    Icons.lock_outline,
                                    size: 18,
                                    color: _muted,
                                  )
                                : null,
                            validator: (v) {
                              final t = v?.trim() ?? '';

                              if (t.isEmpty) {
                                return 'Email wajib diisi';
                              }

                              if (!AuthService.isValidEmail(t)) {
                                return 'Format email tidak valid';
                              }

                              return null;
                            },
                          ),

                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              8, 6, 8, 0,
                            ),
                            child: Text(
                              widget.googleMode
                                  ? 'Email berasal dari akun Google kamu.'
                                  : 'Boleh email kampus atau pribadi. '
                                      'Tautan verifikasi dikirim ke sini.',
                              style: const TextStyle(
                                fontSize: 11,
                                color: _muted,
                              ),
                            ),
                          ),

                          // Password hanya untuk registrasi manual
                          if (!widget.googleMode) ...[
                            const SizedBox(height: 14),

                            _field(
                              controller: _password,
                              hint: 'Kata sandi',
                              icon: Icons.lock_outline,
                              obscure: _obscure,
                              suffix: IconButton(
                                icon: Icon(
                                  _obscure
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  color: _muted,
                                  size: 20,
                                ),
                                onPressed: () => setState(
                                  () => _obscure = !_obscure,
                                ),
                              ),
                              validator: (v) {
                                if (v == null || v.length < 6) {
                                  return 'Kata sandi minimal 6 karakter';
                                }
                                return null;
                              },
                            ),

                            const SizedBox(height: 14),

                            _field(
                              controller: _confirmPassword,
                              hint: 'Konfirmasi kata sandi',
                              icon: Icons.lock_outline,
                              obscure: _obscure,
                              validator: (v) {
                                if (v == null || v.isEmpty) {
                                  return 'Konfirmasi kata sandi wajib diisi';
                                }

                                if (v != _password.text) {
                                  return 'Kata sandi tidak sama';
                                }

                                return null;
                              },
                            ),
                          ],

                          const SizedBox(height: 26),

                          // Tombol daftar
                          FilledButton(
                            onPressed: _busy ? null : _register,
                            style: FilledButton.styleFrom(
                              backgroundColor: _teal,
                              foregroundColor: Colors.white,
                              minimumSize: const Size.fromHeight(56),
                              elevation: 0,
                              shape: shape,
                            ),
                            child: _loading
                                ? const SizedBox(
                                    height: 22,
                                    width: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    widget.googleMode
                                        ? 'Simpan dan Lanjutkan'
                                        : 'Daftar',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                          ),

                          // Tombol Google
                          if (!widget.googleMode) ...[
                            const SizedBox(height: 20),

                            Row(
                              children: [
                                Expanded(
                                  child: Divider(
                                    color: _teal.withOpacity(0.18),
                                  ),
                                ),
                                const Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 14,
                                  ),
                                  child: Text(
                                    'Atau',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: _muted,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Divider(
                                    color: _teal.withOpacity(0.18),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 20),

                            OutlinedButton(
                              onPressed:
                                  _busy ? null : _registerWithGoogle,
                              style: OutlinedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: _teal,
                                minimumSize: const Size.fromHeight(56),
                                side: BorderSide(
                                  color: _teal.withOpacity(0.5),
                                  width: 1.2,
                                ),
                                shape: shape,
                              ),
                              child: _googleLoading
                                  ? const SizedBox(
                                      height: 22,
                                      width: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: _teal,
                                      ),
                                    )
                                  : Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Image.asset(
                                          'assets/images/google_logo.png',
                                          width: 24,
                                          height: 24,
                                          fit: BoxFit.contain,
                                        ),
                                        const SizedBox(width: 12),
                                        const Text(
                                          'Daftar dengan Google',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ],

                          const Spacer(),
                          const SizedBox(height: 24),

                          if (widget.googleMode)
                            TextButton(
                              onPressed: _busy ? null : _back,
                              child: const Text(
                                'Batalkan pendaftaran',
                              ),
                            )
                          else
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Text(
                                  'Sudah punya akun?',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: _muted,
                                  ),
                                ),
                                TextButton(
                                  onPressed: _busy ? null : _back,
                                  style: TextButton.styleFrom(
                                    foregroundColor: _teal,
                                    minimumSize: Size.zero,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                    ),
                                  ),
                                  child: const Text(
                                    'Masuk',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
