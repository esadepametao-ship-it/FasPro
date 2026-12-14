import 'package:flutter/material.dart';
import '../../reports/models/report_model.dart';

class ReportHistoryPage extends StatelessWidget {
  const ReportHistoryPage({super.key});

  // Data sementara untuk mencoba tampilan
  static final List<ReportModel> contohLaporan = [
    ReportModel(
      uidPelapor: 'contoh123',
      namaPelapor: 'Mahasiswa',
      judul: 'AC Ruang Kelas Rusak',
      deskripsi: 'AC tidak mengeluarkan udara dingin.',
      kategori: 'AC',
      gedung: 'Gedung A',
      ruangan: 'Ruang 201',
      status: 'menunggu_verifikasi',
    ),
    ReportModel(
      uidPelapor: 'contoh123',
      namaPelapor: 'Mahasiswa',
      judul: 'Proyektor Tidak Menyala',
      deskripsi: 'Proyektor tidak bisa dinyalakan.',
      kategori: 'Proyektor',
      gedung: 'Gedung B',
      ruangan: 'Ruang 105',
      status: 'diproses',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Laporan'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: contohLaporan.length,
        itemBuilder: (context, index) {
          final laporan = contohLaporan[index];

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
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
                  Text('Kategori: ${laporan.kategori}'),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      laporan.status.replaceAll('_', ' ').toUpperCase(),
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
      ),
    );
  }
}
