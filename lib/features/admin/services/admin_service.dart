import 'package:cloud_firestore/cloud_firestore.dart';
import '../../activity_logs/services/log_service.dart';
import '../../notifications/services/notification_service.dart';

class AdminService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final LogService _log = LogService();
  final NotificationService _notif = NotificationService();

  Stream<QuerySnapshot> getAllLaporan() {
    return _db.collection('reports').snapshots();
  }

  Future<void> verifikasiLaporan(String laporanId) async {
    final doc = await _db.collection('reports').doc(laporanId).get();
    final data = doc.data() ?? {};
    final uidPelapor = data['uidPelapor'];
    final judul = data['judul'] ?? data['title'] ?? '-';

    await _db.collection('reports').doc(laporanId).update({
      'status': 'diverifikasi',
      'diperbaruiPada': FieldValue.serverTimestamp(),
    });

    await _log.catatLog(
      aksi: 'Verifikasi Laporan',
      laporanId: laporanId,
      detail: 'Laporan diverifikasi oleh admin.',
    );

    if (uidPelapor != null) {
      await _notif.kirimNotifikasi(
        userId: uidPelapor,
        role: 'pelapor',
        title: 'Laporan Diverifikasi',
        message: 'Laporan "$judul" telah diverifikasi oleh admin.',
        reportId: laporanId,
      );
    }
  }

  Future<void> tolakLaporan(String laporanId, String alasan) async {
    final doc = await _db.collection('reports').doc(laporanId).get();
    final data = doc.data() ?? {};
    final uidPelapor = data['uidPelapor'];
    final judul = data['judul'] ?? data['title'] ?? '-';

    await _db.collection('reports').doc(laporanId).update({
      'status': 'ditolak',
      'alasanPenolakan': alasan,
      'diperbaruiPada': FieldValue.serverTimestamp(),
    });

    await _log.catatLog(
      aksi: 'Tolak Laporan',
      laporanId: laporanId,
      detail: 'Laporan ditolak. Alasan: $alasan',
    );

    if (uidPelapor != null) {
      await _notif.kirimNotifikasi(
        userId: uidPelapor,
        role: 'pelapor',
        title: 'Laporan Ditolak',
        message: 'Laporan "$judul" ditolak. Alasan: $alasan',
        reportId: laporanId,
      );
    }
  }

  Future<void> tugaskanTeknisi(String laporanId, String teknisiId) async {
    final doc = await _db.collection('reports').doc(laporanId).get();
    final data = doc.data() ?? {};
    final uidPelapor = data['uidPelapor'];
    final judul = data['judul'] ?? data['title'] ?? '-';

    await _db.collection('reports').doc(laporanId).update({
      'status': 'ditugaskan',
      'teknisiId': teknisiId,
      'diperbaruiPada': FieldValue.serverTimestamp(),
    });

    await _log.catatLog(
      aksi: 'Tugaskan Teknisi',
      laporanId: laporanId,
      detail: 'Teknisi $teknisiId ditugaskan.',
    );

    // Notif ke teknisi
    await _notif.kirimNotifikasi(
      userId: teknisiId,
      role: 'teknisi',
      title: 'Penugasan Teknisi Baru',
      message: 'Anda ditugaskan untuk laporan "$judul".',
      reportId: laporanId,
    );

    // Notif ke pelapor
    if (uidPelapor != null) {
      await _notif.kirimNotifikasi(
        userId: uidPelapor,
        role: 'pelapor',
        title: 'Laporan Telah Ditugaskan',
        message: 'Laporan "$judul" telah ditugaskan ke teknisi.',
        reportId: laporanId,
      );
    }
  }

  Future<List<Map<String, dynamic>>> getDaftarTeknisi() async {
    final snap = await _db.collection('users')
        .where('role', isEqualTo: 'teknisi')
        .get();
    return snap.docs.map((d) {
      final data = d.data();
      data['id'] = d.id;
      return data;
    }).toList();
  }
}