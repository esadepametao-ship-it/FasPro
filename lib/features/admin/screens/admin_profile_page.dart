import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:faspro/core/theme/app_colors.dart';
import 'package:faspro/features/auth/services/auth_service.dart';
import 'package:faspro/features/profile/screens/profile_page.dart';

class AdminProfilePage extends StatelessWidget {
  const AdminProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primaryDark,
        foregroundColor: AppColors.white,
        elevation: 0,
        title: const Text(
          'Akun Saya',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: user == null
          ? const Center(child: Text('Belum login'))
          : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(user.uid)
                  .snapshots(),
              builder: (context, snapshot) {
                final data = snapshot.data?.data() ?? {};

                final nama = data['nama'] ??
                    data['name'] ??
                    user.displayName ??
                    'Admin';
                final email = data['email'] ?? user.email ?? '-';
                final role = (data['role'] ?? 'admin').toString();
                final jenisAkun =
                    data['jenisAkun'] ?? 'Admin Fasilitas';

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // ============================
                    // HEADER PROFIL (GRADIENT)
                    // ============================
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
                          const CircleAvatar(
                            radius: 40,
                            backgroundColor: Colors.white24,
                            child: Icon(
                              Icons.admin_panel_settings,
                              color: Colors.white,
                              size: 44,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            nama,
                            style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            email,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white24,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'Admin Fasilitas',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (snapshot.hasError)
                      const Padding(
                        padding: EdgeInsets.all(8),
                        child: Text(
                          'Profil Firestore belum dapat dibaca.',
                          style: TextStyle(color: AppColors.muted),
                        ),
                      ),

                    const SizedBox(height: 24),

                    // ============================
                    // INFORMASI AKUN
                    // ============================
                    _heading('Informasi Akun'),
                    const SizedBox(height: 10),
                    _panel(
                      Column(
                        children: [
                          ListTile(
                            leading: const Icon(
                              Icons.badge_outlined,
                              color: AppColors.primary,
                            ),
                            title: const Text('Jenis Akun'),
                            subtitle: Text(jenisAkun.toString()),
                          ),
                          const Divider(),
                          ListTile(
                            leading: const Icon(
                              Icons.verified_user_outlined,
                              color: AppColors.primary,
                            ),
                            title: const Text('Role Pengguna'),
                            subtitle: Text(role),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // ============================
                    // PENGATURAN
                    // ============================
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
                                  builder: (_) => const ProfilePage(),
                                ),
                              );
                            },
                          ),
                          const Divider(),
                          _accountMenu(
                            Icons.notifications_outlined,
                            'Pengaturan Notifikasi',
                            () => _info(
                              context,
                              'Notifikasi',
                              'Fitur pengaturan notifikasi belum terintegrasi.',
                            ),
                          ),
                          const Divider(),
                          _accountMenu(
                            Icons.info_outline,
                            'Tentang FasPro',
                            () => _info(
                              context,
                              'Tentang FasPro',
                              'FasPro\n'
                                  'Facility Problem Reporting\n\n'
                                  'Aplikasi pelaporan dan pengelolaan '
                                  'perbaikan fasilitas kampus.\n\n'
                                  'Report Problems, Improve Facilities.\n\n'
                                  'Versi 1.0.0',
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // ============================
                    // TOMBOL KELUAR
                    // ============================
                    SizedBox(
                      height: 52,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFDC2626),
                          side: const BorderSide(
                            color: Color(0xFFFCA5A5),
                          ),
                          backgroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () => _logout(context),
                        icon: const Icon(Icons.logout),
                        label: const Text(
                          'Keluar dari Akun',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // ============================
                    // FOOTER
                    // ============================
                    const Text(
                      'FasPro v1.0.0',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                );
              },
            ),
    );
  }

  // ==========================================
  // KOMPONEN
  // ==========================================

  Widget _heading(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
      ),
    );
  }

  Widget _panel(Widget child) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lightGreen),
      ),
      child: child,
    );
  }

  Widget _accountMenu(
    IconData icon,
    String title,
    VoidCallback onTap,
  ) {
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
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right,
        color: AppColors.muted,
      ),
      onTap: onTap,
    );
  }

  Future<void> _info(
    BuildContext context,
    String title,
    String content,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text('Keluar dari Akun?'),
        content: const Text(
          'Apakah kamu yakin ingin keluar dari akun admin?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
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
}