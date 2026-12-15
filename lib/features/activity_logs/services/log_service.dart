import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class LogService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<void> catatLog({
    required String aksi,
    required String laporanId,
    required String detail,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;
      await _db.collection('log_aktivitas').add({
        'adminId': user.uid,
        'adminEmail': user.email,
        'aksi': aksi,
        'laporanId': laporanId,
        'detail': detail,
        'waktu': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Gagal catat log: $e');
    }
  }
}