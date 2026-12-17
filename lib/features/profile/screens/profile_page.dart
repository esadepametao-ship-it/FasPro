import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:faspro/core/theme/app_colors.dart';
import 'package:faspro/shared/models/app_user.dart';
import 'package:faspro/features/auth/services/auth_service.dart';
import 'package:faspro/features/auth/screens/login_page.dart';
import 'package:faspro/features/profile/services/profile_service.dart';
import 'package:faspro/features/profile/screens/edit_profile_page.dart';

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

  String _roleBadge(String role) {
    switch (role) {
      case 'admin':
        return 'Admin Fasilitas';
      case 'teknisi':
        return 'Teknisi Fasilitas';
      default:
        return 'Pelapor Fasilitas';
    }
  }

  IconData _roleIcon(String role) {
    switch (role) {
      case 'admin':
        return Icons.admin_panel_settings;
      case 'teknisi':
        return Icons.engineering;
      default:
        return Icons.person;
    }
  }

  // ==========================================
  // LOGOUT
  // ==========================================
  Future<void> _logout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Keluar dari Akun?'),
        content: const Text(
            'Apakah kamu yakin ingin keluar dari akun ini?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await AuthService().logout();
    } catch (e) {
      if (context.mounted) {
        _info(context, 'Gagal Keluar', '$e');
      }
    }
  }

  // ==========================================
  // PERBARUI KATA SANDI
  // ==========================================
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
            'Kata sandi dapat diubah melalui pengaturan akun Google kamu.',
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
        const SnackBar(content: Text('Kata sandi berhasil diperbarui.')),
      );
    }
  }

  // ==========================================
  // PENGATURAN NOTIFIKASI
  // ==========================================
  Future<void> _notificationSettings(BuildContext context, String uid) async {
    try {
      final ref = FirebaseFirestore.instance.collection('users').doc(uid);
      final doc = await ref.get();

      bool enabled = doc.data()?['notifikasiAktif'] as bool? ?? true;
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
                    'Terima pemberitahuan mengenai laporan dan aktivitas akun.',
                  ),
                  value: enabled,
                  onChanged: (value) {
                    setDialogState(() => enabled = value);
                  },
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('Batal'),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => Navigator.pop(dialogContext, enabled),
                    child: const Text('Simpan'),
                  ),
                ],
              );
            },
          );
        },
      );

      if (result == null) return;
      await ref.update({'notifikasiAktif': result});
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pengaturan notifikasi berhasil disimpan.')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menyimpan pengaturan notifikasi.')),
      );
    }
  }

  // ==========================================
  // KOMPONEN TAMPILAN
  // ==========================================
  Widget _heading(String text) => Text(text,
      style: const TextStyle(
          fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.ink));

  Widget _panel(Widget child) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.lightGreen),
        ),
        child: child,
      );

  Widget _infoTile(IconData icon, String label, String value) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.lightGreen,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: AppColors.primary, size: 21),
      ),
      title: Text(label,
          style: const TextStyle(fontSize: 12, color: AppColors.muted)),
      subtitle: Text(value,
          style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.ink)),
    );
  }

  Widget _accountMenu(IconData icon, String title, VoidCallback onTap) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.lightGreen,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: AppColors.primary, size: 21),
      ),
      title: Text(title,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
      trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
      onTap: onTap,
    );
  }

  Future<void> _info(BuildContext context, String title, String content) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup')),
        ],
      ),
    );
  }

  // ==========================================
  // BUILD
  // ==========================================
  @override
  Widget build(BuildContext context) {
    final uid = AuthService().currentUser?.uid;
    if (uid == null) return const LoginPage();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primaryDark,
        foregroundColor: AppColors.white,
        elevation: 0,
        title: const Text('Akun Saya',
            style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: StreamBuilder<AppUser?>(
        stream: ProfileService().watchProfile(uid),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Gagal memuat profil.'));
          }
          final user = snapshot.data;
          if (user == null) {
            return const Center(child: Text('Data profil tidak ditemukan.'));
          }

          final role = user.role;
          final roleLabel = _roleLabel(role);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // HEADER
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.primaryDark,
                      AppColors.primary,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: Colors.white24,
                      backgroundImage:
                          user.fotoUrl != null && user.fotoUrl!.isNotEmpty
                              ? NetworkImage(user.fotoUrl!)
                              : null,
                      child: user.fotoUrl == null || user.fotoUrl!.isEmpty
                          ? Icon(_roleIcon(role),
                              color: Colors.white, size: 44)
                          : null,
                    ),
                    const SizedBox(height: 14),
                    Text(user.nama,
                        style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                            color: Colors.white)),
                    const SizedBox(height: 5),
                    Text(user.email,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 13)),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(_roleBadge(role),
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 12)),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              _heading('Informasi Akun'),
              const SizedBox(height: 10),
              _panel(
                Column(
                  children: [
                    if (user.nimNip.trim().isNotEmpty) ...[
                      _infoTile(Icons.badge_outlined, 'NIM / NIP',
                          user.nimNip),
                      const Divider(),
                    ],
                    _infoTile(
                        Icons.verified_user_outlined,
                        'Role Pengguna',
                        roleLabel),
                    const Divider(),
                    _infoTile(Icons.email_outlined, 'Email', user.email),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              _heading('Pengaturan'),
              const SizedBox(height: 10),
              _panel(
                Column(
                  children: [
                    _accountMenu(
                      Icons.edit_outlined,
                      'Edit Profil',
                      () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => EditProfilePage(user: user),
                          ),
                        );
                      },
                    ),
                    const Divider(),
                    _accountMenu(
                      Icons.lock_outline,
                      'Perbarui Kata Sandi',
                      () => _changePassword(context),
                    ),
                    const Divider(),
                    _accountMenu(
                      Icons.notifications_outlined,
                      'Pengaturan Notifikasi',
                      () => _notificationSettings(context, uid),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              SizedBox(
                height: 52,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFDC2626),
                    side: const BorderSide(color: Color(0xFFFCA5A5)),
                    backgroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () => _logout(context),
                  icon: const Icon(Icons.logout),
                  label: const Text('Keluar dari Akun',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),

              const SizedBox(height: 20),
              const Text('FasPro v1.0.0',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AppColors.muted)),
              const SizedBox(height: 8),
            ],
          );
        },
      ),
    );
  }
}

// ============================================
// DIALOG PERBARUI KATA SANDI
// ============================================
class _ChangePasswordDialog extends StatefulWidget {
  final User user;

  const _ChangePasswordDialog({required this.user});

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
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
      await widget.user.reauthenticateWithCredential(credential);
      await widget.user.updatePassword(_newPassword.text);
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
      if (mounted) setState(() => _loading = false);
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
          icon: Icon(hidden
              ? Icons.visibility_off_outlined
              : Icons.visibility_outlined),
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
                  toggle: () => setState(() => _hideOld = !_hideOld),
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
                  toggle: () => setState(() => _hideNew = !_hideNew),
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
                  toggle: () => setState(() => _hideConfirm = !_hideConfirm),
                  validator: (v) {
                    if (v != _newPassword.text) {
                      return 'Kata sandi tidak sama';
                    }
                    return null;
                  },
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!,
                      style: const TextStyle(color: Colors.red, fontSize: 12)),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _loading ? null : () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: _loading ? null : _save,
            child: _loading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Simpan'),
          ),
        ],
      ),
    );
  }
}