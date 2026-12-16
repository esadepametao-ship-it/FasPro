
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/report.dart';
import 'notification_stub.dart';

class TechnicianReportService {
  final _db = FirebaseFirestore.instance;

  String get _uid => FirebaseAuth.instance.currentUser!.uid;

  CollectionReference<Map<String, dynamic>> get _reports =>
      _db.collection('reports');

  // Mengambil seluruh laporan milik teknisi yang sedang login.
  Stream<List<TechnicianReport>> streamMyReports() {
    return _reports
        .where('teknisiId', isEqualTo: _uid)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map(TechnicianReport.fromDoc)
          .where((report) => [
                'ditugaskan',
                'dikerjakan',
                'selesai',
              ].contains(report.status))
          .toList();

      list.sort((a, b) {
        final dateA = a.selesaiPada ??
            a.dimulaiPada ??
            a.dibuatPada ??
            DateTime(0);

        final dateB = b.selesaiPada ??
            b.dimulaiPada ??
            b.dibuatPada ??
            DateTime(0);

        return dateB.compareTo(dateA);
      });

      return list;
    });
  }

  // Mengambil tugas aktif.
  Stream<List<TechnicianReport>> streamActiveTasks() {
    return streamMyReports().map(
      (reports) => reports
          .where((report) =>
              report.status == 'ditugaskan' ||
              report.status == 'dikerjakan')
          .toList(),
    );
  }

  // Mengambil riwayat pekerjaan teknisi.
  Stream<List<TechnicianReport>> streamHistory() {
    return streamMyReports().map(
      (reports) => reports
          .where((report) =>
              report.status == 'dikerjakan' ||
              report.status == 'selesai')
          .toList(),
    );
  }

  // Mengambil detail laporan secara realtime.
  Stream<TechnicianReport?> streamReport(String id) {
    return _reports.doc(id).snapshots().map((document) {
      if (!document.exists) return null;

      final report = TechnicianReport.fromDoc(document);

      if (report.teknisiId != _uid) return null;

      return report;
    });
  }

  // Mengubah status ditugaskan menjadi dikerjakan.
  Future<void> mulaiPengerjaan(String id) async {
    final ref = _reports.doc(id);

    String pelaporId = '';
    String judul = '';

    await _db.runTransaction((tx) async {
      final snapshot = await tx.get(ref);
      final data = snapshot.data();

      if (data == null) {
        throw Exception('Laporan tidak ditemukan.');
      }

      if (data['teknisiId'] != _uid) {
        throw Exception('Laporan ini bukan tugas kamu.');
      }

      if (data['status'] != 'ditugaskan') {
        throw Exception('Status laporan sudah berubah.');
      }

      pelaporId = data['pelaporId'] ?? '';
      judul = data['judul'] ?? '';

      tx.update(ref, {
        'status': 'dikerjakan',
        'dimulaiPada': FieldValue.serverTimestamp(),
        'diperbaruiPada': FieldValue.serverTimestamp(),
      });
    });

    await notifyStatusChanged(
      penerimaId: pelaporId,
      laporanId: id,
      judulLaporan: judul,
      statusBaru: 'dikerjakan',
    );
  }

  // Mengubah status dikerjakan menjadi selesai.
  Future<void> selesaikanPengerjaan({
    required String id,
    required List<String> fotoHasilUrls,
    required String catatan,
  }) async {
    
if (catatan.trim().isEmpty) {
  throw Exception(
    'Catatan hasil perbaikan wajib diisi.',
  );
}

if (fotoHasilUrls.isEmpty) {
  throw Exception(
    'Foto hasil perbaikan wajib ditambahkan.',
  );
}


    final ref = _reports.doc(id);

    String pelaporId = '';
    String judul = '';

    await _db.runTransaction((tx) async {
      final snapshot = await tx.get(ref);
      final data = snapshot.data();

      if (data == null) {
        throw Exception('Laporan tidak ditemukan.');
      }

      if (data['teknisiId'] != _uid) {
        throw Exception('Laporan ini bukan tugas kamu.');
      }

      if (data['status'] != 'dikerjakan') {
        throw Exception('Laporan belum dalam pengerjaan.');
      }

      pelaporId =
        data['uidPelapor'] ??
        data['pelaporId'] ??
        '';
      judul = data['judul'] ?? '';

      tx.update(ref, {
        'status': 'selesai',
        'fotoHasilUrls': fotoHasilUrls,
        'catatanTeknisi': catatan.trim(),
        'selesaiPada': FieldValue.serverTimestamp(),
        'diperbaruiPada': FieldValue.serverTimestamp(),
      });
    });

    await notifyStatusChanged(
      penerimaId: pelaporId,
      laporanId: id,
      judulLaporan: judul,
      statusBaru: 'selesai',
    );
  }
}
