import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/notification_model.dart';
import '../services/notification_service.dart';

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  final _service = NotificationService();
  String? _uid;
  Stream<List<NotificationModel>>? _stream;

  @override
  void initState() {
    super.initState();
    _uid = FirebaseAuth.instance.currentUser?.uid;
    if (_uid != null) _stream = _service.getNotifications(_uid!);
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal memperbarui notifikasi.')),
      );
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Waktu belum tersedia';
    final d = date.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year} • ${two(d.hour)}:${two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Notifikasi')),
      body: _stream == null
          ? const Center(child: Text('Silakan login terlebih dahulu.'))
          : StreamBuilder<List<NotificationModel>>(
              stream: _stream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(child: Text('Gagal memuat notifikasi.'));
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final items = snapshot.data ?? [];
                if (items.isEmpty) {
                  return const Center(child: Text('Belum ada notifikasi.'));
                }
                final unread = items.where((item) => !item.isRead).length;
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Row(
                        children: [
                          Expanded(child: Text('$unread belum dibaca')),
                          TextButton(
                            onPressed: unread == 0 ? null : () => _run(() => _service.markAllAsRead(_uid!)),
                            child: const Text('Tandai semua dibaca'),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final item = items[index];
                          return Card(
                            color: item.isRead ? colors.surface : colors.primary.withValues(alpha: 0.10),
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(16),
                              leading: Icon(Icons.notifications_outlined, color: colors.primary),
                              title: Text(item.title, style: TextStyle(fontWeight: item.isRead ? FontWeight.normal : FontWeight.bold)),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 6),
                                  Text(item.message),
                                  const SizedBox(height: 8),
                                  Text(_formatDate(item.createdAt), style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant)),
                                ],
                              ),
                              trailing: item.isRead ? null : Icon(Icons.circle, size: 10, color: colors.primary),
                              onTap: item.isRead ? null : () => _run(() => _service.markAsRead(item.id)),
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
