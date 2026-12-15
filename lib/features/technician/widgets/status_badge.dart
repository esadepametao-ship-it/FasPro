
import 'package:flutter/material.dart';

class StatusBadge extends StatelessWidget {
  final String status;

  const StatusBadge({
    super.key,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      'ditugaskan' => (
          'Ditugaskan',
          const Color(0xFFB45309)
        ),
      'dikerjakan' => (
          'Dikerjakan',
          const Color(0xFF2563EB)
        ),
      'selesai' => (
          'Selesai',
          const Color(0xFF15803D)
        ),
      _ => (status, Colors.grey),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
