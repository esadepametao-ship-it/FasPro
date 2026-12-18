
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:faspro/features/auth/services/auth_service.dart';
import 'package:faspro/features/profile/screens/profile_page.dart';
import 'package:faspro/features/notifications/widgets/notification_badge.dart';
import 'package:faspro/features/notifications/screens/notification_page.dart';
import '../models/report.dart';
import '../services/technician_report_service.dart';
import '../theme/technician_colors.dart';
import '../widgets/status_badge.dart';
import 'task_detail_screen.dart';

class TechnicianHomeScreen extends StatefulWidget {
  const TechnicianHomeScreen({super.key});

  @override
  State<TechnicianHomeScreen> createState() =>
      _TechnicianHomeScreenState();
}

class _TechnicianHomeScreenState
    extends State<TechnicianHomeScreen> {
  int _page = 0;

  String _taskStatus = 'ditugaskan';
  String _historyStatus = 'semua';
  String _search = '';

  Stream<List<TechnicianReport>>? _reports;

  Stream<DocumentSnapshot<Map<String, dynamic>>>?
      _profile;

  late final User? _user;

  static const _labels = {
    'ditugaskan': 'Ditugaskan',
    'dikerjakan': 'Dikerjakan',
    'selesai': 'Selesai',
  };

  static const _colors = {
    'ditugaskan': Color(0xFFB45309),
    'dikerjakan': Color(0xFF2563EB),
    'selesai': Color(0xFF15803D),
  };

  static const _icons = {
    'ditugaskan': Icons.assignment_outlined,
    'dikerjakan': Icons.build_outlined,
    'selesai': Icons.check_circle_outline,
  };

  @override
  void initState() {
    super.initState();

    _user = FirebaseAuth.instance.currentUser;

    if (_user != null) {
      _reports =
          TechnicianReportService().streamMyReports();

      _profile = FirebaseFirestore.instance
          .collection('users')
          .doc(_user.uid)
          .snapshots();
    }
  }

  void _go(int index, {String? filter}) {
    setState(() {
      _page = index;

      if (filter != null) {
        if (index == 1) {
          _taskStatus = filter;
          _search = '';
        }

        if (index == 2) {
          _historyStatus = filter;
        }
      }
    });
  }

  // ==========================================
  // NAVIGASI UTAMA
  // ==========================================

  @override
  Widget build(BuildContext context) {
    if (_user == null) {
      return const Scaffold(
        body: Center(
          child: Text(
            'Silakan login sebagai teknisi.',
          ),
        ),
      );
    }

    return StreamBuilder<
        DocumentSnapshot<Map<String, dynamic>>>(
      stream: _profile,
      builder: (context, profile) {
        final data = profile.data?.data();

        final name = (data?['nama'] as String?) ??
            _user.displayName ??
            'Teknisi';

        return StreamBuilder<List<TechnicianReport>>(
          stream: _reports,
          builder: (context, snapshot) {
            final reports = snapshot.data ??
                const <TechnicianReport>[];

            return Scaffold(
              backgroundColor:
                  TechnicianColors.background,

              appBar: _page == 3
    ? null
    : AppBar(
                backgroundColor:
                    TechnicianColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                title: Text(
                  [
                    'FasPro',
                    'Tugas Saya',
                    'Riwayat Pekerjaan',
                    'Akun Saya',
                  ][_page],
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                actions: [
                  if (_page == 0)
                    const NotificationBadge(),
                ],
              ),

              body: _page == 3
                  ? const ProfilePage()
                  : snapshot.hasError
                      ? Center(
                          child: Padding(
                            padding:
                                const EdgeInsets.all(24),
                            child: Text(
                              'Gagal memuat tugas:\n'
                              '${snapshot.error}',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : !snapshot.hasData
                          ? const Center(
                              child:
                                  CircularProgressIndicator(),
                            )
                          : switch (_page) {
                              0 => _home(name, reports),
                              1 => _tasks(reports),
                              _ => _history(reports),
                            },

              bottomNavigationBar: NavigationBar(
                selectedIndex: _page,
                onDestinationSelected: (index) =>
                    _go(index),
                backgroundColor: Colors.white,
                indicatorColor:
                    TechnicianColors.lightGreen,
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(
                      Icons.home,
                      color: TechnicianColors.primary,
                    ),
                    label: 'Beranda',
                  ),
                  NavigationDestination(
                    icon: Icon(
                      Icons.assignment_outlined,
                    ),
                    selectedIcon: Icon(
                      Icons.assignment,
                      color: TechnicianColors.primary,
                    ),
                    label: 'Tugas',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.history),
                    selectedIcon: Icon(
                      Icons.history,
                      color: TechnicianColors.primary,
                    ),
                    label: 'Riwayat',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.person_outline),
                    selectedIcon: Icon(
                      Icons.person,
                      color: TechnicianColors.primary,
                    ),
                    label: 'Akun',
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ==========================================
  // KOMPONEN TAMPILAN
  // ==========================================

  Widget _panel(Widget child) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: TechnicianColors.lightGreen,
        ),
      ),
      child: child,
    );
  }

  Widget _heading(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: TechnicianColors.ink,
      ),
    );
  }

  int _count(
    List<TechnicianReport> reports,
    String status,
  ) {
    return reports
        .where((r) => r.status == status)
        .length;
  }

  // ==========================================
  // KARTU STATISTIK
  // ==========================================

  Widget _summary(
    List<TechnicianReport> reports,
    List<String> statuses, {
    bool links = false,
  }) {
    return Row(
      children: statuses.map((status) {
        final color = _colors[status]!;

        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 3,
            ),
            child: InkWell(
              borderRadius:
                  BorderRadius.circular(16),

              onTap: links
                  ? () => _go(
                        status == 'selesai' ? 2 : 1,
                        filter: status,
                      )
                  : null,

              child: _panel(
                Column(
                  children: [
                    Container(
                      padding:
                          const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: color.withValues(
                          alpha: 0.12,
                        ),
                        borderRadius:
                            BorderRadius.circular(12),
                      ),
                      child: Icon(
                        _icons[status],
                        color: color,
                        size: 23,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      '${_count(reports, status)}',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),

                    const SizedBox(height: 3),

                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _labels[status]!,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: TechnicianColors.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // ==========================================
  // HALAMAN BERANDA
  // ==========================================

  Widget _home(
    String name,
    List<TechnicianReport> reports,
  ) {
    final active = reports
        .where((r) => r.status != 'selesai')
        .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                TechnicianColors.primaryDark,
                TechnicianColors.primary,
              ],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              const CircleAvatar(
                radius: 28,
                backgroundColor: Colors.white24,
                child: Icon(
                  Icons.engineering,
                  color: Colors.white,
                  size: 30,
                ),
              ),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Halo, $name!',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 21,
                      ),
                    ),

                    const SizedBox(height: 6),

                    const Text(
                      'Semangat bekerja hari ini!',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),

                    const SizedBox(height: 6),

                    Text(
                      '${active.length} tugas aktif '
                      'perlu ditangani',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        _heading('Ringkasan Pekerjaan'),

        const SizedBox(height: 12),

        _summary(
          reports,
          [
            'ditugaskan',
            'dikerjakan',
            'selesai',
          ],
          links: true,
        ),

        const SizedBox(height: 24),

        Row(
          children: [
            Expanded(
              child: _heading('Tugas Aktif Terbaru'),
            ),
            TextButton(
              onPressed: () => _go(1),
              child: const Text(
                'Lihat semua',
                style: TextStyle(
                  color: TechnicianColors.primary,
                ),
              ),
            ),
          ],
        ),

        if (active.isEmpty)
          _empty('Belum ada tugas aktif')
        else
          ...active.take(3).map(_card),

        const SizedBox(height: 12),

        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: TechnicianColors.lightGreen,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Row(
            children: [
              Icon(
                Icons.info_outline,
                color: TechnicianColors.primary,
              ),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Pantau progres pekerjaan dan '
                  'selesaikan tugas perbaikan '
                  'fasilitas dengan baik.',
                  style: TextStyle(
                    color: TechnicianColors.ink,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ==========================================
  // TAB FILTER STATUS
  // ==========================================

  Widget _tabs(
    List<String> statuses,
    String selected,
    ValueChanged<String> change,
    List<TechnicianReport> reports,
  ) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: TechnicianColors.lightGreen,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: statuses.map((status) {
          final isSelected = selected == status;

          return Expanded(
            child: Material(
              color: isSelected
                  ? TechnicianColors.primary
                  : Colors.transparent,
              borderRadius:
                  BorderRadius.circular(11),
              child: InkWell(
                borderRadius:
                    BorderRadius.circular(11),
                onTap: () => change(status),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 3,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      status == 'semua'
                          ? 'Semua'
                          : '${_labels[status]} '
                              '(${_count(reports, status)})',
                      style: TextStyle(
                        color: isSelected
                            ? Colors.white
                            : TechnicianColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ==========================================
  // HALAMAN TUGAS AKTIF
  // ==========================================

  Widget _tasks(List<TechnicianReport> reports) {
    final list = reports.where((report) {
      final searchable =
          '${report.judul} '
          '${report.gedung} '
          '${report.ruangan} '
          '${report.kategori}';

      return report.status == _taskStatus &&
          searchable
              .toLowerCase()
              .contains(_search.toLowerCase());
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [

        const SizedBox(height: 16),

        TextFormField(
          initialValue: _search,
          onChanged: (value) {
            setState(() => _search = value);
          },
          decoration: InputDecoration(
            hintText: 'Cari tugas perbaikan...',
            prefixIcon: const Icon(
              Icons.search,
              color: TechnicianColors.muted,
            ),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius:
                  BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),

        const SizedBox(height: 16),

        _tabs(
          ['ditugaskan', 'dikerjakan'],
          _taskStatus,
          (value) {
            setState(() => _taskStatus = value);
          },
          reports,
        ),

        const SizedBox(height: 16),

        if (list.isEmpty)
          _empty(
            _search.isNotEmpty
                ? 'Tugas tidak ditemukan'
                : 'Tidak ada tugas pada tab ini',
          )
        else
          ...list.map(_card),
      ],
    );
  }

  // ==========================================
  // HALAMAN RIWAYAT PEKERJAAN
  // ==========================================

  Widget _history(
    List<TechnicianReport> reports,
  ) {
    final list = reports.where((report) {
      return report.status != 'ditugaskan' &&
          (_historyStatus == 'semua' ||
              report.status == _historyStatus);
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Pantau pekerjaan yang sedang '
          'ditangani dan telah diselesaikan.',
          style: TextStyle(
            color: TechnicianColors.muted,
            fontSize: 13,
          ),
        ),

        const SizedBox(height: 18),

        _summary(
          reports,
          ['dikerjakan', 'selesai'],
        ),

        const SizedBox(height: 20),

        _heading('Riwayat Pekerjaan'),

        const SizedBox(height: 12),

        _tabs(
          ['semua', 'dikerjakan', 'selesai'],
          _historyStatus,
          (value) {
            setState(() => _historyStatus = value);
          },
          reports,
        ),

        const SizedBox(height: 16),

        if (list.isEmpty)
          _empty('Belum ada riwayat pekerjaan')
        else
          ...list.map(_card),
      ],
    );
  }

  // ==========================================
  // KARTU LAPORAN
  // ==========================================

  Widget _card(TechnicianReport report) {
    final date = report.selesaiPada ??
        report.dimulaiPada ??
        report.dibuatPada;

    final color = _colors[report.status] ??
        TechnicianColors.muted;

    final location = [
      report.gedung,
      report.ruangan,
    ].where((value) => value.isNotEmpty).join(' · ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(
            color: TechnicianColors.lightGreen,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),

          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => TaskDetailScreen(
                  report: report,
                ),
              ),
            );
          },

          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withValues(
                      alpha: 0.12,
                    ),
                    borderRadius:
                        BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _icons[report.status],
                    color: color,
                    size: 24,
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        report.judul,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: TechnicianColors.ink,
                        ),
                      ),

                      const SizedBox(height: 5),

                      if (report.kategori.isNotEmpty)
                        Text(
                          report.kategori,
                          style: const TextStyle(
                            fontSize: 12,
                            color: TechnicianColors.muted,
                          ),
                        ),

                      if (location.isNotEmpty)
                        Text(
                          location,
                          style: const TextStyle(
                            fontSize: 13,
                            color: TechnicianColors.muted,
                          ),
                        ),

                      if (date != null)
                        Text(
                          MaterialLocalizations.of(
                            context,
                          ).formatCompactDate(date),
                          style: const TextStyle(
                            fontSize: 12,
                            color: TechnicianColors.muted,
                          ),
                        ),

                      const SizedBox(height: 8),

                      StatusBadge(
                        status: report.status,
                      ),
                    ],
                  ),
                ),

                const Icon(
                  Icons.chevron_right,
                  color: TechnicianColors.muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================
  // TAMPILAN DATA KOSONG
  // ==========================================

  Widget _empty(String message) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 38,
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: TechnicianColors.lightGreen,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.inbox_outlined,
              size: 42,
              color: TechnicianColors.muted,
            ),
          ),

          const SizedBox(height: 14),

          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: TechnicianColors.ink,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 6),

          const Text(
            'Data akan ditampilkan ketika tersedia.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: TechnicianColors.muted,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // HALAMAN AKUN DAN PENGATURAN
  // ==========================================

  Widget _account(
    String name,
    Map<String, dynamic>? data,
    bool error,
  ) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                TechnicianColors.primaryDark,
                TechnicianColors.primary,
              ],
            ),
            borderRadius:
                BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              const CircleAvatar(
                radius: 40,
                backgroundColor: Colors.white24,
                child: Icon(
                  Icons.person,
                  color: Colors.white,
                  size: 44,
                ),
              ),

              const SizedBox(height: 14),

              Text(
                name,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),

              const SizedBox(height: 5),

              Text(
                _user?.email ?? '-',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                ),
              ),

              const SizedBox(height: 12),

              Container(
                padding:
                    const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius:
                      BorderRadius.circular(20),
                ),
                child: const Text(
                  'Teknisi Fasilitas',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),

        if (error)
          const Padding(
            padding: EdgeInsets.all(8),
            child: Text(
              'Profil Firestore belum dapat dibaca.',
            ),
          ),

        const SizedBox(height: 24),

        _heading('Informasi Akun'),

        const SizedBox(height: 10),

        _panel(
          Column(
            children: [
              ListTile(
                leading: const Icon(
                  Icons.badge_outlined,
                  color: TechnicianColors.primary,
                ),
                title: const Text('Jenis Akun'),
                subtitle: Text(
                  '${data?['jenisAkun'] ?? '-'}',
                ),
              ),

              const Divider(),

              ListTile(
                leading: const Icon(
                  Icons.verified_user_outlined,
                  color: TechnicianColors.primary,
                ),
                title: const Text('Role Pengguna'),
                subtitle: Text(
                  '${data?['role'] ?? '-'}',
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        _heading('Pengaturan'),

        const SizedBox(height: 10),

        _panel(
          Column(
            children: [
              _accountMenu(
                  Icons.edit_outlined,
                  'Edit Profil',
                  () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ProfilePage(),
                      ),
                    );
                  },
                ),

              const Divider(),

              _accountMenu(
  Icons.notifications_outlined,
  'Notifikasi',
  () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NotificationPage(
          onOpenNotification: (item) async {
            final report = await TechnicianReportService()
                .streamReport(item.reportId)
                .first;

            if (!mounted) return;

            if (report == null) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Tugas tidak ditemukan atau bukan milik kamu.'),
                ),
              );
              return;
            }

            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => TaskDetailScreen(report: report),
              ),
            );
          },
        ),
      ),
    );
  },
),

              const Divider(),

              _accountMenu(
                Icons.info_outline,
                'Tentang FasPro',
                () => _info(
                  'Tentang FasPro',
                  'FasPro\n'
                      'Facility Problem Reporting\n\n'
                      'Aplikasi pelaporan dan '
                      'pengelolaan perbaikan '
                      'fasilitas kampus.\n\n'
                      'Report Problems, '
                      'Improve Facilities.\n\n'
                      'Versi 1.0.0',
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        SizedBox(
          height: 52,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor:
                  Colors.red.shade700,
              side: BorderSide(
                color: Colors.red.shade200,
              ),
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(14),
              ),
            ),
            onPressed: _logout,
            icon: const Icon(Icons.logout),
            label: const Text(
              'Keluar dari Akun',
              style: TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),

        const SizedBox(height: 20),

        const Text(
          'FasPro v1.0.0',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            color: TechnicianColors.muted,
          ),
        ),
      ],
    );
  }

  Widget _accountMenu(
    IconData icon,
    String title,
    VoidCallback onTap,
  ) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: TechnicianColors.lightGreen,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          icon,
          color: TechnicianColors.primary,
          size: 21,
        ),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right,
        color: TechnicianColors.muted,
      ),
      onTap: onTap,
    );
  }

  // ==========================================
  // DIALOG INFORMASI
  // ==========================================

  Future<void> _info(
    String title,
    String content,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // LOGOUT
  // ==========================================

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text('Keluar dari Akun?'),
        content: const Text(
          'Apakah kamu yakin ingin keluar '
          'dari akun teknisi?',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
            ),
            onPressed: () =>
                Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await AuthService().logout();
    } catch (e) {
      if (mounted) {
        _info('Gagal Keluar', '$e');
      }
    }
  }
}
