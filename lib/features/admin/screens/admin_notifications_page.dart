import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:faspro/core/theme/app_colors.dart';
import 'package:faspro/features/notifications/models/notification_model.dart';
import 'package:faspro/features/notifications/services/notification_service.dart';
import 'admin_detail_laporan_page.dart';

class AdminNotificationsPage extends StatefulWidget {
  const AdminNotificationsPage({super.key});

  @override
  State<AdminNotificationsPage> createState() =>
      _AdminNotificationsPageState();
}

class _AdminNotificationsPageState extends State<AdminNotificationsPage> {
  String _filter = 'semua'; // semua | belum

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final service = NotificationService();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primaryDark,
        foregroundColor: AppColors.white,
        elevation: 0,
        title: const Text('Notifikasi',
            style: TextStyle(fontWeight: FontWeight.bold)),
        // actions: [
        //   if (uid != null)
        //     // TextButton(
        //     //   onPressed: () => service.markAllAsRead(uid),
        //     //   child: const Text('Tandai semua',
        //     //       style: TextStyle(color: Colors.white, fontSize: 12)),
        //     // ),
        // ],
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

                final all = snapshot.data ?? [];
                final unreadCount = all.where((n) => !n.isRead).length;
                final items = _filter == 'belum'
                    ? all.where((n) => !n.isRead).toList()
                    : all;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ===== HEADER: belum dibaca + tombol =====
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '$unreadCount belum dibaca',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => service.markAllAsRead(uid),
                            child: const Text(
                              'Tandai semua dibaca',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // ===== FILTER CHIP =====
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                      child: Row(
                        children: [
                          _chip('Semua', 'semua'),
                          const SizedBox(width: 10),
                          _chip('Belum dibaca', 'belum'),
                        ],
                      ),
                    ),

                    const SizedBox(height: 8),

                    // ===== LIST NOTIFIKASI =====
                    Expanded(
                      child: items.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(20),
                                    decoration: const BoxDecoration(
                                      color: AppColors.lightGreen,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.notifications_off_outlined,
                                      size: 42,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Text(
                                    _filter == 'belum'
                                        ? 'Tidak ada notifikasi belum dibaca.'
                                        : 'Belum ada notifikasi.',
                                    style: const TextStyle(
                                      color: AppColors.ink,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(
                                  16, 8, 16, 24),
                              itemCount: items.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 18),
                              itemBuilder: (context, i) {
                                final n = items[i];
                                return Container(
                                  decoration: BoxDecoration(
                                    color: n.isRead
                                        ? Colors.white
                                        : AppColors.lightGreen,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: n.isRead
                                          ? AppColors.lightGreen
                                          : AppColors.primary
                                              .withOpacity(0.3),
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black
                                            .withOpacity(0.03),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(16),
                                   
onTap: () async {
  try {
    // Tandai notifikasi sudah dibaca
    if (!n.isRead) {
      await service.markAsRead(n.id);
    }

    if (!mounted) return;

    // Buka detail laporan
    if (n.reportId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ID laporan tidak ditemukan.'),
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AdminDetailLaporanPage(
          laporanId: n.reportId,
        ),
      ),
    );
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Gagal membuka laporan: $e'),
      ),
    );
  }
},

                                    child: Padding(
                                      padding: const EdgeInsets.all(18),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            padding:
                                                const EdgeInsets.all(10),
                                            decoration: BoxDecoration(
                                              color: AppColors.primary
                                                  .withOpacity(0.12),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: Icon(
                                              n.isRead
                                                  ? Icons.notifications_none
                                                  : Icons
                                                      .notifications_active,
                                              color: AppColors.primary,
                                              size: 22,
                                            ),
                                          ),
                                          const SizedBox(width: 16),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  n.title,
                                                  style: TextStyle(
                                                    fontWeight: n.isRead
                                                        ? FontWeight.w500
                                                        : FontWeight.bold,
                                                    fontSize: 15,
                                                    color: AppColors.ink,
                                                  ),
                                                ),
                                                const SizedBox(height: 8),
                                                Text(
                                                  n.message,
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    color: AppColors.muted,
                                                    height: 1.5,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          if (!n.isRead)
                                            Container(
                                              margin:
                                                  const EdgeInsets.only(
                                                      left: 8),
                                              width: 8,
                                              height: 8,
                                              decoration:
                                                  const BoxDecoration(
                                                color: AppColors.primary,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
    );
  }

  Widget _chip(String label, String value) {
    final selected = _filter == value;
    return GestureDetector(
      onTap: () => setState(() => _filter = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: selected
                ? AppColors.primary
                : AppColors.lightGreen,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.ink,
          ),
        ),
      ),
    );
  }
}