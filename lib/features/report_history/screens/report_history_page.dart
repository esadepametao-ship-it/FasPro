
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

  // Status filter yang sedang dipilih
  String _selectedStatus = 'semua';

  // Daftar pilihan filter
  final Map<String, String> _statusOptions = {
    'semua': 'Semua Status',
    'menunggu_verifikasi': 'Menunggu Verifikasi',
    'diverifikasi': 'Diverifikasi',
    'ditugaskan': 'Ditugaskan',
    'dikerjakan': 'Dikerjakan',
    'selesai': 'Selesai',
    'ditolak': 'Ditolak',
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

  // Menentukan warna berdasarkan status laporan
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

  // Membuka detail laporan
  void _openPreview(ReportModel laporan) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ReportDetailPage(
          report: laporan,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor =
        Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Laporan'),
      ),

      body: _reportsStream == null
          ? const Center(
              child: Text('Silakan login terlebih dahulu.'),
            )
          : StreamBuilder<List<ReportModel>>(
              stream: _reportsStream,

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
                    child: Text('Gagal memuat laporan.'),
                  );
                }

                final semuaLaporan = snapshot.data ?? [];

                // Menyaring laporan berdasarkan filter
                final laporanList =
                    _selectedStatus == 'semua'
                        ? semuaLaporan.toList()
                        : semuaLaporan.where((laporan) {
                            return laporan.status ==
                                _selectedStatus;
                          }).toList();

                // Mengurutkan laporan terbaru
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

                    // Bagian filter laporan
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        16, 16, 16, 8,
                      ),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [

                          const Text(
                            'Pantau perkembangan laporanmu.',
                            style: TextStyle(
                              color: Colors.grey,
                              fontSize: 14,
                            ),
                          ),

                          const SizedBox(height: 16),

                          DropdownButtonFormField<String>(
                            initialValue: _selectedStatus,
                            isExpanded: true,

                            decoration: InputDecoration(
                              labelText: 'Filter Status',
                              prefixIcon: const Icon(
                                Icons.filter_list,
                              ),
                              border: OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.circular(12),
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

                          const SizedBox(height: 12),

                          Text(
                            '${laporanList.length} laporan ditemukan',
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Daftar laporan
                    Expanded(
                      child: laporanList.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.assignment_outlined,
                                    size: 64,
                                    color: Colors.grey,
                                  ),

                                  const SizedBox(height: 12),

                                  Text(
                                    semuaLaporan.isEmpty
                                        ? 'Belum ada laporan.'
                                        : 'Tidak ada laporan dengan status ini.',
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            )

                          : ListView.builder(
                              padding:
                                  const EdgeInsets.all(16),

                              itemCount: laporanList.length,

                              itemBuilder: (context, index) {
                                final laporan =
                                    laporanList[index];

                                final statusColor =
                                    _getStatusColor(
                                  laporan.status,
                                );

                                return Card(
                                  margin: const EdgeInsets.only(
                                    bottom: 12,
                                  ),

                                  child: Padding(
                                    padding:
                                        const EdgeInsets.all(16),

                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,

                                      children: [

                                        Text(
                                          laporan.judul,
                                          style: const TextStyle(
                                            fontSize: 17,
                                            fontWeight:
                                                FontWeight.bold,
                                          ),
                                        ),

                                        const SizedBox(height: 8),

                                        Text(
                                          '${laporan.gedung} - ${laporan.ruangan}',
                                        ),

                                        const SizedBox(height: 8),

                                        Text(
                                          'Kategori: ${laporan.kategori}',
                                        ),

                                        const SizedBox(height: 12),

                                        // Status laporan
                                        Container(
                                          padding:
                                              const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 6,
                                          ),

                                          decoration: BoxDecoration(
                                            color: statusColor
                                                .withValues(alpha: 0.10),

                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),

                                          child: Text(
                                            _statusOptions[laporan.status] ??
                                                laporan.status
                                                    .replaceAll('_', ' '),

                                            style: TextStyle(
                                              color: statusColor,
                                              fontWeight:
                                                  FontWeight.bold,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),

                                        const SizedBox(height: 12),

                                        // Tombol Preview
                                        Align(
                                          alignment:
                                              Alignment.centerRight,

                                          child: OutlinedButton.icon(
                                            onPressed: () {
                                              _openPreview(laporan);
                                            },

                                            icon: const Icon(
                                              Icons.visibility_outlined,
                                              size: 18,
                                            ),

                                            label:
                                                const Text('Preview'),

                                            style:
                                                OutlinedButton.styleFrom(
                                              foregroundColor:
                                                  primaryColor,

                                              side: BorderSide(
                                                color: primaryColor,
                                              ),

                                              shape:
                                                  RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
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
}
