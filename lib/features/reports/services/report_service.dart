import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../notifications/services/notification_service.dart';
import '../models/report_model.dart';

class ReportService {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final NotificationService _notif = NotificationService();

  // Menyimpan laporan baru ke Firestore
  Future<String> createReport(ReportModel report) async {
    try {
      final docRef = await _firestore
          .collection('reports')
          .add(report.toMap());
// Mengirim notifikasi konfirmasi kepada pelapor.
try {
  await _notif.kirimNotifikasi(
    userId: report.uidPelapor,
    role: 'pelapor',
    title: 'Laporan Berhasil Dikirim',
    message:
        'Laporan "${report.judul}" berhasil dikirim dan sedang menunggu verifikasi admin.',
    reportId: docRef.id,
  );

  debugPrint('Notifikasi pelapor berhasil dikirim.');
} catch (e) {
  debugPrint('Gagal mengirim notifikasi pelapor: $e');
}
      // Tambahan: mengirim notifikasi kepada admin.
      try {
        final config = await _firestore
            .collection('app_config')
            .doc('notifications')
            .get();

        final adminUid = config.data()?['adminUid'];

        if (adminUid is! String || adminUid.trim().isEmpty) {
          throw StateError('UID admin belum dikonfigurasi.');
        }

        await _notif.kirimNotifikasi(
          userId: adminUid,
          role: 'admin',
          title: 'Laporan Baru',
          message:
              'Laporan "${report.judul}" menunggu verifikasi.',
          reportId: docRef.id,
        );

        debugPrint('Notifikasi admin berhasil dikirim.');
      } catch (e) {
        debugPrint('Gagal mengirim notifikasi admin: $e');
      }

      return docRef.id;
    } catch (e) {
      throw Exception('Gagal menyimpan laporan: $e');
    }
  }

  // Mengambil seluruh laporan milik seorang pelapor
  Stream<List<ReportModel>> getReportsByUser(String uid) {
    return _firestore
        .collection('reports')
        .where('uidPelapor', isEqualTo: uid)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return ReportModel.fromMap(
          doc.data(),
          documentId: doc.id,
        );
      }).toList();
    });
  }

  // Mengambil detail satu laporan
  Future<ReportModel?> getReportById(String reportId) async {
    final doc = await _firestore
        .collection('reports')
        .doc(reportId)
        .get();

    if (!doc.exists || doc.data() == null) {
      return null;
    }

    return ReportModel.fromMap(
      doc.data()!,
      documentId: doc.id,
    );
  }
}