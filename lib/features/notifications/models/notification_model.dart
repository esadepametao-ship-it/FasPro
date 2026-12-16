import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationModel {
  final String id;
  final String userId;
  final String role;
  final String title;
  final String message;
  final String reportId;
  final bool isRead;
  final DateTime? createdAt;

  const NotificationModel({
    required this.id,
    required this.userId,
    required this.role,
    required this.title,
    required this.message,
    required this.reportId,
    required this.isRead,
    this.createdAt,
  });

  factory NotificationModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    final timestamp = data['createdAt'];
    return NotificationModel(
      id: doc.id,
      userId: data['userId'] as String? ?? '',
      role: data['role'] as String? ?? '',
      title: data['title'] as String? ?? '',
      message: data['message'] as String? ?? '',
      reportId: data['reportId'] as String? ?? '',
      isRead: data['isRead'] == true,
      createdAt: timestamp is Timestamp ? timestamp.toDate() : null,
    );
  }
}
