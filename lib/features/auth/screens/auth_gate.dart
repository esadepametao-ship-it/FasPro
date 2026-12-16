
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:faspro/core/theme/app_colors.dart';
import 'package:faspro/features/auth/screens/login_page.dart';
import 'package:faspro/features/auth/screens/register_page.dart';
import 'package:faspro/features/auth/services/auth_service.dart';
import 'package:faspro/features/reports/screens/home_page.dart';
import 'package:faspro/features/admin/screens/home_page.dart';
import 'package:faspro/features/technician/screens/home_page.dart';
import 'package:faspro/features/admin/screens/admin_main_page.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnap) {
        if (authSnap.hasError) {
          return const _Loading(
            message: 'Gagal memuat sesi pengguna.',
            showLogout: true,
          );
        }

        if (authSnap.connectionState == ConnectionState.waiting) {
          return const _Loading();
        }

        final user = authSnap.data;

        // Belum login atau email belum terverifikasi.
        if (user == null || !user.emailVerified) {
          return const LoginPage();
        }

        return _RoleRouter(
          key: ValueKey(user.uid),
          user: user,
        );
      },
    );
  }
}

class _RoleRouter extends StatelessWidget {
  final User user;

  const _RoleRouter({
    super.key,
    required this.user,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return const _Loading(
            message: 'Gagal memuat data akun.',
            showLogout: true,
          );
        }

        if (!snap.hasData) {
          return const _Loading();
        }

        final data = snap.data!.data();

        // Profil belum tersedia di Firestore.
        if (data == null) {
          final isGoogleUser = user.providerData.any(
            (provider) => provider.providerId == 'google.com',
          );

          // Akun Google baru diarahkan ke form lengkapi profil.
          if (isGoogleUser) {
            return const RegisterPage(
              googleMode: true,
            );
          }

          return const _Loading(
            message: 'Data profil akun tidak ditemukan.',
            showLogout: true,
          );
        }

        // Membaca role pengguna dari Firestore.
        final role =
            ((data['role'] as String?) ?? '').toLowerCase();

        switch (role) {
          case 'admin':
            return const AdminMainPage();

          case 'teknisi':
            return const TechnicianHomePage();

          case 'pelapor':
            return const ReporterHomePage();

          default:
            return const _Loading(
              message: 'Role pengguna tidak valid.',
              showLogout: true,
            );
        }
      },
    );
  }
}

class _Loading extends StatelessWidget {
  final String? message;
  final bool showLogout;

  const _Loading({
    this.message,
    this.showLogout = false,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (message == null)
              const CircularProgressIndicator(
                color: AppColors.primary,
              )
            else ...[
              const Icon(
                Icons.error_outline,
                color: Colors.red,
                size: 48,
              ),
              const SizedBox(height: 16),
              Text(message!),
            ],

            if (showLogout) ...[
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => AuthService().logout(),
                child: const Text('Keluar'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
