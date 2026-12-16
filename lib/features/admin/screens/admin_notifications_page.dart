import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:faspro/core/theme/app_colors.dart';
import 'package:faspro/features/notifications/models/notification_model.dart';
import 'package:faspro/features/notifications/services/notification_service.dart';

class AdminNotificationsPage extends StatelessWidget {
  const AdminNotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final service = NotificationService();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primaryDark,
        foregroundColor: AppColors.white,
        elevation: 0,
        title: const Text('Notifikasi',
            style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          if (uid != null)
            TextButton(
              onPressed: () => service.markAllAsRead(uid),
              child: const Text('Tandai semua dibaca',
                  style: TextStyle(color: Colors.white, fontSize: 12)),
            ),
        ],
      ),
      body: uid == null
          ? const Center(child: Text('Belum login'))
          : StreamBuilder<List<NotificationModel>>(
              stream: service.getNotifications(uid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }
                final items = snapshot.data ?? [];
                if (items.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.notifications_off_outlined,
                            size: 64, color: AppColors.muted),
                        const SizedBox(height: 12),
                        const Text('Belum ada notifikasi.',
                            style: TextStyle(color: AppColors.muted)),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  itemBuilder: (context, i) {
                    final n = items[i];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: n.isRead
                            ? AppColors.white
                            : AppColors.lightGreen,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.03),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor:
                              AppColors.primary.withOpacity(0.15),
                          child: Icon(
                            n.isRead
                                ? Icons.notifications_none
                                : Icons.notifications_active,
                            color: AppColors.primary,
                            size: 20,
                          ),
                        ),
                        title: Text(n.title,
                            style: TextStyle(
                                fontWeight: n.isRead
                                    ? FontWeight.normal
                                    : FontWeight.bold,
                                fontSize: 14,
                                color: AppColors.ink)),
                        subtitle: Text(n.message,
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.muted)),
                        onTap: () async {
                          if (!n.isRead) {
                            await service.markAsRead(n.id);
                          }
                        },
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}