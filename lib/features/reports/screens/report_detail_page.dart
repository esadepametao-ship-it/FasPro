import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/report_model.dart';

class ReportDetailPage extends StatefulWidget {
  final ReportModel report;

  const ReportDetailPage({
    super.key,
    required this.report,
  });

  @override
  State<ReportDetailPage> createState() =>
      _ReportDetailPageState();
}

class _ReportDetailPageState
    extends State<ReportDetailPage> {

  // Warna baru FasPro
  static const primary = Color(0xFF1D4ED8);
  static const primaryDark = Color(0xFF12365A);
  static const ink = Color(0xFF172B45);
  static const muted = Color(0xFF64748B);
  static const background = Color(0xFFF1F6FB);
  static const lightBlue = Color(0xFFE0F2FE);
  static const borderColor = Color(0xFFE2E8F0);
  static const inactive = Color(0xFF94A3B8);

  static const success = Color(0xFF15803D);
  static const danger = Color(0xFFDC2626);
  static const warning = Color(0xFFB45309);

  Stream<DocumentSnapshot<Map<String, dynamic>>>?
      _detailStream;

  @override
  void initState() {
    super.initState();

    final reportId = widget.report.id;

    if (reportId != null) {
      _detailStream = FirebaseFirestore.instance
          .collection('reports')
          .doc(reportId)
          .snapshots();
    }
  }

  // Pengelompokan status khusus pelapor
  String _getDisplayStatus(String status) {
    switch (status) {
      case 'menunggu_verifikasi':
        return 'dikirim';

      case 'diverifikasi':
      case 'ditugaskan':
      case 'dikerjakan':
        return 'diterima';

      case 'selesai':
        return 'selesai';

      case 'ditolak':
        return 'ditolak';

      default:
        return 'unknown';
    }
  }

  String _getStatusLabel(String status) {
    switch (_getDisplayStatus(status)) {
      case 'dikirim':
        return 'Laporan Berhasil Dikirim';

      case 'diterima':
        return 'Laporan Diterima';

      case 'selesai':
        return 'Perbaikan Selesai';

      case 'ditolak':
        return 'Laporan Ditolak';

      default:
        return 'Status Belum Diketahui';
    }
  }

  Color _getStatusColor(String status) {
    switch (_getDisplayStatus(status)) {
      case 'dikirim':
        return warning;

      case 'diterima':
        return primary;

      case 'selesai':
        return success;

      case 'ditolak':
        return danger;

      default:
        return muted;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (_getDisplayStatus(status)) {
      case 'dikirim':
        return Icons.send_outlined;

      case 'diterima':
        return Icons.verified_outlined;

      case 'selesai':
        return Icons.check_circle_outline;

      case 'ditolak':
        return Icons.cancel_outlined;

      default:
        return Icons.info_outline;
    }
  }

  String _getStatusDescription(String status) {
    switch (_getDisplayStatus(status)) {
      case 'dikirim':
        return 'Laporanmu berhasil dikirim dan '
            'akan ditinjau oleh admin.';

      case 'diterima':
        return 'Laporanmu telah disetujui '
            'dan akan ditindaklanjuti.';

      case 'selesai':
        return 'Fasilitas yang kamu laporkan '
            'telah selesai diperbaiki.';

      case 'ditolak':
        return 'Laporanmu tidak dapat '
            'ditindaklanjuti.';

      default:
        return 'Informasi status belum tersedia.';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,

      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: primaryDark,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Detail Laporan',
          style: TextStyle(
            color: ink,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      body: _detailStream == null
          ? _buildContent(widget.report, '')
          : StreamBuilder<
              DocumentSnapshot<Map<String, dynamic>>>(
              stream: _detailStream,
              builder: (context, snapshot) {

                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: primary,
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return const Center(
                    child: Text(
                      'Gagal memuat detail laporan.',
                      style: TextStyle(color: muted),
                    ),
                  );
                }

                final data = snapshot.data?.data();

                if (data == null) {
                  return const Center(
                    child: Text(
                      'Laporan tidak ditemukan.',
                      style: TextStyle(color: muted),
                    ),
                  );
                }

                final report = ReportModel.fromMap(
                  data,
                  documentId: snapshot.data!.id,
                );

                final alasanPenolakan =
                    data['alasanPenolakan']
                        ?.toString() ?? '';

                return _buildContent(
                  report,
                  alasanPenolakan,
                );
              },
            ),
    );
  }

  // Isi halaman detail laporan
  Widget _buildContent(
    ReportModel report,
    String alasanPenolakan,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          // Status utama laporan
          _buildStatus(report.status),

          const SizedBox(height: 16),

          // Alasan penolakan
          if (report.status == 'ditolak') ...[
            _buildSection(
              title: 'Alasan Penolakan',
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: danger.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline,
                      color: danger,
                      size: 20,
                    ),
                    const SizedBox(width: 10),

                    Expanded(
                      child: Text(
                        alasanPenolakan.trim().isNotEmpty
                            ? alasanPenolakan
                            : 'Alasan penolakan belum tersedia.',
                        style: const TextStyle(
                          color: danger,
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),
          ],

          // Timeline perkembangan
          _buildSection(
            title: 'Perkembangan Laporan',
            child: _buildTimeline(report),
          ),

          const SizedBox(height: 16),

          // Informasi laporan
          _buildSection(
            title: 'Informasi Laporan',

            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [

                Text(
                  report.judul,
                  style: const TextStyle(
                    color: ink,
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 12),

                const Divider(
                  color: borderColor,
                  height: 1,
                ),

                const SizedBox(height: 16),

                _detailItem(
                  Icons.category_outlined,
                  'Kategori',
                  report.kategori,
                ),

                _detailItem(
                  Icons.school_outlined,
                  'Fakultas',
                  report.fakultas,
                ),

                _detailItem(
                  Icons.apartment_outlined,
                  'Gedung',
                  report.gedung,
                ),

                _detailItem(
                  Icons.layers_outlined,
                  'Lantai',
                  report.lantai,
                ),

                _detailItem(
                  Icons.location_on_outlined,
                  'Ruangan',
                  report.ruangan,
                ),

                _detailItem(
                  Icons.calendar_today_outlined,
                  'Waktu Pengiriman',
                  report.createdAt != null
                      ? _formatDate(report.createdAt!)
                      : 'Tanggal tidak tersedia',
                  isLast: true,
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Deskripsi laporan
          _buildSection(
            title: 'Deskripsi',
            child: Text(
              report.deskripsi.trim().isNotEmpty
                  ? report.deskripsi
                  : 'Tidak ada deskripsi.',
              style: const TextStyle(
                color: ink,
                fontSize: 14,
                height: 1.6,
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Foto bukti laporan
          _buildSection(
            title: 'Foto Bukti Laporan',
            child: _buildPhotos(report.fotoUrl),
          ),

          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // Kartu status utama
  Widget _buildStatus(String status) {
    final statusColor = _getStatusColor(status);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: statusColor.withValues(alpha: 0.15),
        ),
      ),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              _getStatusIcon(status),
              color: statusColor,
              size: 28,
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [

                const Text(
                  'Status Laporan',
                  style: TextStyle(
                    color: muted,
                    fontSize: 12,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  _getStatusLabel(status),
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 7),

                Text(
                  _getStatusDescription(status),
                  style: const TextStyle(
                    color: ink,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Kartu setiap bagian informasi
  Widget _buildSection({
    required String title,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          Text(
            title,
            style: const TextStyle(
              color: ink,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 16),

          child,
        ],
      ),
    );
  }

  // Informasi detail dengan ikon
  Widget _detailItem(
    IconData icon,
    String title,
    String value, {
    bool isLast = false,
  }) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: isLast ? 0 : 16,
      ),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: lightBlue,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color: primary,
              size: 20,
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [

                Text(
                  title,
                  style: const TextStyle(
                    color: muted,
                    fontSize: 12,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  value.trim().isNotEmpty
                      ? value
                      : '-',
                  style: const TextStyle(
                    color: ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Foto kerusakan
  Widget _buildPhotos(String? fotoUrl) {
    if (fotoUrl == null || fotoUrl.trim().isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Column(
          children: [

            Icon(
              Icons.image_not_supported_outlined,
              color: inactive,
              size: 42,
            ),

            SizedBox(height: 10),

            Text(
              'Belum ada foto bukti.',
              style: TextStyle(
                color: muted,
                fontSize: 13,
              ),
            ),
          ],
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),

      child: Image.network(
        fotoUrl.trim(),
        width: double.infinity,
        height: 220,
        fit: BoxFit.cover,

        loadingBuilder: (
          context,
          child,
          loadingProgress,
        ) {
          if (loadingProgress == null) {
            return child;
          }

          return const SizedBox(
            height: 220,
            child: Center(
              child: CircularProgressIndicator(
                color: primary,
              ),
            ),
          );
        },

        errorBuilder: (
          context,
          error,
          stackTrace,
        ) {
          return Container(
            height: 150,
            color: background,
            child: const Center(
              child: Text(
                'Foto gagal dimuat.',
                style: TextStyle(color: muted),
              ),
            ),
          );
        },
      ),
    );
  }

  // Timeline sederhana khusus pelapor
  Widget _buildTimeline(ReportModel report) {
    final status = _getDisplayStatus(report.status);

    final bool diterima =
        status == 'diterima' || status == 'selesai';

    final bool selesai = status == 'selesai';

    final bool ditolak = status == 'ditolak';

    return Column(
      children: [

        // Tahap 1: laporan berhasil dikirim
        _timelineItem(
          title: 'Laporan Berhasil Dikirim',

          subtitle: report.createdAt != null
              ? _formatDate(report.createdAt!)
              : 'Laporan berhasil masuk ke sistem.',

          color: primary,
          icon: Icons.check_circle,
          isLast: status == 'unknown',
        ),

        // Jalur laporan ditolak
        if (ditolak)
          _timelineItem(
            title: 'Laporan Ditolak',
            subtitle: 'Laporan tidak disetujui admin.',
            color: danger,
            icon: Icons.cancel,
            isLast: true,
          )

        // Jalur laporan diterima
        else if (status != 'unknown') ...[

          _timelineItem(
            title: 'Laporan Diterima',

            subtitle: diterima
                ? 'Laporan telah disetujui '
                    'dan akan ditindaklanjuti.'
                : 'Menunggu persetujuan admin.',

            color: diterima ? primary : inactive,

            icon: diterima
                ? Icons.check_circle
                : Icons.radio_button_unchecked,

            isLast: false,
          ),

          _timelineItem(
            title: 'Perbaikan Selesai',

            subtitle: selesai
                ? 'Fasilitas telah selesai diperbaiki.'
                : diterima
                    ? 'Menunggu penyelesaian perbaikan.'
                    : 'Belum tercapai.',

            color: selesai ? success : inactive,

            icon: selesai
                ? Icons.check_circle
                : Icons.radio_button_unchecked,

            isLast: true,
          ),
        ],
      ],
    );
  }

  // Komponen setiap tahapan timeline
  Widget _timelineItem({
    required String title,
    required String subtitle,
    required Color color,
    required IconData icon,
    required bool isLast,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          SizedBox(
            width: 28,
            child: Column(
              children: [

                Icon(
                  icon,
                  color: color,
                  size: 24,
                ),

                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: borderColor,
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                bottom: isLast ? 0 : 24,
              ),

              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [

                  Text(
                    title,
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: muted,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Format tanggal Indonesia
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

    return '${date.day} '
        '${months[date.month - 1]} '
        '${date.year}';
  }
}