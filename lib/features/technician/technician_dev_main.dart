
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../firebase_options.dart';
import 'screens/technician_home_screen.dart';
import 'theme/technician_colors.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const TechnicianDevApp());
}

class TechnicianDevApp extends StatelessWidget {
  const TechnicianDevApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'FasPro Teknisi',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: TechnicianColors.primary,
        ),
        scaffoldBackgroundColor:
            TechnicianColors.background,
        useMaterial3: true,
      ),
      home: const TechnicianAuthGate(),
    );
  }
}

// ==========================================
// PEMERIKSAAN SESI LOGIN
// ==========================================

class TechnicianAuthGate extends StatelessWidget {
  const TechnicianAuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {
          return const Scaffold(
            body: Center(
              child: Text(
                'Gagal memeriksa sesi pengguna.',
              ),
            ),
          );
        }

        final user = snapshot.data;

        if (user == null) {
          return const TechnicianTestLogin();
        }

        return TechnicianRoleGate(
          key: ValueKey(user.uid),
          uid: user.uid,
        );
      },
    );
  }
}

// ==========================================
// PEMERIKSAAN ROLE TEKNISI
// ==========================================

class TechnicianRoleGate extends StatefulWidget {
  final String uid;

  const TechnicianRoleGate({
    super.key,
    required this.uid,
  });

  @override
  State<TechnicianRoleGate> createState() =>
      _TechnicianRoleGateState();
}

class _TechnicianRoleGateState
    extends State<TechnicianRoleGate> {
  late final Stream<
      DocumentSnapshot<Map<String, dynamic>>> _profile;

  @override
  void initState() {
    super.initState();

    _profile = FirebaseFirestore.instance
        .collection('users')
        .doc(widget.uid)
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<
        DocumentSnapshot<Map<String, dynamic>>>(
      stream: _profile,
      builder: (context, snapshot) {
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        final role = snapshot.data?.data()?['role'];

        if (snapshot.hasError || role != 'teknisi') {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.lock_outline,
                      size: 64,
                      color: TechnicianColors.primary,
                    ),

                    const SizedBox(height: 16),

                    Text(
                      snapshot.hasError
                          ? 'Gagal memeriksa akun.'
                          : 'Akses Ditolak',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 10),

                    Text(
                      snapshot.hasError
                          ? 'Profil pengguna tidak '
                              'dapat dibaca.'
                          : 'Halaman ini hanya dapat '
                              'diakses oleh teknisi.',
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 24),

                    FilledButton.icon(
                      onPressed: () async {
                        try {
                          await FirebaseAuth.instance
                              .signOut();
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context)
                                .showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Gagal keluar: $e',
                                ),
                              ),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.logout),
                      label: const Text(
                        'Kembali ke Login',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return const TechnicianHomeScreen();
      },
    );
  }
}

// ==========================================
// HALAMAN LOGIN PENGUJIAN
// ==========================================

class TechnicianTestLogin extends StatefulWidget {
  const TechnicianTestLogin({super.key});

  @override
  State<TechnicianTestLogin> createState() =>
      _TechnicianTestLoginState();
}

class _TechnicianTestLoginState
    extends State<TechnicianTestLogin> {
  final _formKey = GlobalKey<FormState>();

  final _emailController =
      TextEditingController(
    text: 'teknisi1@faspro.test',
  );

  final _passwordController =
      TextEditingController();

  bool _loading = false;
  bool _hidePassword = true;

  String? _errorMessage;

  Future<void> _login() async {
    if (_loading) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      await FirebaseAuth.instance
          .signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      // Perpindahan halaman ditangani
      // otomatis oleh TechnicianAuthGate.
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = switch (e.code) {
          'invalid-credential' ||
          'wrong-password' ||
          'user-not-found' =>
            'Email atau password tidak sesuai.',

          'invalid-email' =>
            'Format email tidak valid.',

          'network-request-failed' =>
            'Periksa koneksi internet kamu.',

          'too-many-requests' =>
            'Terlalu banyak percobaan login. '
                'Coba lagi nanti.',

          'user-disabled' =>
            'Akun ini telah dinonaktifkan.',

          _ => 'Login gagal. ${e.message ?? ''}',
        };
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Terjadi kesalahan: $e';
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          TechnicianColors.background,

      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),

            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 420,
              ),

              child: Form(
                key: _formKey,

                child: Column(
                  children: [
                    // LOGO FASPRO

                    Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        color: TechnicianColors.primary,
                        borderRadius:
                            BorderRadius.circular(26),
                      ),

                      child: const Icon(
                        Icons.engineering,
                        color: Colors.white,
                        size: 52,
                      ),
                    ),

                    const SizedBox(height: 20),

                    const Text(
                      'FasPro',
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.w800,
                        color: TechnicianColors.primary,
                        letterSpacing: -1,
                      ),
                    ),

                    const SizedBox(height: 4),

                    const Text(
                      'Facility Problem Reporting',
                      style: TextStyle(
                        fontSize: 13,
                        color: TechnicianColors.muted,
                      ),
                    ),

                    const SizedBox(height: 32),

                    // KARTU LOGIN

                    Container(
                      padding: const EdgeInsets.all(24),

                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius:
                            BorderRadius.circular(24),
                        border: Border.all(
                          color:
                              TechnicianColors.lightGreen,
                        ),
                      ),

                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,

                        children: [
                          const Text(
                            'Selamat Datang!',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: TechnicianColors.ink,
                            ),
                          ),

                          const SizedBox(height: 8),

                          const Text(
                            'Masuk ke akun teknisi untuk '
                            'mengelola tugas perbaikan.',
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.5,
                              color: TechnicianColors.muted,
                            ),
                          ),

                          const SizedBox(height: 24),

                          const Text(
                            'Email',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: TechnicianColors.ink,
                            ),
                          ),

                          const SizedBox(height: 8),

                          TextFormField(
                            controller: _emailController,
                            enabled: !_loading,

                            keyboardType:
                                TextInputType.emailAddress,

                            textInputAction:
                                TextInputAction.next,

                            decoration: _decoration(
                              hint: 'Masukkan email',
                              icon: Icons.email_outlined,
                            ),

                            validator: (value) {
                              if (value == null ||
                                  value.trim().isEmpty) {
                                return 'Email wajib diisi.';
                              }

                              if (!value.contains('@')) {
                                return 'Email tidak valid.';
                              }

                              return null;
                            },
                          ),

                          const SizedBox(height: 20),

                          const Text(
                            'Password',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: TechnicianColors.ink,
                            ),
                          ),

                          const SizedBox(height: 8),

                          TextFormField(
                            controller:
                                _passwordController,

                            enabled: !_loading,

                            obscureText: _hidePassword,

                            textInputAction:
                                TextInputAction.done,

                            onFieldSubmitted: (_) => _login(),

                            decoration: _decoration(
                              hint: 'Masukkan password',
                              icon: Icons.lock_outline,
                            ).copyWith(
                              suffixIcon: IconButton(
                                onPressed: () {
                                  setState(() {
                                    _hidePassword =
                                        !_hidePassword;
                                  });
                                },
                                icon: Icon(
                                  _hidePassword
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                  color:
                                      TechnicianColors.muted,
                                ),
                              ),
                            ),

                            validator: (value) {
                              if (value == null ||
                                  value.isEmpty) {
                                return 'Password wajib diisi.';
                              }

                              return null;
                            },
                          ),

                          if (_errorMessage != null) ...[
                            const SizedBox(height: 16),

                            Container(
                              width: double.infinity,

                              padding:
                                  const EdgeInsets.all(12),

                              decoration: BoxDecoration(
                                color:
                                    const Color(0xFFFEE2E2),

                                borderRadius:
                                    BorderRadius.circular(10),
                              ),

                              child: Text(
                                _errorMessage!,
                                style: const TextStyle(
                                  color: Color(0xFFB91C1C),
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],

                          const SizedBox(height: 26),

                          SizedBox(
                            width: double.infinity,
                            height: 52,

                            child: FilledButton(
                              onPressed:
                                  _loading ? null : _login,

                              style: FilledButton.styleFrom(
                                backgroundColor:
                                    TechnicianColors.primary,

                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(14),
                                ),
                              ),

                              child: _loading
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,

                                      child:
                                          CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,

                                      children: [
                                        Text(
                                          'Masuk',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight:
                                                FontWeight.w700,
                                          ),
                                        ),

                                        SizedBox(width: 10),

                                        Icon(
                                          Icons.arrow_forward,
                                          size: 20,
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 28),

                    const Text(
                      'Report Problems, Improve Facilities.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: TechnicianColors.muted,
                      ),
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      'FasPro • Modul Teknisi',
                      style: TextStyle(
                        fontSize: 11,
                        color: TechnicianColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _decoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,

      prefixIcon: Icon(
        icon,
        color: TechnicianColors.primary,
      ),

      filled: true,
      fillColor: TechnicianColors.background,

      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 16,
      ),

      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),

      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: TechnicianColors.primary,
          width: 1.5,
        ),
      ),

      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Colors.red,
        ),
      ),
    );
  }
}
