import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:faspro/firebase_options.dart';
import '../../activity_logs/services/log_service.dart';
import '../../notifications/services/notification_service.dart';

class AdminService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final LogService _log = LogService();
  final NotificationService _notif = NotificationService();

  static Future<FirebaseApp>? _technicianApp;

  Future<FirebaseAuth> _getTechnicianAuth() async {
    _technicianApp ??= Firebase.initializeApp(
      name: 'TechnicianCreator',
      options: DefaultFirebaseOptions.currentPlatform,
    );
    final app = await _technicianApp!;
    return FirebaseAuth.instanceFor(app: app);
  }

  Stream<QuerySnapshot> getAllLaporan() {
    return _db.collection('reports').snapshots();
  }

  // ===== KELOLA TEKNISI =====
  Stream<QuerySnapshot> getTeknisiStream() {
    return _db
        .collection('users')
        .where('role', isEqualTo: 'teknisi')
        .snapshots();
  }

  Future<void> tambahTeknisi({
    required String nama,
    required String email,
    required String nim,
    required String noHp,
    required String password,
  }) async {
    final auth = await _getTechnicianAuth();

    final credential = await auth.createUserWithEmailAndPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );

    final user = credential.user!;

    try {
      // ✅ Kirim email verifikasi ke teknisi
      await user.sendEmailVerification();

      await _db.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'nama': nama.trim(),
        'email': email.trim().toLowerCase(),
        'nim': nim.trim(),
        'noHp': noHp.trim(),
        'role': 'teknisi',
        'isActive': true,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await _log.catatLog(
        aksi: 'Tambah Teknisi',
        laporanId: '-',
        detail: 'Menambah teknisi $nama ($email).',
      );
    } catch (e) {
      await user.delete();
      rethrow;
    }
  }

  Future<void> editTeknisi(String uid, Map<String, dynamic> data) async {
    await _db.collection('users').doc(uid).update(data);
    await _log.catatLog(
      aksi: 'Edit Teknisi',
      laporanId: '-',
      detail: 'Mengubah data teknisi ${data['nama'] ?? uid}.',
    );
  }

  Future<void> setTeknisiActive(String uid, bool active) async {
    await _db.collection('users').doc(uid).update({'isActive': active});
    await _log.catatLog(
      aksi: active ? 'Aktifkan Teknisi' : 'Nonaktifkan Teknisi',
      laporanId: '-',
      detail: 'Teknisi $uid ${active ? 'diaktifkan' : 'dinonaktifkan'}.',
    );
  }

  // ===== VERIFIKASI / TOLAK / TUGASKAN =====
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
      'alasan_penolakan': alasan,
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

    await _notif.kirimNotifikasi(
      userId: teknisiId,
      role: 'teknisi',
      title: 'Penugasan Teknisi Baru',
      message: 'Anda ditugaskan untuk laporan "$judul".',
      reportId: laporanId,
    );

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
    final snap = await _db
        .collection('users')
        .where('role', isEqualTo: 'teknisi')
        .get();
    final list = snap.docs.map((d) {
      final data = d.data();
      data['id'] = d.id;
      return data;
    }).toList();
    list.sort((a, b) {
      final na = (a['nama'] ?? a['name'] ?? '').toString().toLowerCase();
      final nb = (b['nama'] ?? b['name'] ?? '').toString().toLowerCase();
      return na.compareTo(nb);
    });
    return list;
  }
}