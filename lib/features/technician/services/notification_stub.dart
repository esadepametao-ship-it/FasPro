
import 'package:flutter/foundation.dart';
import 'package:faspro/features/notifications/services/notification_service.dart';

Future<void> notifyStatusChanged({
  required String penerimaId,
  required String laporanId,
  required String judulLaporan,
  required String statusBaru,
}) async {
  if (penerimaId.trim().isEmpty) return;

  String title;
  String message;

  switch (statusBaru) {
    case 'dikerjakan':
      title = 'Laporan Sedang Dikerjakan';
      message =
          'Laporan "$judulLaporan" sedang '
          'ditangani oleh teknisi.';
      break;

    case 'selesai':
      title = 'Perbaikan Telah Selesai';
      message =
          'Perbaikan untuk laporan "$judulLaporan" '
          'telah selesai dilakukan.';
      break;

    default:
      return;
  }

  try {
    await NotificationService().kirimNotifikasi(
      userId: penerimaId,
      role: 'pelapor',
      title: title,
      message: message,
      reportId: laporanId,
    );
  } catch (e) {
    debugPrint(
      'Gagal mengirim notifikasi teknisi: $e',
    );
  }
}
