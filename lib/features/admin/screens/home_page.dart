import 'master_data_page.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../services/admin_service.dart';
import '../services/master_data_service.dart';
import '../widgets/statistik_card.dart';
import 'admin_detail_laporan_page.dart';
import '../../activity_logs/screens/admin_activity_log_page.dart';

class AdminHomePage extends StatefulWidget {
  const AdminHomePage({super.key});

  @override
  State<AdminHomePage> createState() => _AdminHomePageState();
}

class _AdminHomePageState extends State<AdminHomePage> {
  final AdminService _service = AdminService();
  final MasterDataService _masterDataService = MasterDataService();

  String _search = '';
  String _filterStatus = 'semua';
  String _sortBy = 'terbaru';

  bool _importing = false;

  final _statusList = [
    'semua',
    'menunggu_verifikasi',
    'diverifikasi',
    'ditolak',
    'ditugaskan',
    'dikerjakan',
    'selesai',
  ];

  Color _statusColor(String s) {
    switch (s) {
      case 'menunggu_verifikasi':
        return Colors.orange;
      case 'diverifikasi':
        return Colors.blue;
      case 'ditolak':
        return Colors.red;
      case 'ditugaskan':
        return Colors.purple;
      case 'dikerjakan':
        return Colors.teal;
      case 'selesai':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  // Import master data dari JSON ke Firestore.
  Future<void> _importMasterData() async {
    if (_importing) return;

    setState(() => _importing = true);

    try {
      await _masterDataService.importMasterData();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Master data berhasil diimpor!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengimpor master data: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _importing = false);
      }
    }
  }

  // Membuka halaman log aktivitas admin.
  void _bukaLogAktivitas() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const AdminActivityLogPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Admin'),
        actions: [
          IconButton(
  tooltip: 'Master Data',
  icon: const Icon(Icons.storage),
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const MasterDataPage(),
      ),
    );
  },
),
          IconButton(
            tooltip: 'Import Master Data',
            icon: _importing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.cloud_upload),
            onPressed: _importing ? null : _importMasterData,
          ),
          IconButton(
            tooltip: 'Log Aktivitas',
            icon: const Icon(Icons.history),
            onPressed: _bukaLogAktivitas,
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _service.getAllLaporan(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text('Gagal memuat data laporan.'),
            );
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text('Belum ada laporan.'),
            );
          }

          var docs = snapshot.data!.docs.toList();

          int total = docs.length;

          int menunggu = docs.where((d) {
            final data = d.data() as Map<String, dynamic>;
            return data['status'] == 'menunggu_verifikasi';
          }).length;

          int diverifikasi = docs.where((d) {
            final data = d.data() as Map<String, dynamic>;
            return data['status'] == 'diverifikasi';
          }).length;

          int ditolak = docs.where((d) {
            final data = d.data() as Map<String, dynamic>;
            return data['status'] == 'ditolak';
          }).length;

          var filtered = docs.where((d) {
            final data = d.data() as Map<String, dynamic>;

            final judul =
                (data['judul'] ?? '').toString().toLowerCase();

            final matchSearch =
                judul.contains(_search.toLowerCase());

            final matchStatus = _filterStatus == 'semua' ||
                data['status'] == _filterStatus;

            return matchSearch && matchStatus;
          }).toList();

          filtered.sort((a, b) {
            final da = a.data() as Map<String, dynamic>;
            final db = b.data() as Map<String, dynamic>;

            if (_sortBy == 'judul') {
              return (da['judul'] ?? '')
                  .toString()
                  .compareTo((db['judul'] ?? '').toString());
            }

            final ta = da['created_at'] as Timestamp?;
            final tb = db['created_at'] as Timestamp?;

            if (ta == null || tb == null) return 0;

            return _sortBy == 'terbaru'
                ? tb.compareTo(ta)
                : ta.compareTo(tb);
          });

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: StatistikCard(
                        title: 'Total',
                        value: '$total',
                        color: Colors.blue,
                        icon: Icons.list,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: StatistikCard(
                        title: 'Menunggu',
                        value: '$menunggu',
                        color: Colors.orange,
                        icon: Icons.hourglass_top,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: StatistikCard(
                        title: 'Diverifikasi',
                        value: '$diverifikasi',
                        color: Colors.green,
                        icon: Icons.check,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: StatistikCard(
                        title: 'Ditolak',
                        value: '$ditolak',
                        color: Colors.red,
                        icon: Icons.close,
                      ),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Cari judul laporan...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onChanged: (v) {
                    setState(() => _search = v);
                  },
                ),
              ),

              const SizedBox(height: 8),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _filterStatus,
                        decoration: const InputDecoration(
                          labelText: 'Filter Status',
                          isDense: true,
                        ),
                        items: _statusList.map((s) {
                          return DropdownMenuItem(
                            value: s,
                            child: Text(s),
                          );
                        }).toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(() => _filterStatus = v);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _sortBy,
                        decoration: const InputDecoration(
                          labelText: 'Urutkan',
                          isDense: true,
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'terbaru',
                            child: Text('Terbaru'),
                          ),
                          DropdownMenuItem(
                            value: 'terlama',
                            child: Text('Terlama'),
                          ),
                          DropdownMenuItem(
                            value: 'judul',
                            child: Text('Judul A-Z'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            setState(() => _sortBy = v);
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              Expanded(
                child: filtered.isEmpty
                    ? const Center(
                        child: Text(
                          'Tidak ada laporan yang cocok.',
                        ),
                      )
                    : ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (context, i) {
                          final doc = filtered[i];
                          final data =
                              doc.data() as Map<String, dynamic>;

                          final status =
                              data['status'] ?? 'unknown';

                          return Card(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            child: ListTile(
                              title: Text(
                                data['judul'] ?? 'Tanpa Judul',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                '${data['gedung'] ?? '-'} • '
                                '${data['ruangan'] ?? '-'}',
                              ),
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: _statusColor(status)
                                      .withValues(alpha: 0.2),
                                  borderRadius:
                                      BorderRadius.circular(8),
                                ),
                                child: Text(
                                  status,
                                  style: TextStyle(
                                    color: _statusColor(status),
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        AdminDetailLaporanPage(
                                      laporanId: doc.id,
                                    ),
                                  ),
                                );
                              },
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
