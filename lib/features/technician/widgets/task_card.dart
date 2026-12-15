import 'package:flutter/material.dart';
import '../models/report.dart';
import '../theme/technician_colors.dart';
import 'status_badge.dart';

class TaskCard extends StatelessWidget {
  final TechnicianReport report;
  final VoidCallback onTap;
  const TaskCard({super.key, required this.report, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      color: TechnicianColors.white,
      child: ListTile(
        onTap: onTap,
        title: Text(
          report.judul,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: TechnicianColors.ink,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            '${report.gedung} • ${report.ruangan}',
            style: const TextStyle(color: TechnicianColors.muted),
          ),
        ),
        trailing: StatusBadge(status: report.status),
      ),
    );
  }
}