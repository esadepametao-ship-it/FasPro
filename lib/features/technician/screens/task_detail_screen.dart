
import 'package:flutter/material.dart';
import '../theme/technician_colors.dart';
import '../models/report.dart';
import '../services/technician_report_service.dart';
import '../widgets/status_badge.dart';

class TaskDetailScreen extends StatefulWidget {
  final TechnicianReport report;

  const TaskDetailScreen({
    super.key,
    required this.report,
  });

  @override
  State<TaskDetailScreen> createState() =>
      _TaskDetailScreenState();
}

class _TaskDetailScreenState
    extends State<TaskDetailScreen> {
  final _service = TechnicianReportService();
  final _noteController = TextEditingController();

  late String _status;
  bool _busy = false;

  static const _steps = [
    'ditugaskan',
    'dikerjakan',
    'selesai',
  ];

  static const _labels = [
    'Ditugaskan',
    'Dikerjakan',
    'Selesai',
  ];

  static const _colors = [
    Color(0xFFB45309),
    Color(0xFF2563EB),
    Color(0xFF15803D),
  ];

  @override
  void initState() {
    super.initState();

    _status = widget.report.status;
    _noteController.text =
        widget.report.catatanTeknisi ?? '';
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  // ==========================================
  // LOGIKA PENGERJAAN
  // ==========================================

  Future<void> _startWork() async {
    final confirmed = await _confirm(
      title: 'Mulai pengerjaan?',
      message:
          'Status tugas akan berubah menjadi Dikerjakan.',
      action: 'Mulai',
    );

    if (confirmed != true || !mounted) return;

    await _perform(
      () => _service.mulaiPengerjaan(
        widget.report.id,
      ),
      'dikerjakan',
    );
  }

  Future<void> _finishWork() async {
    if (_noteController.text.trim().isEmpty) {
      _toast(
        'Catatan hasil perbaikan wajib diisi.',
        error: true,
      );
      return;
    }

    final confirmed = await _confirm(
      title: 'Selesaikan pekerjaan?',
      message:
          'Pastikan pekerjaan sudah selesai. '
          'Catatan perbaikan akan disimpan '
          'dan tugas masuk ke riwayat.',
      action: 'Selesaikan',
    );

    if (confirmed != true || !mounted) return;

    await _perform(
      () => _service.selesaikanPengerjaan(
        id: widget.report.id,
        fotoHasilUrls: widget.report.fotoHasilUrls,
        catatan: _noteController.text.trim(),
      ),
      'selesai',
    );
  }

  Future<void> _perform(
    Future<void> Function() action,
    String newStatus,
  ) async {
    if (_busy) return;

    setState(() => _busy = true);

    try {
      await action();

      if (!mounted) return;

      setState(() => _status = newStatus);

      _toast(
        newStatus == 'selesai'
            ? 'Pekerjaan berhasil diselesaikan.'
            : 'Pengerjaan berhasil dimulai.',
      );

      if (newStatus == 'selesai') {
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        _toast(
          'Gagal menyimpan: $e',
          error: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<bool?> _confirm({
    required String title,
    required String message,
    required String action,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: TechnicianColors.ink,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor:
                  TechnicianColors.primary,
            ),
            onPressed: () =>
                Navigator.pop(ctx, true),
            child: Text(action),
          ),
        ],
      ),
    );
  }

  void _toast(
    String message, {
    bool error = false,
  }) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: error
              ? const Color(0xFFB91C1C)
              : TechnicianColors.primary,
          content: Text(message),
        ),
      );
  }

  // ==========================================
  // TAMPILAN UTAMA
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          TechnicianColors.background,
      appBar: AppBar(
        backgroundColor:
            TechnicianColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Detail Tugas',
          style: TextStyle(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: GestureDetector(
        onTap: () =>
            FocusScope.of(context).unfocus(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            16, 20, 16, 28,
          ),
          children: [
            _progressCard(),
            const SizedBox(height: 14),
            _infoCard(),
            const SizedBox(height: 14),
            _damagePhotoCard(),
            if (_status != 'ditugaskan') ...[
              const SizedBox(height: 14),
              _resultCard(),
            ],
          ],
        ),
      ),
      bottomNavigationBar: _actionBar(),
    );
  }

  Widget _card({
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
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

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: TechnicianColors.ink,
        ),
      ),
    );
  }

  // ==========================================
  // TIMELINE STATUS
  // ==========================================

  Widget _progressCard() {
    final current = _steps.indexOf(_status);

    return _card(
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          _sectionTitle('Progres Pengerjaan'),
          Row(
            children: List.generate(
              _steps.length,
              (index) {
                final reached = index <= current;

                final color = reached
                    ? _colors[index]
                    : TechnicianColors.lightGreen;

                return Expanded(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 3,
                              color: index == 0
                                  ? Colors.transparent
                                  : reached
                                      ? _colors[index]
                                      : TechnicianColors
                                          .lightGreen,
                            ),
                          ),
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: color,
                            ),
                            child: Icon(
                              reached
                                  ? Icons.check_rounded
                                  : Icons.circle,
                              size: reached ? 19 : 8,
                              color: reached
                                  ? Colors.white
                                  : TechnicianColors.muted,
                            ),
                          ),
                          Expanded(
                            child: Container(
                              height: 3,
                              color: index == 2
                                  ? Colors.transparent
                                  : index < current
                                      ? _colors[index + 1]
                                      : TechnicianColors
                                          .lightGreen,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      Text(
                        _labels[index],
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: index == current
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: reached
                              ? _colors[index]
                              : TechnicianColors.muted,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // INFORMASI LAPORAN
  // ==========================================

  Widget _infoCard() {
    final report = widget.report;

    final location = [
      report.gedung,
      report.ruangan,
    ].where((value) => value.isNotEmpty).join(' · ');

    final date = report.dibuatPada == null
        ? '-'
        : MaterialLocalizations.of(context)
            .formatCompactDate(report.dibuatPada!);

    return _card(
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          StatusBadge(status: _status),
          const SizedBox(height: 12),
          Text(
            report.judul,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: TechnicianColors.ink,
            ),
          ),
          const SizedBox(height: 20),
          _infoRow(
            Icons.category_outlined,
            'Kategori',
            report.kategori,
          ),
          _infoRow(
            Icons.location_on_outlined,
            'Lokasi',
            location,
          ),
          _infoRow(
            Icons.calendar_today_outlined,
            'Tanggal laporan',
            date,
          ),
          const Divider(
            height: 28,
            color: TechnicianColors.lightGreen,
          ),
          const Text(
            'Deskripsi kerusakan',
            style: TextStyle(
              fontSize: 13,
              color: TechnicianColors.muted,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            report.deskripsi.isEmpty
                ? 'Tidak ada deskripsi.'
                : report.deskripsi,
            style: const TextStyle(
              fontSize: 14,
              height: 1.6,
              color: TechnicianColors.ink,
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(
    IconData icon,
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 19,
            color: TechnicianColors.accent,
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: TechnicianColors.muted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: TechnicianColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // FOTO KERUSAKAN
  // ==========================================

  Widget _damagePhotoCard() {
    return _card(
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            'Foto Kerusakan dari Pelapor',
          ),
          _photoList(
            widget.report.fotoUrls,
            'Foto kerusakan belum tersedia',
          ),
        ],
      ),
    );
  }

  Widget _photoList(
    List<String> urls,
    String emptyMessage,
  ) {
    if (urls.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: TechnicianColors.background,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.image_outlined,
              size: 40,
              color: TechnicianColors.muted,
            ),
            const SizedBox(height: 10),
            Text(
              emptyMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color: TechnicianColors.muted,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: urls.map((url) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              url,
              height: 180,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, error, stack) {
                return const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'Foto tidak dapat ditampilkan.',
                  ),
                );
              },
            ),
          ),
        );
      }).toList(),
    );
  }

  // ==========================================
  // HASIL DAN CATATAN PERBAIKAN
  // ==========================================

  Widget _resultCard() {
    final finished = _status == 'selesai';

    return _card(
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          _sectionTitle('Hasil Perbaikan'),
          _photoList(
            widget.report.fotoHasilUrls,
            finished
                ? 'Foto hasil belum tersedia'
                : 'Fitur upload foto ditunda sementara',
          ),
          const SizedBox(height: 18),
          const Text(
            'Catatan Hasil Perbaikan',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: TechnicianColors.ink,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _noteController,
            readOnly: finished || _busy,
            maxLines: 4,
            decoration: InputDecoration(
              hintText:
                  'Jelaskan tindakan perbaikan '
                  'yang telah dilakukan...',
              filled: true,
              fillColor: TechnicianColors.background,
              border: OutlineInputBorder(
                borderRadius:
                    BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius:
                    BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: TechnicianColors.primary,
                  width: 1.5,
                ),
              ),
            ),
          ),
          if (!finished) ...[
            const SizedBox(height: 8),
            const Text(
              '* Catatan wajib diisi sebelum '
              'menyelesaikan pekerjaan.',
              style: TextStyle(
                fontSize: 11,
                color: TechnicianColors.muted,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ==========================================
  // TOMBOL AKSI
  // ==========================================

  Widget? _actionBar() {
    if (_status == 'selesai') return null;

    if (_status != 'ditugaskan' &&
        _status != 'dikerjakan') {
      return null;
    }

    final starting = _status == 'ditugaskan';

    return SafeArea(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(
              color: TechnicianColors.lightGreen,
            ),
          ),
        ),
        child: SizedBox(
          width: double.infinity,
          height: 52,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor:
                  TechnicianColors.primary,
              shape: RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(14),
              ),
            ),
            onPressed: _busy
                ? null
                : starting
                    ? _startWork
                    : _finishWork,
            icon: _busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                : Icon(
                    starting
                        ? Icons.play_arrow_rounded
                        : Icons.check_circle_outline,
                  ),
            label: Text(
              _busy
                  ? 'Menyimpan...'
                  : starting
                      ? 'Mulai Pengerjaan'
                      : 'Selesaikan Pekerjaan',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
