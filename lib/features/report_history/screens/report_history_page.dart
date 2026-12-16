import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../reports/models/report_model.dart';
import '../../reports/services/report_service.dart';
import '../../reports/screens/report_detail_page.dart';

class ReportHistoryPage extends StatefulWidget {
  const ReportHistoryPage({super.key});

  @override
  State<ReportHistoryPage> createState() =>
      _ReportHistoryPageState();
}

class _ReportHistoryPageState
    extends State<ReportHistoryPage> {
  final ReportService _reportService = ReportService();

  Stream<List<ReportModel>>? _reportsStream;

  // Warna baru FasPro
  static const primary = Color(0xFF1D4ED8);
  static const primaryDark = Color(0xFF12365A);
  static const ink = Color(0xFF172B45);
  static const muted = Color(0xFF64748B);
  static const background = Color(0xFFF1F6FB);
  static const lightBlue = Color(0xFFE0F2FE);

  String _selectedStatus = 'semua';

  // Pilihan filter khusus tampilan pelapor
  static const Map<String, String> _statusOptions = {
    'semua': 'Semua Status',
    'dikirim': 'Laporan Berhasil Dikirim',
    'diterima': 'Laporan Diterima',
    'ditolak': 'Laporan Ditolak',
    'selesai': 'Perbaikan Selesai',
  };

  @override
  void initState() {
    super.initState();

    final user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      _reportsStream =
          _reportService.getReportsByUser(user.uid);
    }
  }

  // Mengelompokkan status tanpa mengubah Firestore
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

  // Warna indikator status
  Color _getStatusColor(String status) {
    switch (status) {
      case 'dikirim':
        return const Color(0xFFB45309);

      case 'diterima':
        return primary;

      case 'selesai':
        return const Color(0xFF15803D);

      case 'ditolak':
        return const Color(0xFFDC2626);

      default:
        return muted;
    }
  }

  // Ikon berdasarkan kategori kerusakan
  IconData _getCategoryIcon(String kategori) {
    final category = kategori.toLowerCase();

    if (category.contains('ac') ||
        category.contains('pendingin') ||
        category.contains('ventilasi')) {
      return Icons.ac_unit_rounded;
    }

    if (category.contains('komputer') ||
        category.contains('elektronik')) {
      return Icons.computer_rounded;
    }

    if (category.contains('jaringan') ||
        category.contains('internet')) {
      return Icons.wifi_rounded;
    }

    if (category.contains('listrik') ||
        category.contains('lampu') ||
        category.contains('penerangan')) {
      return Icons.lightbulb_outline_rounded;
    }

    if (category.contains('toilet') ||
        category.contains('sanitasi') ||
        category.contains('air')) {
      return Icons.water_drop_outlined;
    }

    if (category.contains('furnitur') ||
        category.contains('meja') ||
        category.contains('kursi')) {
      return Icons.chair_outlined;
    }

    return Icons.build_outlined;
  }

  // Membuka halaman detail laporan
  void _openDetail(ReportModel laporan) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ReportDetailPage(
          report: laporan,
        ),
      ),
    );
  }

  // Kartu laporan yang lebih ringkas
  Widget _buildReportCard(ReportModel laporan) {
    final displayStatus =
        _getDisplayStatus(laporan.status);

    final statusColor =
        _getStatusColor(displayStatus);

    return Card(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(
          color: Color(0xFFE2E8F0),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openDetail(laporan),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment:
                CrossAxisAlignment.center,
            children: [
              // Ikon kategori laporan
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: lightBlue,
                  borderRadius:
                      BorderRadius.circular(12),
                ),
                child: Icon(
                  _getCategoryIcon(laporan.kategori),
                  color: primary,
                  size: 24,
                ),
              ),

              const SizedBox(width: 12),

              // Informasi laporan
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      laporan.judul,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      '${laporan.gedung} • '
                      '${laporan.ruangan}',
                      style: const TextStyle(
                        color: muted,
                        fontSize: 12,
                      ),
                    ),

                    const SizedBox(height: 9),

                    // Badge status laporan
                    Container(
                      padding:
                          const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(
                          alpha: 0.10,
                        ),
                        borderRadius:
                            BorderRadius.circular(6),
                      ),
                      child: Text(
                        _statusOptions[displayStatus] ??
                            'Status belum diketahui',
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              const Icon(
                Icons.chevron_right_rounded,
                color: muted,
                size: 24,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Tampilan ketika laporan kosong
  Widget _buildEmptyState(bool semuaKosong) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: const BoxDecoration(
                color: lightBlue,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.assignment_outlined,
                color: primary,
                size: 38,
              ),
            ),

            const SizedBox(height: 16),

            Text(
              semuaKosong
                  ? 'Belum Ada Laporan'
                  : 'Laporan Tidak Ditemukan',
              style: const TextStyle(
                color: ink,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              semuaKosong
                  ? 'Laporan yang kamu kirim akan '
                      'ditampilkan di sini.'
                  : 'Tidak ada laporan dengan '
                      'status yang dipilih.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: muted,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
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
          'Riwayat Laporan',
          style: TextStyle(
            color: ink,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      body: _reportsStream == null
          ? const Center(
              child: Text(
                'Silakan login terlebih dahulu.',
              ),
            )
          : StreamBuilder<List<ReportModel>>(
              stream: _reportsStream,
              builder: (context, snapshot) {
                // Loading
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: primary,
                    ),
                  );
                }

                // Error
                if (snapshot.hasError) {
                  return const Center(
                    child: Text(
                      'Gagal memuat laporan.',
                      style: TextStyle(color: muted),
                    ),
                  );
                }

                final semuaLaporan =
                    snapshot.data ?? [];

                // Filter berdasarkan status tampilan
                final laporanList = semuaLaporan
                    .where((laporan) {
                  return _selectedStatus == 'semua' ||
                      _getDisplayStatus(laporan.status) ==
                          _selectedStatus;
                }).toList();

                // Urutkan laporan terbaru
                laporanList.sort((a, b) {
                  final tanggalA = a.createdAt ??
                      DateTime.fromMillisecondsSinceEpoch(0);

                  final tanggalB = b.createdAt ??
                      DateTime.fromMillisecondsSinceEpoch(0);

                  return tanggalB.compareTo(tanggalA);
                });

                return Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding:
                          const EdgeInsets.fromLTRB(
                        16, 20, 16, 8,
                      ),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Pantau perkembangan laporanmu.',
                            style: TextStyle(
                              color: muted,
                              fontSize: 14,
                            ),
                          ),

                          const SizedBox(height: 16),

                          // Filter empat status
                          DropdownButtonFormField<String>(
                            initialValue: _selectedStatus,
                            isExpanded: true,
                            dropdownColor: Colors.white,

                            icon: const Icon(
                              Icons.keyboard_arrow_down,
                              color: muted,
                            ),

                            style: const TextStyle(
                              color: ink,
                              fontSize: 14,
                            ),

                            decoration: InputDecoration(
                              labelText: 'Filter Status',
                              labelStyle: const TextStyle(
                                color: muted,
                              ),
                              filled: true,
                              fillColor: Colors.white,

                              prefixIcon: const Icon(
                                Icons.filter_list_rounded,
                                color: primary,
                              ),

                              border: OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: Color(0xFFCBD5E1),
                                ),
                              ),

                              enabledBorder:
                                  OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: Color(0xFFCBD5E1),
                                ),
                              ),

                              focusedBorder:
                                  OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: primary,
                                  width: 1.5,
                                ),
                              ),
                            ),

                            items: _statusOptions.entries
                                .map((item) {
                              return DropdownMenuItem<String>(
                                value: item.key,
                                child: Text(item.value),
                              );
                            }).toList(),

                            onChanged: (value) {
                              if (value != null) {
                                setState(() {
                                  _selectedStatus = value;
                                });
                              }
                            },
                          ),

                          const SizedBox(height: 14),

                          Text(
                            '${laporanList.length} '
                            'laporan ditemukan',
                            style: const TextStyle(
                              color: muted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Daftar riwayat laporan
                    Expanded(
                      child: laporanList.isEmpty
                          ? _buildEmptyState(
                              semuaLaporan.isEmpty,
                            )
                          : ListView.builder(
                              padding:
                                  const EdgeInsets.fromLTRB(
                                16, 8, 16, 16,
                              ),
                              itemCount: laporanList.length,
                              itemBuilder: (context, index) {
                                return _buildReportCard(
                                  laporanList[index],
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