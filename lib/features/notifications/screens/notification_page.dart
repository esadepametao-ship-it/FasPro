
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:faspro/core/theme/app_colors.dart';

import '../models/notification_model.dart';
import '../services/notification_service.dart';

class NotificationPage extends StatefulWidget {
  final bool showAppBar;
  final Future<void> Function(NotificationModel)? onOpenNotification;

  const NotificationPage({
    super.key,
    this.showAppBar = true,
    this.onOpenNotification,
  });

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  final _service = NotificationService();

  String? _uid;
  Stream<List<NotificationModel>>? _stream;

  // Filter tampilan notifikasi
  bool _onlyUnread = false;

  @override
  void initState() {
    super.initState();

    _uid = FirebaseAuth.instance.currentUser?.uid;

    if (_uid != null) {
      _stream = _service.getNotifications(_uid!);
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal memperbarui notifikasi.'),
        ),
      );
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Waktu belum tersedia';

    final d = date.toLocal();

    String two(int n) => n.toString().padLeft(2, '0');

    return '${two(d.day)}/${two(d.month)}/${d.year}'
        ' • ${two(d.hour)}:${two(d.minute)}';
  }

  // TOMBOL FILTER
  Widget _filterButton(String label, bool unreadOnly) {
    final selected = _onlyUnread == unreadOnly;

    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      selectedColor: AppColors.primary,
      backgroundColor: Colors.white,
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppColors.ink,
        fontWeight: FontWeight.w500,
        fontSize: 13,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(30),
        side: BorderSide(
          color: selected
              ? AppColors.primary
              : const Color(0xFFE2E8F0),
        ),
      ),
      onSelected: (_) {
        setState(() {
          _onlyUnread = unreadOnly;
        });
      },
    );
  }

  // TAMPILAN NOTIFIKASI KOSONG
  Widget _emptyState(String message) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: const BoxDecoration(
              color: Color(0xFFE0F2FE),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.notifications_none_rounded,
              size: 42,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: widget.showAppBar
    ? AppBar(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.ink,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Notifikasi',
          style: TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
      )
    : null,
      body: _stream == null
          ? const Center(
              child: Text('Silakan login terlebih dahulu.'),
            )
          : StreamBuilder<List<NotificationModel>>(
              stream: _stream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Gagal memuat notifikasi.'),
                  );
                }

                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final items = snapshot.data ?? [];

                final unread = items
                    .where((item) => !item.isRead)
                    .length;

                // Filter hanya di sisi tampilan
                final visibleItems = _onlyUnread
                    ? items.where((item) => !item.isRead).toList()
                    : items;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // JUMLAH DAN TANDAI SEMUA DIBACA
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        16, 12, 16, 0,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '$unread belum dibaca',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: unread == 0
                                ? null
                                : () => _run(
                                      () => _service
                                          .markAllAsRead(_uid!),
                                    ),
                            child: const Text(
                              'Tandai semua dibaca',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // FILTER NOTIFIKASI
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                      ),
                      child: Wrap(
                        spacing: 8,
                        children: [
                          _filterButton('Semua', false),
                          _filterButton('Belum dibaca', true),
                        ],
                      ),
                    ),

                    const SizedBox(height: 8),

                    // DAFTAR NOTIFIKASI
                    Expanded(
                      child: visibleItems.isEmpty
                          ? _emptyState(
                              _onlyUnread
                                  ? 'Tidak ada notifikasi belum dibaca.'
                                  : 'Belum ada notifikasi.',
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: visibleItems.length,
                              itemBuilder: (context, index) {
                                final item = visibleItems[index];

                                return Card(
                                  elevation: 0,
                                  surfaceTintColor: Colors.transparent,
                                  color: item.isRead
                                      ? Colors.white
                                      : const Color(0xFFE0F2FE),
                                  margin: const EdgeInsets.only(
                                    bottom: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.circular(14),
                                    side: BorderSide(
                                      color: item.isRead
                                          ? const Color(0xFFE2E8F0)
                                          : const Color(0xFFBFDBFE),
                                    ),
                                  ),
                                  child: ListTile(
                                    contentPadding:
                                        const EdgeInsets.all(14),

                                    leading: Container(
                                      padding:
                                          const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary
                                            .withValues(alpha: 0.10),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        item.isRead
                                            ? Icons.notifications_outlined
                                            : Icons.notifications_active_outlined,
                                        color: AppColors.primary,
                                        size: 21,
                                      ),
                                    ),

                                    title: Text(
                                      item.title,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: AppColors.ink,
                                        fontWeight: item.isRead
                                            ? FontWeight.w500
                                            : FontWeight.w600,
                                      ),
                                    ),

                                    subtitle: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const SizedBox(height: 6),
                                        Text(
                                          item.message,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            height: 1.4,
                                            color: AppColors.muted,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          _formatDate(item.createdAt),
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppColors.muted,
                                          ),
                                        ),
                                      ],
                                    ),

                                    trailing: item.isRead
                                        ? null
                                        : const Icon(
                                            Icons.circle,
                                            size: 8,
                                            color: AppColors.primary,
                                          ),

                                   onTap: item.isRead && widget.onOpenNotification == null
    ? null
    : () async {
        if (!item.isRead) {
          await _run(
            () => _service.markAsRead(item.id),
          );
        }

        if (!mounted) return;

        await widget.onOpenNotification?.call(item);
      },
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
}
