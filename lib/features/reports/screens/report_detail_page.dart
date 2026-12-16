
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

  Stream<DocumentSnapshot<Map<String, dynamic>>>?
      _detailStream;

  @override
  void initState() {
    super.initState();

    final reportId = widget.report.id;

    // Mendengarkan perubahan detail laporan
    if (reportId != null) {
      _detailStream = FirebaseFirestore.instance
          .collection('reports')
          .doc(reportId)
          .snapshots();
    }
  }

  // Menentukan warna status
  Color _getStatusColor(String status) {
    switch (status) {
      case 'menunggu_verifikasi':
        return Colors.orange.shade800;

      case 'diverifikasi':
        return Colors.blue.shade700;

      case 'ditugaskan':
        return Colors.lightBlue.shade800;

      case 'dikerjakan':
        return Colors.deepPurple;

      case 'selesai':
        return Colors.green.shade700;

      case 'ditolak':
        return Colors.red.shade700;

      default:
        return Colors.grey;
    }
  }

  // Menentukan nama status
  String _getStatusLabel(String status) {
    switch (status) {
      case 'menunggu_verifikasi':
        return 'Menunggu Verifikasi';

      case 'diverifikasi':
        return 'Diverifikasi';

      case 'ditugaskan':
        return 'Ditugaskan';

      case 'dikerjakan':
        return 'Dikerjakan';

      case 'selesai':
        return 'Selesai';

      case 'ditolak':
        return 'Ditolak';

      default:
        return status.replaceAll('_', ' ');
    }
  }

  // Menentukan ikon status
  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'menunggu_verifikasi':
        return Icons.hourglass_empty_rounded;

      case 'diverifikasi':
        return Icons.verified_outlined;

      case 'ditugaskan':
        return Icons.assignment_ind_outlined;

      case 'dikerjakan':
        return Icons.build_circle_outlined;

      case 'selesai':
        return Icons.check_circle_outline;

      case 'ditolak':
        return Icons.cancel_outlined;

      default:
        return Icons.info_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Detail Laporan',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: _detailStream == null
          ? _buildContent(widget.report, '')
          : StreamBuilder<
              DocumentSnapshot<Map<String, dynamic>>>(
              stream: _detailStream,
              builder: (context, snapshot) {

                // Loading
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                // Error
                if (snapshot.hasError) {
                  return const Center(
                    child: Text(
                      'Gagal memuat detail laporan.',
                    ),
                  );
                }

                final data = snapshot.data?.data();

                if (data == null) {
                  return const Center(
                    child: Text('Laporan tidak ditemukan.'),
                  );
                }

                final report = ReportModel.fromMap(
                  data,
                  documentId: snapshot.data!.id,
                );

                // Membaca alasan penolakan dari Firestore
                final alasanPenolakan =
                    data['alasanPenolakan']?.toString() ?? '';

                return _buildContent(
                  report,
                  alasanPenolakan,
                );
              },
            ),
    );
  }

  // Isi halaman detail
  Widget _buildContent(
    ReportModel report,
    String alasanPenolakan,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          _buildStatus(report.status),

          const SizedBox(height: 20),

          // Alasan penolakan
          if (report.status == 'ditolak') ...[
            _buildSection(
              title: 'Alasan Penolakan',
              child: Text(
                alasanPenolakan.trim().isNotEmpty
                    ? alasanPenolakan
                    : 'Alasan penolakan belum tersedia.',
                style: TextStyle(
                  color: Colors.red.shade700,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
            ),

            const SizedBox(height: 16),
          ],

          // Informasi laporan
          _buildSection(
            title: 'Informasi Laporan',

            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                _detailItem(
                  'Judul Laporan',
                  report.judul,
                ),

                _detailItem(
                  'Kategori',
                  report.kategori,
                ),

                _detailItem(
                  'Fakultas',
                  report.fakultas,
                ),

                _detailItem(
                  'Gedung',
                  report.gedung,
                ),

                _detailItem(
                  'Lantai',
                  report.lantai,
                ),

                _detailItem(
                  'Ruangan',
                  report.ruangan,
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Deskripsi laporan
          _buildSection(
            title: 'Deskripsi',
            child: Text(
              report.deskripsi,
              style: const TextStyle(
                fontSize: 14,
                height: 1.6,
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Foto bukti
          _buildSection(
            title: 'Foto Bukti Laporan',
            child: _buildPhotos(report.fotoUrl),
          ),

          const SizedBox(height: 16),

          // Timeline laporan
          _buildSection(
            title: 'Perkembangan Laporan',
            child: _buildTimeline(report),
          ),

          const SizedBox(height: 16),

          // Tanggal laporan
          _buildSection(
            title: 'Waktu Pengiriman',
            child: Text(
              report.createdAt != null
                  ? _formatDate(report.createdAt!)
                  : 'Tanggal tidak tersedia',

              style: const TextStyle(
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Tampilan status laporan
  Widget _buildStatus(String status) {
    final statusColor = _getStatusColor(status);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
      ),

      child: Row(
        children: [

          Icon(
            _getStatusIcon(status),
            color: statusColor,
            size: 30,
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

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
                  _getStatusLabel(status),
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

  // Section card
  Widget _buildSection({
    required String title,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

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

  // Informasi detail
  Widget _detailItem(String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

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

  // Menampilkan foto dari URL
  Widget _buildPhotos(String? fotoUrl) {

    if (fotoUrl == null || fotoUrl.trim().isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),

        decoration: BoxDecoration(
          color: Colors.grey.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
        ),

        child: const Column(
          children: [

            Icon(
              Icons.image_not_supported_outlined,
              color: Colors.grey,
              size: 45,
            ),

            SizedBox(height: 8),

            Text(
              'Belum ada foto bukti.',
              style: TextStyle(
                color: Colors.grey,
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
        fotoUrl,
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
              child: CircularProgressIndicator(),
            ),
          );
        },

        errorBuilder: (
          context,
          error,
          stackTrace,
        ) {
          return const SizedBox(
            height: 150,

            child: Center(
              child: Text(
                'Foto gagal dimuat.',
                style: TextStyle(
                  color: Colors.grey,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // Timeline perkembangan laporan
  Widget _buildTimeline(ReportModel report) {

    final primaryColor =
        Theme.of(context).colorScheme.primary;

    final List<String> tahapan = [
      'menunggu_verifikasi',
      'diverifikasi',
      'ditugaskan',
      'dikerjakan',
      'selesai',
    ];

    final statusIndex =
        tahapan.indexOf(report.status);

    return Column(
      children: [

        // Laporan pertama kali dikirim
        _timelineItem(
          title: 'Laporan Dikirim',
          subtitle: report.createdAt != null
              ? _formatDate(report.createdAt!)
              : 'Tanggal tidak tersedia',

          color: primaryColor,
          icon: Icons.check_circle,
          isLast: false,
        ),

        // Jika laporan ditolak
        if (report.status == 'ditolak')
          _timelineItem(
            title: 'Laporan Ditolak',
            subtitle: 'Laporan tidak disetujui admin.',
            color: Colors.red,
            icon: Icons.cancel,
            isLast: true,
          )

        // Jika laporan tidak ditolak
        else
          ...List.generate(tahapan.length, (index) {

            final selesai = index < statusIndex;

            final aktif = index == statusIndex;

            final tahapTerakhir =
                index == tahapan.length - 1;

            final Color warna;

            final IconData ikon;

            final String keterangan;

            if (selesai ||
                (aktif && report.status == 'selesai')) {

              warna = primaryColor;
              ikon = Icons.check_circle;
              keterangan = 'Tahap tercapai';

            } else if (aktif) {

              warna = _getStatusColor(report.status);
              ikon = _getStatusIcon(report.status);
              keterangan = 'Status saat ini';

            } else {

              warna = Colors.grey;
              ikon = Icons.radio_button_unchecked;
              keterangan = 'Belum tercapai';
            }

            return _timelineItem(
              title: _getStatusLabel(tahapan[index]),
              subtitle: keterangan,
              color: warna,
              icon: ikon,
              isLast: tahapTerakhir,
            );
          }),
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
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [

          SizedBox(
            width: 30,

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
                      color: Colors.grey.shade300,
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(
                bottom: 22,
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

                  const SizedBox(height: 4),

                  Text(
                    subtitle,

                    style: const TextStyle(
                      color: Colors.grey,
                      fontSize: 12,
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

  // Format tanggal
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
