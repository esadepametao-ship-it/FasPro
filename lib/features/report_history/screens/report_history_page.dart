
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../reports/models/report_model.dart';
import '../../reports/services/report_service.dart';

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

                // Kondisi 1: Data sedang dimuat
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                // Kondisi 2: Terjadi kesalahan
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Gagal memuat laporan.'),
                  );
                }

                final laporanList = snapshot.data ?? [];

                // Kondisi 3: Belum ada laporan
                if (laporanList.isEmpty) {
                  return const Center(
                    child: Text('Belum ada laporan.'),
                  );
                }

                // Kondisi 4: Menampilkan laporan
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
