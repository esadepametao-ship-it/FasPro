import 'package:flutter/material.dart';

import '../models/report_model.dart';

class ReportDetailPage extends StatelessWidget {
  final ReportModel report;

  const ReportDetailPage({
    super.key,
    required this.report,
  });

  static const Color primaryGreen = Color(0xFF2E7D32);
  static const Color backgroundColor = Color(0xFFF7F9F7);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black87,
        title: const Text(
          'Detail Laporan',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStatus(),
            const SizedBox(height: 20),

            _buildSection(
              title: 'Informasi Laporan',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _detailItem('Judul Laporan', report.judul),
                  _detailItem('Kategori', report.kategori),
                  _detailItem('Gedung', report.gedung),
                  _detailItem('Ruangan', report.ruangan),
                ],
              ),
            ),

            const SizedBox(height: 16),

            _buildSection(
              title: 'Deskripsi',
              child: Text(
                report.deskripsi,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.6,
                  color: Colors.black87,
                ),
              ),
            ),

            const SizedBox(height: 16),

            _buildSection(
              title: 'Foto Bukti Laporan',
              child: _buildPhotos(),
            ),

            const SizedBox(height: 16),

            _buildSection(
              title: 'Waktu Pengiriman',
              child: Text(
                report.createdAt != null
                    ? _formatDate(report.createdAt!)
                    : 'Tanggal tidak tersedia',
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.black87,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // STATUS LAPORAN
  Widget _buildStatus() {
    final status = report.status;

    Color statusColor;
    IconData statusIcon;

    switch (status) {
      case 'menunggu_verifikasi':
        statusColor = Colors.orange;
        statusIcon = Icons.hourglass_empty_rounded;
        break;

      case 'ditugaskan':
        statusColor = Colors.blue;
        statusIcon = Icons.assignment_ind_outlined;
        break;

      case 'dikerjakan':
        statusColor = Colors.deepPurple;
        statusIcon = Icons.build_circle_outlined;
        break;

      case 'selesai':
        statusColor = primaryGreen;
        statusIcon = Icons.check_circle_outline;
        break;

      default:
        statusColor = Colors.grey;
        statusIcon = Icons.info_outline;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: statusColor.withOpacity(0.10),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(
            statusIcon,
            color: statusColor,
            size: 30,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Status Laporan',
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  status.replaceAll('_', ' ').toUpperCase(),
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // SECTION CARD
  Widget _buildSection({
    required String title,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  // DETAIL ITEM
  Widget _detailItem(String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value.isNotEmpty ? value : '-',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // FOTO BUKTI
  Widget _buildPhotos() {
    // Periksa nama field foto di ReportModel.
    // Bagian ini perlu disesuaikan jika model memakai
    // List<String> fotoUrls, bukan fotoUrl.

    return const Text(
      'Foto bukti belum dikonfigurasi.',
      style: TextStyle(
        color: Colors.grey,
        fontSize: 13,
      ),
    );
  }

  // FORMAT TANGGAL
  String _formatDate(DateTime date) {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}
