import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/report_model.dart';
import '../services/report_service.dart';
import 'report_form_page.dart';
import 'report_detail_page.dart';
import 'all_reports_page.dart';

import '../../profile/screens/profile_page.dart';
import '../../report_history/screens/report_history_page.dart';

class ReporterHomePage extends StatefulWidget {
  const ReporterHomePage({super.key});

  @override
  State<ReporterHomePage> createState() => _ReporterHomePageState();
}

class _ReporterHomePageState extends State<ReporterHomePage> {
  static const Color primaryColor = Color(0xFF2457C5);
  static const Color darkColor = Color(0xFF173B85);
  static const Color backgroundColor = Color(0xFFF5F7FB);

  final ReportService _reportService = ReportService();

  int _selectedIndex = 0;
  bool _showNotifications = false;

  Stream<List<ReportModel>>? _homeReportsStream;
  Stream<List<ReportModel>>? _allReportsStream;
  Stream<List<ReportModel>>? _notificationReportsStream;
  Stream<List<ReportModel>>? _badgeReportsStream;

  @override
  void initState() {
    super.initState();

    final user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      _homeReportsStream = _reportService.getReportsByUser(user.uid);

      _allReportsStream = _reportService.getReportsByUser(user.uid);

      _notificationReportsStream = _reportService.getReportsByUser(user.uid);

      _badgeReportsStream = _reportService.getReportsByUser(user.uid);
    }
  }

  List<Widget> _pages() => [
    const SizedBox.shrink(),
    AllReportsPage(reportsStream: _allReportsStream),
    const ReportHistoryPage(),
    const ProfilePage(),
  ];

  String _statusLabel(String status) {
    switch (status) {
      case 'menunggu_verifikasi':
        return 'Menunggu Verifikasi';
      case 'diverifikasi':
        return 'Diverifikasi';
      case 'ditugaskan':
        return 'Ditugaskan';
      case 'dikerjakan':
        return 'Sedang Dikerjakan';
      case 'selesai':
        return 'Selesai';
      case 'ditolak':
        return 'Ditolak';
      default:
        return status.replaceAll('_', ' ');
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'menunggu_verifikasi':
        return Colors.orange;
      case 'diverifikasi':
        return Colors.blue;
      case 'ditugaskan':
        return Colors.lightBlue;
      case 'dikerjakan':
        return Colors.deepPurple;
      case 'selesai':
        return Colors.green;
      case 'ditolak':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  void _openDetail(BuildContext context, ReportModel report) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ReportDetailPage(report: report)),
    );
  }

  void _openNotifications() {
    setState(() {
      _showNotifications = true;
    });
  }

  void _backFromNotifications() {
    setState(() {
      _showNotifications = false;
    });
  }

  void _changeTab(int index) {
    setState(() {
      _selectedIndex = index;
      _showNotifications = false;
    });
  }

  Widget _buildHomeNavigator() {
    return Navigator(
      onGenerateRoute: (settings) {
        return MaterialPageRoute(
          builder: (context) {
            return _ReporterDashboard(
              reportsStream: _homeReportsStream,
              onAddReport: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ReportFormPage()),
                );
              },
              onOpenDetail: (report) {
                _openDetail(context, report);
              },
              statusLabel: _statusLabel,
              statusColor: _statusColor,
            );
          },
        );
      },
    );
  }

  Widget _buildNotificationPage() {
    if (_notificationReportsStream == null) {
      return const Center(child: Text('Silakan login terlebih dahulu.'));
    }

    return StreamBuilder<List<ReportModel>>(
      stream: _notificationReportsStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: primaryColor),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Error: ${snapshot.error}',
              textAlign: TextAlign.center,
            ),
          );
        }

        final reports = snapshot.data ?? [];

        // Tampilkan laporan yang sudah mengalami perubahan
        // dari status awal menunggu verifikasi.
        final notifications = reports.where((report) {
          return report.status != 'menunggu_verifikasi';
        }).toList();

        notifications.sort((a, b) {
          final dateA = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final dateB = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);

          return dateB.compareTo(dateA);
        });

        if (notifications.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.notifications_none_rounded,
                    size: 75,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Belum Ada Notifikasi',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Pemberitahuan perkembangan laporanmu '
                    'akan muncul di sini.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Pemberitahuan',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 5),
            const Text(
              'Informasi terbaru mengenai perkembangan laporanmu.',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 16),

            ...notifications.map((report) {
              final color = _statusColor(report.status);

              return Card(
                elevation: 1,
                margin: const EdgeInsets.only(bottom: 12),
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(14),
                  leading: CircleAvatar(
                    backgroundColor: color.withValues(alpha: 0.12),
                    child: Icon(
                      report.status == 'ditolak'
                          ? Icons.cancel_outlined
                          : report.status == 'selesai'
                          ? Icons.check_circle_outline
                          : Icons.notifications_active_outlined,
                      color: color,
                    ),
                  ),
                  title: Text(
                    report.status == 'ditolak'
                        ? 'Laporan Ditolak'
                        : 'Pembaruan Laporan',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Laporan "${report.judul}" '
                          'sekarang berstatus ${_statusLabel(report.status)}.',
                        ),
                        const SizedBox(height: 8),
                        Text(
                          report.createdAt == null
                              ? 'Tanggal tidak tersedia'
                              : '${report.createdAt!.day.toString().padLeft(2, '0')}/'
                                    '${report.createdAt!.month.toString().padLeft(2, '0')}/'
                                    '${report.createdAt!.year}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right,
                    color: primaryColor,
                  ),
                  onTap: () => _openDetail(context, report),
                ),
              );
            }),
          ],
        );
      },
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: darkColor,
      foregroundColor: Colors.white,
      elevation: 0,
      title: Row(
        children: [
          if (_showNotifications)
            IconButton(
              onPressed: _backFromNotifications,
              icon: const Icon(Icons.arrow_back),
            ),
          const Text(
            'FasPro',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 21,
              color: Colors.white,
            ),
          ),
        ],
      ),
      actions: [
        if (!_showNotifications)
          StreamBuilder<List<ReportModel>>(
            stream: _badgeReportsStream,
            builder: (context, snapshot) {
              final count = (snapshot.data ?? [])
                  .where((report) => report.status != 'menunggu_verifikasi')
                  .length;

              return Stack(
                children: [
                  IconButton(
                    tooltip: 'Notifikasi',
                    onPressed: _openNotifications,
                    icon: const Icon(Icons.notifications_outlined, size: 27),
                  ),
                  if (count > 0)
                    Positioned(
                      right: 7,
                      top: 7,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        constraints: const BoxConstraints(
                          minWidth: 17,
                          minHeight: 17,
                        ),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          count > 9 ? '9+' : '$count',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        const SizedBox(width: 8),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: _selectedIndex == 0 || _showNotifications ? _buildAppBar() : null,

      body: _showNotifications
          ? _buildNotificationPage()
          : _selectedIndex == 0
          ? _buildHomeNavigator()
          : _pages()[_selectedIndex],

      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: _changeTab,
          backgroundColor: Colors.white,
          selectedItemColor: primaryColor,
          unselectedItemColor: Colors.grey,
          selectedFontSize: 12,
          unselectedFontSize: 12,
          type: BottomNavigationBarType.fixed,
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Beranda',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.assignment_outlined),
              activeIcon: Icon(Icons.assignment_rounded),
              label: 'Laporan Saya',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.history),
              activeIcon: Icon(Icons.history_rounded),
              label: 'Riwayat',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'Akun',
            ),
          ],
        ),
      ),
    );
  }
}

// ======================================================
// DASHBOARD PELAPOR
// ======================================================

class _ReporterDashboard extends StatelessWidget {
  final Stream<List<ReportModel>>? reportsStream;
  final VoidCallback onAddReport;
  final Function(ReportModel) onOpenDetail;
  final String Function(String) statusLabel;
  final Color Function(String) statusColor;

  const _ReporterDashboard({
    required this.reportsStream,
    required this.onAddReport,
    required this.onOpenDetail,
    required this.statusLabel,
    required this.statusColor,
  });

  static const Color primaryColor = Color(0xFF2457C5);

  Widget _summaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: color, size: 23),
              Text(
                value,
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportCard(BuildContext context, ReportModel report) {
    final color = statusColor(report.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8EDF5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  report.judul,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: Color(0xFF172554),
                  ),
                ),
              ),
              const Icon(Icons.assignment_outlined, color: primaryColor),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 15,
                color: Colors.grey,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  '${report.gedung} - ${report.ruangan}',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              statusLabel(report.status),
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => onOpenDetail(report),
              icon: const Icon(Icons.visibility_outlined, size: 17),
              label: const Text('Lihat Detail'),
              style: TextButton.styleFrom(foregroundColor: primaryColor),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null || reportsStream == null) {
      return const Center(child: Text('Silakan login terlebih dahulu.'));
    }

    return StreamBuilder<List<ReportModel>>(
      stream: reportsStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: primaryColor),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Error: ${snapshot.error}',
              textAlign: TextAlign.center,
            ),
          );
        }

        final reports = (snapshot.data ?? []).toList();

        reports.sort((a, b) {
          final dateA = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final dateB = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);

          return dateB.compareTo(dateA);
        });

        final total = reports.length;

        final menunggu = reports
            .where((r) => r.status == 'menunggu_verifikasi')
            .length;

        final selesai = reports.where((r) => r.status == 'selesai').length;

        final ditolak = reports.where((r) => r.status == 'ditolak').length;

        final terbaru = reports.take(3).toList();

        return RefreshIndicator(
          color: primaryColor,
          onRefresh: () async {
            await Future.delayed(const Duration(milliseconds: 500));
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 25),
            children: [
              // HEADER SAPAAN
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2457C5), Color(0xFF3979E8)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Selamat Datang di FasPro!',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      user.displayName != null && user.displayName!.isNotEmpty
                          ? 'Halo, ${user.displayName} 👋'
                          : 'Halo, Pelapor 👋',
                      style: const TextStyle(color: Colors.white, fontSize: 15),
                    ),
                    const SizedBox(height: 7),
                    const Text(
                      'Laporkan kerusakan fasilitas dan pantau '
                      'perkembangan laporanmu dengan mudah.',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              const Text(
                'Ringkasan Laporan',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF172554),
                ),
              ),

              const SizedBox(height: 13),

              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.65,
                children: [
                  _summaryCard(
                    title: 'Total Laporan',
                    value: '$total',
                    icon: Icons.assignment_outlined,
                    color: primaryColor,
                  ),
                  _summaryCard(
                    title: 'Menunggu Verifikasi',
                    value: '$menunggu',
                    icon: Icons.hourglass_empty,
                    color: Colors.orange,
                  ),
                  _summaryCard(
                    title: 'Laporan Selesai',
                    value: '$selesai',
                    icon: Icons.check_circle_outline,
                    color: Colors.green,
                  ),
                  _summaryCard(
                    title: 'Laporan Ditolak',
                    value: '$ditolak',
                    icon: Icons.cancel_outlined,
                    color: Colors.red,
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // TOMBOL TAMBAH LAPORAN
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE5EAF3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.add_circle_outline,
                          color: primaryColor,
                          size: 25,
                        ),
                        SizedBox(width: 9),
                        Text(
                          'Buat Laporan Baru',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF172554),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Temukan fasilitas yang mengalami kerusakan? '
                      'Segera laporkan agar dapat ditindaklanjuti.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 15),
                    SizedBox(
                      width: double.infinity,
                      height: 47,
                      child: ElevatedButton.icon(
                        onPressed: onAddReport,
                        icon: const Icon(Icons.add),
                        label: const Text(
                          'Tambah Laporan',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              // LAPORAN TERBARU
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Laporan Terbaru',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF172554),
                    ),
                  ),
                  Text(
                    '$total laporan',
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),

              const SizedBox(height: 13),

              if (terbaru.isEmpty)
                Container(
                  padding: const EdgeInsets.all(25),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.assignment_outlined,
                        size: 48,
                        color: Colors.grey,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'Belum ada laporan.',
                        style: TextStyle(color: Colors.grey),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Laporan yang kamu buat akan muncul di sini.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    ],
                  ),
                )
              else
                ...terbaru.map((report) => _buildReportCard(context, report)),
            ],
          ),
        );
      },
    );
  }
}
