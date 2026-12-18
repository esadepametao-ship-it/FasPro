
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../screens/notification_page.dart';
import '../services/notification_service.dart';

class NotificationBadge extends StatefulWidget {
  final VoidCallback? onPressed;

  const NotificationBadge({
    super.key,
    this.onPressed,
  });

  @override
  State<NotificationBadge> createState() =>
      _NotificationBadgeState();
}

class _NotificationBadgeState
    extends State<NotificationBadge> {

  Stream<int>? _unreadStream;

  @override
  void initState() {
    super.initState();

    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid != null) {
      _unreadStream =
          NotificationService().getUnreadCount(uid);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<int>(
      stream: _unreadStream,
      builder: (context, snapshot) {
        final count = snapshot.data ?? 0;

        return IconButton(
          tooltip: snapshot.hasError
              ? 'Notifikasi (jumlah belum tersedia)'
              : 'Notifikasi',

          onPressed: widget.onPressed ?? () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const NotificationPage(),
              ),
            );
          },

          icon: Badge(
            isLabelVisible:
                !snapshot.hasError && count > 0,

            label: Text(
              count > 99 ? '99+' : '$count',
            ),

            child: const Icon(
              Icons.notifications_outlined,
            ),
          ),
        );
      },
    );
  }
}
