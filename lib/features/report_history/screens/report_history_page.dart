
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

  @override
  void initState() {
    super.initState();

    final user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      _reportsStream =
          _reportService.getReportsByUser(user.uid);
    }
  }

  // MEMBUKA DETAIL LAPORAN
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

                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Gagal memuat laporan.'),
                  );
                }

                final laporanList = snapshot.data ?? [];

                if (laporanList.isEmpty) {
                  return const Center(
                    child: Text('Belum ada laporan.'),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: laporanList.length,
                  itemBuilder: (context, index) {
                    final laporan = laporanList[index];

                    return Card(
                      margin: const EdgeInsets.only(
                        bottom: 12,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [

                            Text(
                              laporan.judul,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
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

                            Container(
                              padding:
                                  const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.green.shade50,
                                borderRadius:
                                    BorderRadius.circular(8),
                              ),
                              child: Text(
                                laporan.status
                                    .replaceAll('_', ' ')
                                    .toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.green,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),

                            const SizedBox(height: 12),

                            // TOMBOL PREVIEW
                            Align(
                              alignment: Alignment.centerRight,
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  _openPreview(laporan);
                                },
                                icon: const Icon(
                                  Icons.visibility_outlined,
                                  size: 18,
                                ),
                                label: const Text('Preview'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor:
                                      const Color(0xFF2E7D32),
                                  side: const BorderSide(
                                    color: Color(0xFF2E7D32),
                                  ),
                                  shape: RoundedRectangleBorder(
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
                );
              },
            ),
    );
  }
}
