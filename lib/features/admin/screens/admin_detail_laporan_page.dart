import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:faspro/core/theme/app_colors.dart';
import '../services/admin_service.dart';

class AdminDetailLaporanPage extends StatefulWidget {
  final String laporanId;
  const AdminDetailLaporanPage({super.key, required this.laporanId});

  @override
  State<AdminDetailLaporanPage> createState() => _AdminDetailLaporanPageState();
}

class _AdminDetailLaporanPageState extends State<AdminDetailLaporanPage> {
  final AdminService _service = AdminService();
  bool _loading = false;

  // Format status biar huruf awal kapital & rapi
  String _formatStatus(String s) {
    if (s.isEmpty) return '-';
    return s
        .split('_')
        .map((w) => w.isEmpty
            ? ''
            : w[0].toUpperCase() + w.substring(1).toLowerCase())
        .join(' ');
  }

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

  Future<void> _verifikasi() async {
    setState(() => _loading = true);
    await _service.verifikasiLaporan(widget.laporanId);
    setState(() => _loading = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Laporan diverifikasi')));
      Navigator.pop(context);
    }
  }

  Future<void> _tolak() async {
    final ctrl = TextEditingController();
    final alasan = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Tolak Laporan'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
              labelText: 'Alasan penolakan', border: OutlineInputBorder()),
          maxLines: 3,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626)),
            onPressed: () => Navigator.pop(context, ctrl.text.trim()),
            child: const Text('Tolak'),
          ),
        ],
      ),
    );
    if (alasan == null || alasan.isEmpty) return;
    setState(() => _loading = true);
    await _service.tolakLaporan(widget.laporanId, alasan);
    setState(() => _loading = false);
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Laporan ditolak')));
      Navigator.pop(context);
    }
  }

  Future<void> _tugaskan() async {
    final teknisiList = await _service.getDaftarTeknisi();
    if (!mounted) return;
    if (teknisiList.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Belum ada teknisi')));
      return;
    }
    final chosen = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => SimpleDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Pilih Teknisi'),
        children: teknisiList.map((t) {
          return SimpleDialogOption(
            onPressed: () => Navigator.pop(context, t),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: AppColors.lightGreen,
                    child: Icon(Icons.engineering,
                        color: AppColors.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                        '${t['nama'] ?? t['name'] ?? t['email'] ?? t['id']}',
                        style: const TextStyle(color: AppColors.ink)),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
    if (chosen == null) return;
    setState(() => _loading = true);
    await _service.tugaskanTeknisi(widget.laporanId, chosen['id']);
    setState(() => _loading = false);
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Teknisi ditugaskan')));
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primaryDark,
        foregroundColor: AppColors.white,
        elevation: 0,
        title: const Text('Detail Laporan',
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance
            .collection('reports')
            .doc(widget.laporanId)
            .get(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snapshot.data!.data() as Map<String, dynamic>?;
          if (data == null) {
            return const Center(child: Text('Data tidak ditemukan'));
          }

          final status = data['status'] ?? '-';
          final judul = data['judul'] ?? data['title'] ?? '-';
          final deskripsi = data['deskripsi'] ?? data['description'] ?? '-';
          final kategori = data['kategori'] ?? data['category'] ?? '-';
          final gedung = data['gedung'] ?? data['lokasi'] ?? '-';
          final ruangan = data['ruangan'] ?? '-';
          final alasan = data['alasanPenolakan'] ?? data['alasan_penolakan'];

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _statusColor(status).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(_formatStatus(status),
                      style: TextStyle(
                          color: _statusColor(status),
                          fontWeight: FontWeight.bold,
                          fontSize: 12)),
                ),
                const SizedBox(height: 12),

                Text(judul,
                    style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppColors.ink)),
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

                if (alasan != null && alasan.toString().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDC2626).withOpacity(0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: const Color(0xFFDC2626).withOpacity(0.3)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.warning_amber_rounded,
                            color: Color(0xFFDC2626)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Alasan Penolakan',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFFDC2626),
                                      fontSize: 12)),
                              const SizedBox(height: 4),
                              Text('$alasan',
                                  style:
                                      const TextStyle(color: AppColors.ink)),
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
                            padding:
                                const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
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
                                color: Color(0xFFDC2626)),
                            padding:
                                const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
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
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _loading ? null : _tugaskan,
                      icon: const Icon(Icons.engineering, size: 18),
                      label: const Text('Tugaskan Teknisi'),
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
                Text(label,
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.muted)),
                const SizedBox(height: 2),
                Text(value,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.ink)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}