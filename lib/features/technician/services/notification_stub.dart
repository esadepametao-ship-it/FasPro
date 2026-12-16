import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:faspro/features/notifications/services/notification_service.dart';

Future<void> notifyStatusChanged({
  required String penerimaId,
  required String laporanId,
  required String judulLaporan,
  required String statusBaru,
}) async {
  if (statusBaru != 'dikerjakan' && statusBaru != 'selesai') {
    return;
  }

  final service = NotificationService();
  debugPrint('NOTIF DEBUG: Status $statusBaru');
debugPrint('NOTIF DEBUG: Pelapor $penerimaId');
debugPrint('NOTIF DEBUG: Laporan $laporanId');
  // Fungsi pengiriman notifikasi.
  Future<void> kirim({
    required String userId,
    required String role,
    required String title,
    required String message,
  }) async {
    if (userId.trim().isEmpty) {
      debugPrint('UID penerima notifikasi $role kosong.');
      return;
    }

    try {
      await service.kirimNotifikasi(
        userId: userId,
        role: role,
        title: title,
        message: message,
        reportId: laporanId,
      );
    debugPrint('NOTIF DEBUG: Pengiriman ke $role selesai');
    } catch (e) {
      debugPrint('Gagal mengirim notifikasi ke $role: $e');
    }
  }

  // Mengambil UID admin dari konfigurasi Firestore.
  String adminId = '';

  try {
    final config = await FirebaseFirestore.instance
        .collection('app_config')
        .doc('notifications')
        .get();

    adminId = config.data()?['adminUid'] ?? '';
    debugPrint('NOTIF DEBUG: Admin $adminId');

    if (adminId.isEmpty) {
      debugPrint('UID admin belum dikonfigurasi.');
    }
  } catch (e) {
    debugPrint('Gagal mengambil UID admin: $e');
  }

  // Mulai pengerjaan: notifikasi kepada admin.
  if (statusBaru == 'dikerjakan') {
    await kirim(
      userId: adminId,
      role: 'admin',
      title: 'Pengerjaan Dimulai',
      message: 'Teknisi telah memulai pengerjaan laporan "$judulLaporan".',
    );
  }
  // Selesai pengerjaan: notifikasi kepada admin dan pelapor.
  else if (statusBaru == 'selesai') {
    await kirim(
      userId: adminId,
      role: 'admin',
      title: 'Pekerjaan Selesai',
      message: 'Teknisi telah menyelesaikan pekerjaan "$judulLaporan".',
    );

    await kirim(
      userId: penerimaId,
      role: 'pelapor',
      title: 'Laporan Selesai Ditangani',
      message: 'Laporan Anda "$judulLaporan" telah selesai ditangani.',
    );
  }
}
