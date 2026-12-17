import '../services/technician_replacement_service.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:faspro/core/theme/app_colors.dart';
import '../services/admin_service.dart';

class AdminDetailLaporanPage extends StatefulWidget {
  final String laporanId;

  const AdminDetailLaporanPage({
    super.key,
    required this.laporanId,
  });

  @override
  State<AdminDetailLaporanPage> createState() =>
      _AdminDetailLaporanPageState();
}

class _AdminDetailLaporanPageState
    extends State<AdminDetailLaporanPage> {
  final AdminService _service = AdminService();
  final TechnicianReplacementService _replacementService =
    TechnicianReplacementService();
  bool _loading = false;

  String _text(dynamic value, [String fallback = '-']) {
    if (value == null || value.toString().trim().isEmpty) {
      return fallback;
    }
    return value.toString();
  }

  String _formatStatus(String status) {
    return status
        .split('_')
        .map((word) => word.isEmpty
            ? ''
            : '${word[0].toUpperCase()}${word.substring(1)}')
        .join(' ');
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'menunggu_verifikasi':
        return const Color(0xFFF59E0B);
      case 'diverifikasi':
        return const Color(0xFF2563EB);
      case 'ditolak':
        return const Color(0xFFDC2626);
      case 'ditugaskan':
        return const Color(0xFF7C3AED);
      case 'dikerjakan':
        return const Color(0xFF0891B2);
      case 'selesai':
        return const Color(0xFF16A34A);
      default:
        return AppColors.muted;
    }
  }

  String _formatTanggal(dynamic value) {
    DateTime? date;

    if (value is Timestamp) {
      date = value.toDate();
    } else if (value is DateTime) {
      date = value;
    } else if (value is String) {
      date = DateTime.tryParse(value);
    }

    if (date == null) return 'Waktu belum tersedia';

    final local = date.toLocal();

    String two(int number) =>
        number.toString().padLeft(2, '0');

    return '${two(local.day)}/${two(local.month)}/${local.year}'
        ' • ${two(local.hour)}:${two(local.minute)} WIB';
  }

  Future<void> _jalankanAksi(
    Future<void> Function() action,
    String pesan,
  ) async {
    setState(() => _loading = true);

    try {
      await action();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(pesan),
          backgroundColor: const Color(0xFF15803D),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _verifikasi() async {
    await _jalankanAksi(
      () => _service.verifikasiLaporan(widget.laporanId),
      'Laporan berhasil diverifikasi.',
    );
  }

  Future<void> _tolak() async {
    final controller = TextEditingController();

    final alasan = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text(
          'Tolak Laporan',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: TextField(
          controller: controller,
          maxLines: 4,
          decoration: InputDecoration(
            hintText: 'Tuliskan alasan penolakan...',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              if (controller.text.trim().isEmpty) return;

              Navigator.pop(
                dialogContext,
                controller.text.trim(),
              );
            },
            child: const Text('Tolak Laporan'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (alasan == null || alasan.isEmpty) return;

    await _jalankanAksi(
      () => _service.tolakLaporan(
        widget.laporanId,
        alasan,
      ),
      'Laporan berhasil ditolak.',
    );
  }

  Future<void> _tugaskan() async {
    try {
      final teknisiList =
          await _service.getDaftarTeknisi();

      if (!mounted) return;

      if (teknisiList.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Belum ada teknisi terdaftar.'),
          ),
        );
        return;
      }

      final chosen =
          await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (dialogContext) => SimpleDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text(
            'Pilih Teknisi',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          children: teknisiList.map((t) {
            return SimpleDialogOption(
              onPressed: () {
                Navigator.pop(dialogContext, t);
              },
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: AppColors.lightGreen,
                  child: Icon(
                    Icons.engineering,
                    color: AppColors.primary,
                  ),
                ),
                title: Text(
                  _text(
                    t['nama'] ?? t['name'],
                    'Teknisi',
                  ),
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  _text(t['email']),
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: const Icon(
                  Icons.chevron_right,
                ),
              ),
            );
          }).toList(),
        ),
      );

      if (chosen == null || !mounted) return;

      final teknisiId = chosen['id']?.toString();

      if (teknisiId == null || teknisiId.isEmpty) {
        throw Exception('UID teknisi tidak ditemukan.');
      }

      await _jalankanAksi(
        () => _service.tugaskanTeknisi(
          widget.laporanId,
          teknisiId,
        ),
        'Teknisi berhasil ditugaskan.',
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memilih teknisi: $e')),
      );
    }
  }
Future<void> _gantiTeknisi(String teknisiLamaId) async {
  try {
    final teknisiList =
        await _replacementService.getDaftarTeknisi();

    if (!mounted) return;

    final teknisiTersedia = teknisiList
        .where((t) => t['id']?.toString() != teknisiLamaId)
        .toList();

    if (teknisiTersedia.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Belum ada teknisi pengganti yang tersedia.'),
        ),
      );
      return;
    }

    final chosen = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: const Text(
          'Pilih Teknisi Pengganti',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        children: teknisiTersedia.map((t) {
          return SimpleDialogOption(
            onPressed: () {
              Navigator.pop(dialogContext, t);
            },
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(
                backgroundColor: AppColors.lightGreen,
                child: Icon(
                  Icons.engineering,
                  color: AppColors.primary,
                ),
              ),
              title: Text(
                _text(t['nama'] ?? t['name'], 'Teknisi'),
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                _text(t['email']),
                style: const TextStyle(fontSize: 12),
              ),
              trailing: const Icon(Icons.chevron_right),
            ),
          );
        }).toList(),
      ),
    );

    if (chosen == null || !mounted) return;

    final teknisiBaruId = chosen['id']?.toString();

    if (teknisiBaruId == null || teknisiBaruId.isEmpty) {
      throw Exception('UID teknisi pengganti tidak ditemukan.');
    }

    await _jalankanAksi(
      () => _replacementService.gantiTeknisi(
        laporanId: widget.laporanId,
        teknisiBaruId: teknisiBaruId,
      ),
      'Teknisi berhasil diganti.',
    );
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Gagal mengganti teknisi: $e'),
        backgroundColor: Colors.red,
      ),
    );
  }
}
  Widget _section({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                color: AppColors.primary,
                size: 21,
              ),
              const SizedBox(width: 9),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _infoRow(
    String label,
    dynamic value, {
    IconData? icon,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 17,
              color: AppColors.primary,
            ),
            const SizedBox(width: 9),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _text(value),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFoto(
    String? url, {
    String judul = 'Foto Bukti Kerusakan',
  }) {
    if (url == null || url.trim().isEmpty) {
      return Container(
        height: 130,
        width: double.infinity,
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F4),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.image_not_supported_outlined,
              size: 35,
              color: AppColors.muted,
            ),
            SizedBox(height: 8),
            Text(
              'Tidak ada foto tersedia',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 12,
              ),
            ),
          ],
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: () {
          showDialog(
            context: context,
            builder: (_) => Dialog(
              backgroundColor: Colors.black,
              insetPadding: const EdgeInsets.all(12),
              child: InteractiveViewer(
                child: Image.network(
                  url,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) =>
                      const Center(
                    child: Icon(
                      Icons.broken_image,
                      color: Colors.white,
                      size: 60,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
        child: Image.network(
          url,
          width: double.infinity,
          height: 190,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;

            return const SizedBox(
              height: 190,
              child: Center(
                child: CircularProgressIndicator(),
              ),
            );
          },
          errorBuilder: (_, __, ___) {
            return Container(
              height: 190,
              color: const Color(0xFFF1F5F4),
              child: const Center(
                child: Icon(
                  Icons.broken_image_outlined,
                  size: 40,
                  color: AppColors.muted,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildTeknisi(String teknisiId) {
    if (teknisiId.isEmpty) {
      return const Text(
        'Belum ada teknisi yang ditugaskan.',
        style: TextStyle(color: AppColors.muted),
      );
    }

    return FutureBuilder<
        DocumentSnapshot<Map<String, dynamic>>>(
      future: FirebaseFirestore.instance
          .collection('users')
          .doc(teknisiId)
          .get(),
      builder: (context, snapshot) {
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const LinearProgressIndicator();
        }

        final data = snapshot.data?.data();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _text(data?['nama'] ?? data?['name'], 'Teknisi'),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _text(data?['email']),
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'UID: $teknisiId',
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.muted,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTindakan(String status, String teknisiId) {
    if (_loading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (status == 'menunggu_verifikasi') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Periksa informasi dan foto bukti sebelum '
            'menentukan keputusan.',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _verifikasi,
              icon: const Icon(Icons.verified_outlined),
              label: const Text('Verifikasi Laporan'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF15803D),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 9),
          SizedBox(
            height: 46,
            child: OutlinedButton.icon(
              onPressed: _tolak,
              icon: const Icon(Icons.cancel_outlined),
              label: const Text('Tolak Laporan'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFDC2626),
                side: const BorderSide(
                  color: Color(0xFFDC2626),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (status == 'diverifikasi') {
      return SizedBox(
        width: double.infinity,
        height: 48,
        child: ElevatedButton.icon(
          onPressed: _tugaskan,
          icon: const Icon(Icons.engineering),
          label: const Text('Tugaskan Teknisi'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      );
    }
    if ((status == 'ditugaskan' || status == 'dikerjakan') &&
    teknisiId.isNotEmpty) {
  return SizedBox(
    width: double.infinity,
    height: 48,
    child: ElevatedButton.icon(
      onPressed: () => _gantiTeknisi(teknisiId),
      icon: const Icon(Icons.swap_horiz),
      label: const Text('Ganti Teknisi'),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    ),
  );
}
    String message;

    switch (status) {
      case 'ditolak':
        message = 'Laporan telah ditolak.';
        break;
      case 'ditugaskan':
        message = 'Laporan telah diberikan kepada teknisi.';
        break;
      case 'dikerjakan':
        message = 'Teknisi sedang mengerjakan laporan.';
        break;
      case 'selesai':
        message = 'Laporan telah selesai ditangani.';
        break;
      default:
        message = 'Tidak ada tindakan tersedia.';
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _statusColor(status).withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline,
            color: _statusColor(status),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: _statusColor(status),
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetail(Map<String, dynamic> data) {
    final status = _text(data['status'], 'unknown');

    final judul = _text(
      data['judul'] ?? data['title'],
      'Tanpa Judul',
    );

    final fotoUrl = data['fotoUrl']?.toString();

    final alasan = data['alasanPenolakan'] ??
        data['alasan_penolakan'];

    final teknisiId = data['teknisiId']?.toString() ?? '';

    final fotoHasil = (data['fotoHasilUrls'] is List)
        ? (data['fotoHasilUrls'] as List)
            .whereType<String>()
            .where((url) => url.trim().isNotEmpty)
            .toList()
        : <String>[];

    final anonymous = data['isAnonymous'] == true;

    final namaPelapor = anonymous
        ? 'Anonim'
        : _text(data['namaPelapor'], 'Identitas tidak tersedia');

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // HEADER LAPORAN
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.primaryDark,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: _statusColor(status),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _formatStatus(status),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  judul,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today,
                      color: Colors.white70,
                      size: 14,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        _formatTanggal(
                          data['createdAt'] ??
                              data['dibuatPada'] ??
                              data['created_at'],
                        ),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // IDENTITAS PELAPOR
          _section(
            title: 'Informasi Pelapor',
            icon: Icons.person_outline,
            child: Column(
              children: [
                _infoRow(
                  'Nama Pelapor',
                  namaPelapor,
                  icon: Icons.person,
                ),
                _infoRow(
                  'ID Laporan',
                  widget.laporanId,
                  icon: Icons.confirmation_number_outlined,
                ),
                _infoRow(
                  'UID Pelapor',
                  data['uidPelapor'],
                  icon: Icons.fingerprint,
                ),
              ],
            ),
          ),

          // INFORMASI KERUSAKAN
          _section(
            title: 'Informasi Kerusakan',
            icon: Icons.description_outlined,
            child: Column(
              children: [
                _infoRow(
                  'Kategori',
                  data['kategori'],
                  icon: Icons.category_outlined,
                ),
                _infoRow(
                  'Deskripsi Kerusakan',
                  data['deskripsi'] ?? data['description'],
                  icon: Icons.article_outlined,
                ),
              ],
            ),
          ),

          // LOKASI
          _section(
            title: 'Lokasi Kerusakan',
            icon: Icons.location_on_outlined,
            child: Column(
              children: [
                _infoRow('Fakultas', data['fakultas']),
                _infoRow('Gedung', data['gedung']),
                _infoRow('Lantai', data['lantai']),
                _infoRow('Ruangan', data['ruangan']),
              ],
            ),
          ),

          // FOTO BUKTI
          _section(
            title: 'Foto Bukti Kerusakan',
            icon: Icons.camera_alt_outlined,
            child: _buildFoto(fotoUrl),
          ),

          // ALASAN PENOLAKAN
          if (alasan != null &&
              alasan.toString().trim().isNotEmpty)
            _section(
              title: 'Alasan Penolakan',
              icon: Icons.warning_amber_rounded,
              child: Text(
                alasan.toString(),
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.ink,
                ),
              ),
            ),

          // INFORMASI TEKNISI
          if (teknisiId.isNotEmpty)
            _section(
              title: 'Teknisi yang Ditugaskan',
              icon: Icons.engineering_outlined,
              child: _buildTeknisi(teknisiId),
            ),

          // WAKTU PENGERJAAN
          if (data['dimulaiPada'] != null ||
              data['selesaiPada'] != null)
            _section(
              title: 'Waktu Pengerjaan',
              icon: Icons.schedule,
              child: Column(
                children: [
                  _infoRow(
                    'Mulai Pengerjaan',
                    _formatTanggal(data['dimulaiPada']),
                  ),
                  _infoRow(
                    'Selesai Pengerjaan',
                    _formatTanggal(data['selesaiPada']),
                  ),
                ],
              ),
            ),

          // HASIL PERBAIKAN
          if (data['catatanTeknisi'] != null ||
              fotoHasil.isNotEmpty)
            _section(
              title: 'Hasil Pengerjaan Teknisi',
              icon: Icons.task_alt,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (data['catatanTeknisi'] != null) ...[
                    const Text(
                      'Catatan Teknisi',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      data['catatanTeknisi'].toString(),
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 14,
                      ),
                    ),
                  ],
                  if (fotoHasil.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    const Text(
                      'Foto Hasil Perbaikan',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...fotoHasil.map(
                      (url) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _buildFoto(
                          url,
                          judul: 'Foto Hasil',
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

          // TINDAKAN ADMIN
          _section(
            title: 'Tindakan Admin',
            icon: Icons.admin_panel_settings_outlined,
            child: _buildTindakan(status, teknisiId),
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F6),
      appBar: AppBar(
        backgroundColor: AppColors.primaryDark,
        foregroundColor: AppColors.white,
        elevation: 0,
        title: const Text(
          'Detail Laporan',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: StreamBuilder<
          DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('reports')
            .doc(widget.laporanId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Gagal mengambil laporan: ${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            );
          }

          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (!snapshot.hasData ||
              !snapshot.data!.exists) {
            return const Center(
              child: Text('Laporan tidak ditemukan.'),
            );
          }

          final data = snapshot.data!.data();

          if (data == null) {
            return const Center(
              child: Text('Data laporan kosong.'),
            );
          }

          return _buildDetail(data);
        },
      ),
    );
  }
}
