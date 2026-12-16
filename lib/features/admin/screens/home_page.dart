import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:faspro/core/theme/app_colors.dart';
import '../services/admin_service.dart';
import '../widgets/statistik_card.dart';
import 'admin_detail_laporan_page.dart';
import 'package:faspro/features/auth/services/auth_service.dart';
import 'admin_notifications_page.dart';

class AdminHomePage extends StatefulWidget {
  const AdminHomePage({super.key});

  @override
  State<AdminHomePage> createState() => _AdminHomePageState();
}

class _AdminHomePageState extends State<AdminHomePage> {
  final AdminService _service = AdminService();
  String _search = '';
  String _filterStatus = 'semua';
  String _sortBy = 'terbaru';

  final _statusList = [
    'semua',
    'menunggu_verifikasi',
    'diverifikasi',
    'ditolak',
    'ditugaskan',
    'dikerjakan',
    'selesai'
  ];

  Color _statusColor(String s) {
    switch (s) {
      case 'menunggu_verifikasi':
        return const Color(0xFFF59E0B);
      case 'diverifikasi':
        return AppColors.primary;
      case 'ditolak':
        return const Color(0xFFDC2626);
      case 'ditugaskan':
        return const Color(0xFF7C3AED);
      case 'dikerjakan':
        return AppColors.accent;
      case 'selesai':
        return const Color(0xFF16A34A);
      default:
        return AppColors.muted;
    }
  }

  String _formatTanggal(dynamic ts) {
    if (ts is Timestamp) {
      final d = ts.toDate();
      return '${d.day}/${d.month}/${d.year} '
          '${d.hour.toString().padLeft(2, '0')}:'
          '${d.minute.toString().padLeft(2, '0')}';
    }
    return '-';
  }

  String _formatStatus(String s) {
    if (s.isEmpty) return '-';
    return s
        .split('_')
        .map((w) => w.isEmpty
            ? ''
            : w[0].toUpperCase() + w.substring(1).toLowerCase())
        .join(' ');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primaryDark,
        foregroundColor: AppColors.white,
        elevation: 0,
        title: const Text('Dashboard Admin',
            style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const AdminNotificationsPage()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (_) => AlertDialog(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  title: const Text('Keluar'),
                  content: const Text('Yakin mau keluar dari akun admin?'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Batal')),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFDC2626)),
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Keluar'),
                    ),
                  ],
                ),
              );
              if (confirm == true) {
                await AuthService().logout();
              }
            },
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _service.getAllLaporan(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return _emptyState('Belum ada laporan masuk.');
          }

          var docs = snapshot.data!.docs.toList();

          int total = docs.length;
          int menunggu = docs
              .where((d) =>
                  (d.data() as Map)['status'] == 'menunggu_verifikasi')
              .length;
          int diverifikasi = docs
              .where((d) => (d.data() as Map)['status'] == 'diverifikasi')
              .length;
          int ditolak = docs
              .where((d) => (d.data() as Map)['status'] == 'ditolak')
              .length;

          var filtered = docs.where((d) {
            final data = d.data() as Map<String, dynamic>;
            final judul = (data['judul'] ?? data['title'] ?? '')
                .toString()
                .toLowerCase();
            final matchSearch = judul.contains(_search.toLowerCase());
            final matchStatus =
                _filterStatus == 'semua' || data['status'] == _filterStatus;
            return matchSearch && matchStatus;
          }).toList();

          filtered.sort((a, b) {
            final da = a.data() as Map<String, dynamic>;
            final db = b.data() as Map<String, dynamic>;
            if (_sortBy == 'judul') {
              return (da['judul'] ?? da['title'] ?? '')
                  .toString()
                  .compareTo((db['judul'] ?? db['title'] ?? '').toString());
            }
            final ta = da['dibuatPada'] as Timestamp? ??
                da['created_at'] as Timestamp?;
            final tb = db['dibuatPada'] as Timestamp? ??
                db['created_at'] as Timestamp?;
            if (ta == null || tb == null) return 0;
            return _sortBy == 'terbaru' ? tb.compareTo(ta) : ta.compareTo(tb);
          });

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.primaryDark,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        backgroundColor: AppColors.accent,
                        child: Icon(Icons.admin_panel_settings,
                            color: AppColors.white),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Halo, Admin!',
                                style: TextStyle(
                                    color: AppColors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold)),
                            Text('Kelola laporan kerusakan fasilitas',
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 12)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                        child: StatistikCard(
                            title: 'Total',
                            value: '$total',
                            color: AppColors.primary,
                            icon: Icons.list_alt)),
                    const SizedBox(width: 8),
                    Expanded(
                        child: StatistikCard(
                            title: 'Menunggu',
                            value: '$menunggu',
                            color: const Color(0xFFF59E0B),
                            icon: Icons.hourglass_top)),
                    const SizedBox(width: 8),
                    Expanded(
                        child: StatistikCard(
                            title: 'Diverifikasi',
                            value: '$diverifikasi',
                            color: const Color(0xFF16A34A),
                            icon: Icons.verified)),
                    const SizedBox(width: 8),
                    Expanded(
                        child: StatistikCard(
                            title: 'Ditolak',
                            value: '$ditolak',
                            color: const Color(0xFFDC2626),
                            icon: Icons.cancel)),
                  ],
                ),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Cari judul laporan...',
                    hintStyle: const TextStyle(color: AppColors.muted),
                    prefixIcon:
                        const Icon(Icons.search, color: AppColors.primary),
                    filled: true,
                    fillColor: AppColors.white,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onChanged: (v) => setState(() => _search = v),
                ),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _filterStatus,
                            isExpanded: true,
                            icon: const Icon(Icons.filter_list,
                                size: 18, color: AppColors.primary),
                            items: _statusList
                                .map((s) => DropdownMenuItem(
                                    value: s,
                                    child: Text(_formatStatus(s),
                                        style: const TextStyle(
                                            fontSize: 13,
                                            color: AppColors.ink))))
                                .toList(),
                            onChanged: (v) =>
                                setState(() => _filterStatus = v!),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _sortBy,
                            isExpanded: true,
                            icon: const Icon(Icons.sort,
                                size: 18, color: AppColors.primary),
                            items: const [
                              DropdownMenuItem(
                                  value: 'terbaru',
                                  child: Text('Terbaru',
                                      style: TextStyle(fontSize: 13))),
                              DropdownMenuItem(
                                  value: 'terlama',
                                  child: Text('Terlama',
                                      style: TextStyle(fontSize: 13))),
                              DropdownMenuItem(
                                  value: 'judul',
                                  child: Text('Judul A-Z',
                                      style: TextStyle(fontSize: 13))),
                            ],
                            onChanged: (v) => setState(() => _sortBy = v!),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: filtered.isEmpty
                    ? _emptyState('Tidak ada laporan yang cocok.')
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 4),
                        itemCount: filtered.length,
                        itemBuilder: (context, i) {
                          final doc = filtered[i];
                          final data = doc.data() as Map<String, dynamic>;
                          final status = data['status'] ?? 'unknown';
                          final judul =
                              data['judul'] ?? data['title'] ?? 'Tanpa Judul';
                          final gedung =
                              data['gedung'] ?? data['lokasi'] ?? '-';
                          final ruangan = data['ruangan'] ?? '-';
                          final waktu = _formatTanggal(
                              data['dibuatPada'] ?? data['created_at']);

                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.04),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                              leading: CircleAvatar(
                                backgroundColor:
                                    _statusColor(status).withOpacity(0.15),
                                child: Icon(Icons.report_problem,
                                    color: _statusColor(status), size: 20),
                              ),
                              title: Text(judul,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                      color: AppColors.ink)),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(Icons.location_on_outlined,
                                          size: 14, color: AppColors.muted),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text('$gedung • $ruangan',
                                            style: const TextStyle(
                                                fontSize: 12,
                                                color: AppColors.muted)),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      const Icon(Icons.access_time,
                                          size: 14, color: AppColors.muted),
                                      const SizedBox(width: 4),
                                      Text(waktu,
                                          style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.muted)),
                                    ],
                                  ),
                                ],
                              ),
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color:
                                      _statusColor(status).withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  _formatStatus(status),
                                  style: TextStyle(
                                      color: _statusColor(status),
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => AdminDetailLaporanPage(
                                        laporanId: doc.id),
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

  Widget _emptyState(String text) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.inbox_outlined,
              size: 64, color: AppColors.muted),
          const SizedBox(height: 12),
          Text(text,
              style: const TextStyle(color: AppColors.muted, fontSize: 14)),
        ],
      ),
    );
  }
}