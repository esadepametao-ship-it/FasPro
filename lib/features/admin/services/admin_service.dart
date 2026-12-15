import 'package:cloud_firestore/cloud_firestore.dart';
import '../../activity_logs/services/log_service.dart';

class AdminService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final LogService _log = LogService();

  Stream<QuerySnapshot> getAllLaporan() {
    return _db.collection('reports').snapshots();
  }

  Future<void> verifikasiLaporan(String laporanId) async {
    await _db.collection('reports').doc(laporanId).update({
      'status': 'diverifikasi',
      'diperbaruiPada': FieldValue.serverTimestamp(),
    });
    await _log.catatLog(
      aksi: 'Verifikasi Laporan',
      laporanId: laporanId,
      detail: 'Laporan diverifikasi oleh admin.',
    );
  }

  Future<void> tolakLaporan(String laporanId, String alasan) async {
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
  }

  Future<void> tugaskanTeknisi(String laporanId, String teknisiId) async {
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