
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../activity_logs/services/log_service.dart';
import '../../notifications/services/notification_service.dart';

class TechnicianReplacementService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  final LogService _logService = LogService();
  final NotificationService _notificationService = NotificationService();

  // Mengambil daftar teknisi dari koleksi users.
  Future<List<Map<String, dynamic>>> getDaftarTeknisi() async {
    final snapshot = await _db
        .collection('users')
        .where('role', isEqualTo: 'teknisi')
        .get();

    return snapshot.docs.map((doc) {
      return {
        ...doc.data(),
        'id': doc.id,
      };
    }).toList();
  }

  // Mengganti teknisi yang ditugaskan pada laporan.
  Future<void> gantiTeknisi({
    required String laporanId,
    required String teknisiBaruId,
  }) async {
    final laporanRef = _db.collection('reports').doc(laporanId);

    String teknisiLamaId = '';
    String judulLaporan = '';
    String namaTeknisiLama = '';
    String namaTeknisiBaru = '';

    await _db.runTransaction((transaction) async {
      final laporanSnapshot = await transaction.get(laporanRef);

      if (!laporanSnapshot.exists) {
        throw Exception('Laporan tidak ditemukan.');
      }

      final data = laporanSnapshot.data()!;

      teknisiLamaId = data['teknisiId']?.toString() ?? '';
      judulLaporan = data['judul']?.toString() ?? '';

      if (teknisiLamaId.isEmpty) {
        throw Exception('Laporan belum memiliki teknisi.');
      }

      if (teknisiLamaId == teknisiBaruId) {
        throw Exception('Pilih teknisi yang berbeda.');
      }

      final teknisiLamaSnapshot = await transaction.get(
        _db.collection('users').doc(teknisiLamaId),
      );

      final teknisiBaruSnapshot = await transaction.get(
        _db.collection('users').doc(teknisiBaruId),
      );

      if (!teknisiLamaSnapshot.exists ||
          !teknisiBaruSnapshot.exists) {
        throw Exception('Data teknisi tidak ditemukan.');
      }

      final teknisiLama = teknisiLamaSnapshot.data()!;
      final teknisiBaru = teknisiBaruSnapshot.data()!;

      if (teknisiBaru['role'] != 'teknisi') {
        throw Exception('Akun yang dipilih bukan teknisi.');
      }

      namaTeknisiLama =
          teknisiLama['nama']?.toString() ?? teknisiLamaId;

      namaTeknisiBaru =
          teknisiBaru['nama']?.toString() ?? teknisiBaruId;

      transaction.update(laporanRef, {
        'teknisiId': teknisiBaruId,
        'teknisiSebelumnyaId': teknisiLamaId,
        'namaTeknisiSebelumnya': namaTeknisiLama,
        'namaTeknisiBaru': namaTeknisiBaru,
        'diperbaruiPada': FieldValue.serverTimestamp(),
      });
    });

    // Mencatat aktivitas penggantian teknisi.
    await _logService.catatLog(
      aksi: 'Ganti Teknisi',
      laporanId: laporanId,
      detail:
          'Teknisi $namaTeknisiLama diganti menjadi $namaTeknisiBaru.',
    );

    // Memberi notifikasi kepada teknisi lama.
    await _notificationService.kirimNotifikasi(
      userId: teknisiLamaId,
      role: 'teknisi',
      title: 'Penugasan Dibatalkan',
      message:
          'Penugasan laporan "$judulLaporan" telah dialihkan kepada teknisi lain.',
      reportId: laporanId,
    );

    // Memberi notifikasi kepada teknisi baru.
    await _notificationService.kirimNotifikasi(
      userId: teknisiBaruId,
      role: 'teknisi',
      title: 'Penugasan Baru',
      message:
          'Kamu mendapatkan penugasan laporan "$judulLaporan".',
      reportId: laporanId,
    );
  }
}
