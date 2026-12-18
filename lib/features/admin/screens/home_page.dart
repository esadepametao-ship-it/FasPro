import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:faspro/core/theme/app_colors.dart';
import '../../notifications/widgets/notification_badge.dart';
import '../services/admin_service.dart';
import '../services/master_data_service.dart';
import '../widgets/statistik_card.dart';
import 'admin_detail_laporan_page.dart';
import 'admin_notifications_page.dart';
import 'master_data_page.dart';
import '../../activity_logs/screens/admin_activity_log_page.dart';

class AdminHomePage extends StatefulWidget {
  const AdminHomePage({super.key});

  @override
  State<AdminHomePage> createState() => _AdminHomePageState();
}

class _AdminHomePageState extends State<AdminHomePage> {
  final AdminService _service = AdminService();
  final MasterDataService _masterDataService = MasterDataService();

  final TextEditingController _searchCtrl = TextEditingController();
  final ValueNotifier<String> _searchNotifier = ValueNotifier('');
  Timer? _debounce;

  String _filterStatus = 'semua';
  String _sortBy = 'terbaru';
  bool _importing = false;

  final List<String> _statusList = [
    'semua',
    'menunggu_verifikasi',
    'diverifikasi',
    'ditolak',
    'ditugaskan',
    'dikerjakan',
    'selesai',
  ];

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    _searchNotifier.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      _searchNotifier.value = value;
    });
  }

  Color _statusColor(String status) {
    switch (status) {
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

  String _formatTanggal(dynamic timestamp) {
    final date = _asDateTime(timestamp);
    if (date == null) return '-';
    return '${date.day}/${date.month}/${date.year} '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  DateTime? _asDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  DateTime? _getWaktu(Map<String, dynamic> data) {
    return _asDateTime(
      data['dibuatPada'] ?? data['createdAt'] ?? data['created_at'],
    );
  }

  String _formatStatus(String status) {
    if (status.isEmpty) return '-';
    return status
        .split('_')
        .map((word) => word.isEmpty
            ? ''
            : word[0].toUpperCase() + word.substring(1).toLowerCase())
        .join(' ');
  }

  Future<void> _importMasterData() async {
    if (_importing) return;
    setState(() => _importing = true);
    try {
      await _masterDataService.importMasterData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Master data berhasil diimpor!')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengimpor master data: $e')),
      );
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  void _bukaMasterData() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const MasterDataPage()),
    );
  }

  void _bukaNotifikasi() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminNotificationsPage()),
    );
  }

  void _bukaLogAktivitas() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminActivityLogPage()),
    );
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
          NotificationBadge(onPressed: _bukaNotifikasi),
          IconButton(
              tooltip: 'Master Data',
              icon: const Icon(Icons.storage),
              onPressed: _bukaMasterData),
          IconButton(
            tooltip: 'Import Master Data',
            icon: _importing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        color: AppColors.white, strokeWidth: 2),
                  )
                : const Icon(Icons.cloud_upload),
            onPressed: _importing ? null : _importMasterData,
          ),
          IconButton(
              tooltip: 'Log Aktivitas',
              icon: const Icon(Icons.history),
              onPressed: _bukaLogAktivitas),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _service.getAllLaporan(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Gagal memuat data laporan: ${snapshot.error}'),
              ),
            );
          }
          if (!snapshot.hasData) {
            return _emptyState('Belum ada laporan masuk.');
          }

          final docs = snapshot.data!.docs;

          final total = docs.length;
          final menunggu = docs.where((document) {
            final data = document.data() as Map<String, dynamic>;
            return data['status'] == 'menunggu_verifikasi';
          }).length;
          final diverifikasi = docs.where((document) {
            final data = document.data() as Map<String, dynamic>;
            return data['status'] == 'diverifikasi';
          }).length;
          final ditolak = docs.where((document) {
            final data = document.data() as Map<String, dynamic>;
            return data['status'] == 'ditolak';
          }).length;

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async {
              await Future.delayed(const Duration(milliseconds: 500));
            },
            child: ValueListenableBuilder<String>(
              valueListenable: _searchNotifier,
              builder: (context, search, _) {
                final filtered = docs.where((document) {
                  final data = document.data() as Map<String, dynamic>;
                  final judul =
                      (data['judul'] ?? data['title'] ?? '').toString().toLowerCase();
                  final matchSearch = judul.contains(search.toLowerCase());
                  final matchStatus =
                      _filterStatus == 'semua' || data['status'] == _filterStatus;
                  return matchSearch && matchStatus;
                }).toList();

                filtered.sort((a, b) {
                  final dataA = a.data() as Map<String, dynamic>;
                  final dataB = b.data() as Map<String, dynamic>;

                  if (_sortBy == 'judul') {
                    final judulA =
                        (dataA['judul'] ?? dataA['title'] ?? '').toString();
                    final judulB =
                        (dataB['judul'] ?? dataB['title'] ?? '').toString();
                    return judulA
                        .toLowerCase()
                        .compareTo(judulB.toLowerCase());
                  }

                  final tanggalA = _getWaktu(dataA);
                  final tanggalB = _getWaktu(dataB);
                  if (tanggalA == null && tanggalB == null) return 0;
                  if (tanggalA == null) return 1;
                  if (tanggalB == null) return -1;

                  return _sortBy == 'terbaru'
                      ? tanggalB.compareTo(tanggalA)
                      : tanggalA.compareTo(tanggalB);
                });

                return ListView(
                  padding: const EdgeInsets.fromLTRB(0, 0, 0, 24),
                  children: [
                    // BANNER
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
                                          color: Colors.white70,
                                          fontSize: 12)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // STATISTIK
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: StatistikCard(
                                title: 'Total',
                                value: '$total',
                                color: AppColors.primary,
                                icon: Icons.list_alt),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: StatistikCard(
                                title: 'Menunggu',
                                value: '$menunggu',
                                color: const Color(0xFFF59E0B),
                                icon: Icons.hourglass_top),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: StatistikCard(
                                title: 'Diverifikasi',
                                value: '$diverifikasi',
                                color: const Color(0xFF16A34A),
                                icon: Icons.verified),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: StatistikCard(
                                title: 'Ditolak',
                                value: '$ditolak',
                                color: const Color(0xFFDC2626),
                                icon: Icons.cancel),
                          ),
                        ],
                      ),
                    ),

                    // SEARCH
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: _onSearchChanged,
                        decoration: InputDecoration(
                          hintText: 'Cari judul laporan...',
                          hintStyle: const TextStyle(color: AppColors.muted),
                          prefixIcon: const Icon(Icons.search,
                              color: AppColors.primary),
                          filled: true,
                          fillColor: AppColors.white,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 0),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),

                    // FILTER & SORT
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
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
                                      .map((status) => DropdownMenuItem(
                                          value: status,
                                          child: Text(_formatStatus(status),
                                              style: const TextStyle(
                                                  fontSize: 13,
                                                  color: AppColors.ink))))
                                      .toList(),
                                  onChanged: (value) {
                                    if (value != null) {
                                      setState(() => _filterStatus = value);
                                    }
                                  },
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Container(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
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
                                  onChanged: (value) {
                                    if (value != null) {
                                      setState(() => _sortBy = value);
                                    }
                                  },
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 6),

                    // LIST
                    if (filtered.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 40),
                        child: _emptyState('Tidak ada laporan yang cocok.'),
                      )
                    else
                      ...filtered.map((document) {
                        final data = document.data() as Map<String, dynamic>;
                        final status =
                            (data['status'] ?? 'unknown').toString();
                        final judul =
                            (data['judul'] ?? data['title'] ?? 'Tanpa Judul')
                                .toString();
                        final gedung =
                            (data['gedung'] ?? data['lokasi'] ?? '-').toString();
                        final ruangan = (data['ruangan'] ?? '-').toString();
                        final waktu = _formatTanggal(
                          data['dibuatPada'] ??
                              data['createdAt'] ??
                              data['created_at'],
                        );

                        return Container(
                          margin: const EdgeInsets.fromLTRB(16, 4, 16, 10),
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
                                color: _statusColor(status).withOpacity(0.15),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(_formatStatus(status),
                                  style: TextStyle(
                                      color: _statusColor(status),
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold)),
                            ),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => AdminDetailLaporanPage(
                                      laporanId: document.id),
                                ),
                              );
                            },
                          ),
                        );
                      }),
                  ],
                );
              },
            ),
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
          const Icon(Icons.inbox_outlined, size: 64, color: AppColors.muted),
          const SizedBox(height: 12),
          Text(text,
              style: const TextStyle(color: AppColors.muted, fontSize: 14)),
        ],
      ),
    );
  }
}