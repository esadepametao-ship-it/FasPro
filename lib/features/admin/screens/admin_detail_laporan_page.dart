import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:faspro/core/theme/app_colors.dart';

import '../services/admin_service.dart';
import '../services/technician_replacement_service.dart';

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

class _AdminDetailLaporanPageState extends State<AdminDetailLaporanPage> {
  final AdminService _service = AdminService();
  final TechnicianReplacementService _replacementService =
      TechnicianReplacementService();

  bool _loading = false;
  late Future<DocumentSnapshot> _laporanFuture;

  @override
  void initState() {
    super.initState();
    _laporanFuture = _loadLaporan();
  }

  Future<DocumentSnapshot> _loadLaporan() {
    return FirebaseFirestore.instance
        .collection('reports')
        .doc(widget.laporanId)
        .get();
  }

  String _formatStatus(String status) {
    if (status.isEmpty) return '-';

    return status
        .split('_')
        .map(
          (word) => word.isEmpty
              ? ''
              : word[0].toUpperCase() + word.substring(1).toLowerCase(),
        )
        .join(' ');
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

  Future<void> _verifikasi() async {
    setState(() => _loading = true);

    try {
      await _service.verifikasiLaporan(widget.laporanId);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Laporan berhasil diverifikasi.')),
      );
      Navigator.pop(context);
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _tolak() async {
    final controller = TextEditingController();

    final alasan = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text('Tolak Laporan'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Alasan penolakan',
            border: OutlineInputBorder(),
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Tolak'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (alasan == null || alasan.isEmpty) return;

    setState(() => _loading = true);

    try {
      await _service.tolakLaporan(widget.laporanId, alasan);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Laporan berhasil ditolak.')),
      );
      Navigator.pop(context);
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  // Penugasan teknisi pertama kali.
  Future<void> _tugaskan() async {
    setState(() => _loading = true);

    try {
      final teknisiList = await _service.getDaftarTeknisi();

      if (!mounted) return;

      if (teknisiList.isEmpty) {
        _showMessage('Belum ada teknisi yang tersedia.');
        return;
      }

      final chosen = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (dialogContext) => SimpleDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Pilih Teknisi'),
          children: teknisiList.map<Widget>((teknisi) {
            final nama = teknisi['nama'] ??
                teknisi['name'] ??
                teknisi['email'] ??
                teknisi['id'] ??
                'Teknisi';

            return SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, teknisi),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: AppColors.lightGreen,
                      child: Icon(
                        Icons.engineering,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        nama.toString(),
                        style: const TextStyle(color: AppColors.ink),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      );

      if (chosen == null) return;

      final teknisiId = chosen['id']?.toString() ?? '';
      if (teknisiId.isEmpty) {
        _showMessage('ID teknisi tidak ditemukan.');
        return;
      }

      await _service.tugaskanTeknisi(widget.laporanId, teknisiId);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Teknisi berhasil ditugaskan.')),
      );
      Navigator.pop(context);
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  // Mengganti teknisi yang sudah ditugaskan.
  Future<void> _gantiTeknisi(String teknisiLamaId) async {
    setState(() => _loading = true);

    try {
      final teknisiList = await _replacementService.getDaftarTeknisi();

      if (!mounted) return;

      final teknisiTersedia = teknisiList
          .where((teknisi) => teknisi['id']?.toString() != teknisiLamaId)
          .toList();

      if (teknisiTersedia.isEmpty) {
        _showMessage('Tidak ada teknisi pengganti yang tersedia.');
        return;
      }

      final chosen = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (dialogContext) => SimpleDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Pilih Teknisi Pengganti'),
          children: teknisiTersedia.map<Widget>((teknisi) {
            final nama = teknisi['nama'] ??
                teknisi['name'] ??
                teknisi['email'] ??
                teknisi['id'] ??
                'Teknisi';

            return SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, teknisi),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    const Icon(
                      Icons.engineering,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(nama.toString())),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      );

      if (chosen == null) return;

      final teknisiBaruId = chosen['id']?.toString() ?? '';
      if (teknisiBaruId.isEmpty) {
        _showMessage('ID teknisi pengganti tidak ditemukan.');
        return;
      }

      await _replacementService.gantiTeknisi(
        laporanId: widget.laporanId,
        teknisiBaruId: teknisiBaruId,
      );

      if (!mounted) return;

      setState(() {
        _laporanFuture = _loadLaporan();
      });
      _showMessage('Teknisi berhasil diganti.');
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _showError(Object error) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Terjadi kesalahan: $error')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primaryDark,
        foregroundColor: AppColors.white,
        elevation: 0,
        title: const Text(
          'Detail Laporan',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: FutureBuilder<DocumentSnapshot>(
        future: _laporanFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Gagal memuat detail laporan: ${snapshot.error}'),
              ),
            );
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text('Data tidak ditemukan'));
          }

          final rawData = snapshot.data!.data();
          if (rawData is! Map<String, dynamic>) {
            return const Center(child: Text('Format data laporan tidak valid'));
          }

          final data = rawData;
          final status = (data['status'] ?? '-').toString();
          final judul =
              (data['judul'] ?? data['title'] ?? '-').toString();
          final deskripsi =
              (data['deskripsi'] ?? data['description'] ?? '-').toString();
          final kategori =
              (data['kategori'] ?? data['category'] ?? '-').toString();
          final gedung =
              (data['gedung'] ?? data['lokasi'] ?? '-').toString();
          final ruangan = (data['ruangan'] ?? '-').toString();
          final teknisiId = data['teknisiId']?.toString() ?? '';
          final alasan =
              data['alasanPenolakan'] ?? data['alasan_penolakan'];

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _statusColor(status).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _formatStatus(status),
                    style: TextStyle(
                      color: _statusColor(status),
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  judul,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 16),
                _infoCard(
                  icon: Icons.description_outlined,
                  label: 'Deskripsi',
                  value: deskripsi,
                ),
                _infoCard(
                  icon: Icons.category_outlined,
                  label: 'Kategori',
                  value: kategori,
                ),
                _infoCard(
                  icon: Icons.business_outlined,
                  label: 'Gedung',
                  value: gedung,
                ),
                _infoCard(
                  icon: Icons.meeting_room_outlined,
                  label: 'Ruangan',
                  value: ruangan,
                ),
                if (teknisiId.isNotEmpty)
                  _infoCard(
                    icon: Icons.engineering_outlined,
                    label: 'ID Teknisi yang Bertugas',
                    value: teknisiId,
                  ),
                if (alasan != null && alasan.toString().trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDC2626).withOpacity(0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFDC2626).withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          color: Color(0xFFDC2626),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Alasan Penolakan',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFDC2626),
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                alasan.toString(),
                                style: const TextStyle(color: AppColors.ink),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                if (status == 'menunggu_verifikasi') ...[
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF16A34A),
                            foregroundColor: AppColors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: _loading ? null : _verifikasi,
                          icon: const Icon(Icons.check_circle, size: 18),
                          label: const Text('Verifikasi'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFDC2626),
                            side: const BorderSide(
                              color: Color(0xFFDC2626),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: _loading ? null : _tolak,
                          icon: const Icon(Icons.cancel, size: 18),
                          label: const Text('Tolak'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _loading ? null : _tugaskan,
                      icon: const Icon(Icons.engineering, size: 18),
                      label: const Text('Tugaskan Teknisi'),
                    ),
                  ),
                ],
                if (teknisiId.isNotEmpty &&
                    (status == 'ditugaskan' || status == 'dikerjakan')) ...[
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _loading
                          ? null
                          : () => _gantiTeknisi(teknisiId),
                      icon: const Icon(Icons.swap_horiz),
                      label: const Text('Ganti Teknisi'),
                    ),
                  ),
                ],
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _infoCard({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 20),
          const SizedBox(width: 12),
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
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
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
}
