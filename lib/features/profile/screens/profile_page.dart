
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:faspro/shared/models/app_user.dart';
import 'package:faspro/features/auth/services/auth_service.dart';
import 'package:faspro/features/profile/services/profile_service.dart';
import 'package:faspro/features/profile/screens/edit_profile_page.dart';
import 'package:faspro/features/auth/screens/login_page.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  String _roleLabel(String role) {
    switch (role) {
      case 'admin':
        return 'Admin Fasilitas';
      case 'teknisi':
        return 'Teknisi';
      default:
        return 'Pelapor';
    }
  }

  // Logout

Future<void> _logout(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Keluar?'),
      content: const Text(
        'Kamu harus masuk lagi untuk memakai FasPro.',
      ),
      actions: [
        TextButton(
          onPressed: () =>
              Navigator.pop(dialogContext, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.pop(dialogContext, true),
          child: const Text('Keluar'),
        ),
      ],
    ),
  );

  if (ok != true || !context.mounted) return;

  final navigator = Navigator.of(
    context,
    rootNavigator: true,
  );

  try {
    await AuthService().logout();

    if (!navigator.mounted) return;

    // Kembali ke route utama tanpa menghapus AuthGate.
    navigator.popUntil((route) => route.isFirst);
  } catch (e) {
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Gagal keluar dari akun: $e'),
      ),
    );
  }
}

  // Perbarui kata sandi
  Future<void> _changePassword(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    final hasPassword = user.providerData.any(
      (provider) => provider.providerId == 'password',
    );

    if (!hasPassword) {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Akun Google'),
          content: const Text(
            'Akun ini menggunakan Google Sign-In. '
            'Kata sandi dapat diubah melalui '
            'pengaturan akun Google kamu.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Mengerti'),
            ),
          ],
        ),
      );

      return;
    }

    final success = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ChangePasswordDialog(user: user),
    );

    if (success == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kata sandi berhasil diperbarui.'),
        ),
      );
    }
  }

  // Pengaturan notifikasi
  Future<void> _notificationSettings(
    BuildContext context,
    String uid,
  ) async {
    try {
      final ref = FirebaseFirestore.instance
          .collection('users')
          .doc(uid);

      final doc = await ref.get();

      bool enabled =
          doc.data()?['notifikasiAktif'] as bool? ?? true;

      if (!context.mounted) return;

      final result = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                title: const Text('Pengaturan Notifikasi'),
                content: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Aktifkan Notifikasi'),
                  subtitle: const Text(
                    'Terima pemberitahuan mengenai '
                    'laporan dan aktivitas akun.',
                  ),
                  value: enabled,
                  onChanged: (value) {
                    setDialogState(() {
                      enabled = value;
                    });
                  },
                ),
                actions: [
                  TextButton(
                    onPressed: () =>
                        Navigator.pop(dialogContext),
                    child: const Text('Batal'),
                  ),
                  FilledButton(
                    onPressed: () =>
                        Navigator.pop(dialogContext, enabled),
                    child: const Text('Simpan'),
                  ),
                ],
              );
            },
          );
        },
      );

      if (result == null) return;

      await ref.update({
        'notifikasiAktif': result,
      });

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Pengaturan notifikasi berhasil disimpan.',
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Gagal menyimpan pengaturan notifikasi.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = AuthService().currentUser?.uid;

    if (uid == null) {
      return const LoginPage();
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: StreamBuilder<AppUser?>(
        stream: ProfileService().watchProfile(uid),
          builder: (context, snapshot) {
            if (FirebaseAuth.instance.currentUser == null) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            // Kode sebelumnya tetap dilanjutkan di sini.

          if (snapshot.hasError) {
            return const Center(
              child: Text('Gagal memuat profil.'),
            );
          }

          final user = snapshot.data;

          if (user == null) {
            return const Center(
              child: Text('Data profil tidak ditemukan.'),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Foto profil
              Center(
                child: CircleAvatar(
                  radius: 48,
                  backgroundImage: user.fotoUrl != null &&
                          user.fotoUrl!.isNotEmpty
                      ? NetworkImage(user.fotoUrl!)
                      : null,
                  child: user.fotoUrl == null ||
                          user.fotoUrl!.isEmpty
                      ? Text(
                          user.nama.isNotEmpty
                              ? user.nama[0].toUpperCase()
                              : '?',
                          style: const TextStyle(fontSize: 32),
                        )
                      : null,
                ),
              ),

              const SizedBox(height: 12),

              Center(
                child: Text(
                  user.nama,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),

              const SizedBox(height: 6),

              Center(
                child: Chip(
                  label: Text(_roleLabel(user.role)),
                ),
              ),

              const SizedBox(height: 24),

              Text(
                'Informasi Akun',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),

              const SizedBox(height: 10),

              // Informasi akun
              Card(
                child: Column(
                  children: [
                    if (user.nimNip.trim().isNotEmpty) ...[
                      ListTile(
                        leading: const Icon(Icons.badge_outlined),
                        title: const Text('NIM / NIP'),
                        subtitle: Text(user.nimNip),
                      ),
                      const Divider(height: 1),
                    ],

                    const Divider(height: 1),


                    const Divider(height: 1),

                    // Tambahan role pengguna
                    ListTile(
                      leading: const Icon(
                        Icons.verified_user_outlined,
                      ),
                      title: const Text('Role Pengguna'),
                      subtitle: Text(_roleLabel(user.role)),
                    ),

                    const Divider(height: 1),

                    ListTile(
                      leading: const Icon(Icons.email_outlined),
                      title: const Text('Email'),
                      subtitle: Text(user.email),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              Text(
                'Pengaturan',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),

              const SizedBox(height: 10),

              // Menu pengaturan
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.edit_outlined),
                      title: const Text('Edit Profil'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                EditProfilePage(user: user),
                          ),
                        );
                      },
                    ),

                    const Divider(height: 1),

                    ListTile(
                      leading: const Icon(Icons.lock_outline),
                      title: const Text('Perbarui Kata Sandi'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _changePassword(context),
                    ),

                    const Divider(height: 1),

                    ListTile(
                      leading: const Icon(
                        Icons.notifications_outlined,
                      ),
                      title: const Text('Pengaturan Notifikasi'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _notificationSettings(
                        context,
                        uid,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              OutlinedButton.icon(
                onPressed: () => _logout(context),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.red),
                ),
                icon: const Icon(Icons.logout),
                label: const Text('Keluar'),
              ),
            ],
          );
        },
      ),
    );
  }
}

// Dialog perbarui kata sandi
class _ChangePasswordDialog extends StatefulWidget {
  final User user;

  const _ChangePasswordDialog({
    required this.user,
  });

  @override
  State<_ChangePasswordDialog> createState() =>
      _ChangePasswordDialogState();
}

class _ChangePasswordDialogState
    extends State<_ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();

  final _oldPassword = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmPassword = TextEditingController();

  bool _loading = false;
  bool _hideOld = true;
  bool _hideNew = true;
  bool _hideConfirm = true;

  String? _error;

  @override
  void dispose() {
    _oldPassword.dispose();
    _newPassword.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_loading) return;

    if (!_formKey.currentState!.validate()) return;

    final email = widget.user.email;

    if (email == null) {
      setState(() => _error = 'Email tidak tersedia.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final credential = EmailAuthProvider.credential(
        email: email,
        password: _oldPassword.text,
      );

      await widget.user.reauthenticateWithCredential(
        credential,
      );

      await widget.user.updatePassword(
        _newPassword.text,
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      String message;

      switch (e.code) {
        case 'wrong-password':
        case 'invalid-credential':
          message = 'Kata sandi lama tidak sesuai.';
          break;

        case 'weak-password':
          message = 'Kata sandi baru terlalu lemah.';
          break;

        case 'too-many-requests':
          message = 'Terlalu banyak percobaan. Coba lagi nanti.';
          break;

        case 'network-request-failed':
          message = 'Periksa koneksi internet kamu.';
          break;

        default:
          message = 'Gagal memperbarui kata sandi.';
      }

      setState(() => _error = message);
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _error = 'Terjadi kesalahan. Silakan coba kembali.';
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Widget _passwordField({
    required TextEditingController controller,
    required String label,
    required bool hidden,
    required VoidCallback toggle,
    required String? Function(String?) validator,
  }) {
    return TextFormField(
      controller: controller,
      enabled: !_loading,
      obscureText: hidden,
      autocorrect: false,
      enableSuggestions: false,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          onPressed: toggle,
          icon: Icon(
            hidden
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
          ),
        ),
        border: const OutlineInputBorder(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_loading,
      child: AlertDialog(
        title: const Text('Perbarui Kata Sandi'),
        content: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _passwordField(
                  controller: _oldPassword,
                  label: 'Kata sandi lama',
                  hidden: _hideOld,
                  toggle: () => setState(
                    () => _hideOld = !_hideOld,
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) {
                      return 'Masukkan kata sandi lama';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 16),

                _passwordField(
                  controller: _newPassword,
                  label: 'Kata sandi baru',
                  hidden: _hideNew,
                  toggle: () => setState(
                    () => _hideNew = !_hideNew,
                  ),
                  validator: (v) {
                    if (v == null || v.length < 8) {
                      return 'Minimal 8 karakter';
                    }

                    if (v == _oldPassword.text) {
                      return 'Gunakan kata sandi berbeda';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 16),

                _passwordField(
                  controller: _confirmPassword,
                  label: 'Konfirmasi kata sandi',
                  hidden: _hideConfirm,
                  toggle: () => setState(
                    () => _hideConfirm = !_hideConfirm,
                  ),
                  validator: (v) {
                    if (v != _newPassword.text) {
                      return 'Kata sandi tidak sama';
                    }

                    return null;
                  },
                ),

                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: const TextStyle(
                      color: Colors.red,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _loading
                ? null
                : () => Navigator.pop(context),
            child: const Text('Batal'),
          ),

          FilledButton(
            onPressed: _loading ? null : _save,
            child: _loading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                : const Text('Simpan'),
          ),
        ],
      ),
    );
  }
}
