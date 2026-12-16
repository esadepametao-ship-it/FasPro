import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/notification_model.dart';

class NotificationService {
  final _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _db.collection('notifications');

  // Dipanggil setelah tindakan terhadap laporan berhasil.
  // Pengiriman lintas pengguna memerlukan otorisasi backend/rules tim.
  Future<void> kirimNotifikasi({
    required String userId,
    required String role,
    required String title,
    required String message,
    required String reportId,
  }) async {
    final sender = FirebaseAuth.instance.currentUser;
    if (sender == null) throw StateError('Silakan login terlebih dahulu.');
    if (userId.trim().isEmpty) throw ArgumentError('UID penerima wajib diisi.');
    await _collection.add({
      'userId': userId,
      'role': role,
      'title': title,
      'message': message,
      'reportId': reportId,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
      'senderId': sender.uid,
    });
  }

  Stream<List<NotificationModel>> getNotifications(String uid) {
    return _collection.where('userId', isEqualTo: uid).snapshots().map((snapshot) {
      final items = snapshot.docs.map(NotificationModel.fromFirestore).toList();
      final epoch = DateTime.fromMillisecondsSinceEpoch(0);
      items.sort((a, b) => (b.createdAt ?? epoch).compareTo(a.createdAt ?? epoch));
      return items;
    });
  }

  Stream<int> getUnreadCount(String uid) => getNotifications(uid)
      .map((items) => items.where((item) => !item.isRead).length);

  Future<void> markAsRead(String id) async {
    await _collection.doc(id).update({'isRead': true});
  }

  Future<void> markAllAsRead(String uid) async {
    final snapshot = await _collection.where('userId', isEqualTo: uid).get();
    final unread = snapshot.docs.where((doc) => doc.data()['isRead'] != true).toList();
    for (var i = 0; i < unread.length; i += 400) {
      final batch = _db.batch();
      for (final doc in unread.skip(i).take(400)) {
        batch.update(doc.reference, {'isRead': true});
      }
      await batch.commit();
    }
  }
}
