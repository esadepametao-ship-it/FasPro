
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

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

class _AdminDetailLaporanPageState
    extends State<AdminDetailLaporanPage> {
  final AdminService _service = AdminService();
  final TechnicianReplacementService _replacementService =
      TechnicianReplacementService();

  bool _loading = false;

  Future<void> _verifikasi() async {
    setState(() => _loading = true);

    try {
      await _service.verifikasiLaporan(widget.laporanId);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Laporan diverifikasi')),
      );

      Navigator.pop(context);
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _tolak() async {
    final ctrl = TextEditingController();

    final alasan = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Tolak Laporan'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'Alasan penolakan',
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.pop(context, ctrl.text.trim()),
            child: const Text('Tolak'),
          ),
        ],
      ),
    );

    ctrl.dispose();

    if (alasan == null || alasan.isEmpty) return;

    setState(() => _loading = true);

    try {
      await _service.tolakLaporan(widget.laporanId, alasan);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Laporan ditolak')),
      );

      Navigator.pop(context);
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // Penugasan teknisi pertama kali.
  Future<void> _tugaskan() async {
    try {
      final teknisiList = await _service.getDaftarTeknisi();

      if (!mounted) return;

      if (teknisiList.isEmpty) {
        _showMessage('Belum ada teknisi.');
        return;
      }

      final chosen = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (_) => SimpleDialog(
          title: const Text('Pilih Teknisi'),
          children: teknisiList.map((t) {
            return SimpleDialogOption(
              onPressed: () => Navigator.pop(context, t),
              child: Text(
                '${t['nama'] ?? t['email'] ?? t['id']}',
              ),
            );
          }).toList(),
        ),
      );

      if (chosen == null) return;

      setState(() => _loading = true);

      await _service.tugaskanTeknisi(
        widget.laporanId,
        chosen['id'],
      );

      if (!mounted) return;

      _showMessage('Teknisi berhasil ditugaskan.');
      Navigator.pop(context);
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // Mengganti teknisi yang sudah ditugaskan.
  Future<void> _gantiTeknisi(String teknisiLamaId) async {
    try {
      final teknisiList =
          await _replacementService.getDaftarTeknisi();

      if (!mounted) return;

      // Teknisi yang sedang bertugas tidak ditampilkan.
      final teknisiTersedia = teknisiList
          .where((t) => t['id'] != teknisiLamaId)
          .toList();

      if (teknisiTersedia.isEmpty) {
        _showMessage('Tidak ada teknisi pengganti.');
        return;
      }

      final chosen = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (_) => SimpleDialog(
          title: const Text('Pilih Teknisi Pengganti'),
          children: teknisiTersedia.map((t) {
            return SimpleDialogOption(
              onPressed: () => Navigator.pop(context, t),
              child: Text(
                '${t['nama'] ?? t['email'] ?? t['id']}',
              ),
            );
          }).toList(),
        ),
      );

      if (chosen == null) return;

      setState(() => _loading = true);

      await _replacementService.gantiTeknisi(
        laporanId: widget.laporanId,
        teknisiBaruId: chosen['id'],
      );

      if (!mounted) return;

      _showMessage('Teknisi berhasil diganti.');
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showMessage(String message) {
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
        title: const Text('Detail Laporan'),
      ),
      body: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance
            .collection('reports')
            .doc(widget.laporanId)
            .get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(
              child: Text('Data tidak ditemukan'),
            );
          }

          final data =
              snapshot.data!.data() as Map<String, dynamic>;

          final status = data['status'] ?? '-';
          final teknisiId = data['teknisiId']?.toString() ?? '';

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data['judul'] ?? '-',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text('Status: $status'),
                const SizedBox(height: 8),
                Text('Deskripsi: ${data['deskripsi'] ?? '-'}'),
                const SizedBox(height: 8),
                Text('Kategori: ${data['kategori'] ?? '-'}'),
                Text('Gedung: ${data['gedung'] ?? '-'}'),
                Text('Ruangan: ${data['ruangan'] ?? '-'}'),

                if (teknisiId.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text('ID Teknisi: $teknisiId'),
                ],

                if (data['alasan_penolakan'] != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Alasan ditolak: ${data['alasan_penolakan']}',
                  ),
                ],

                const SizedBox(height: 20),

                if (status == 'menunggu_verifikasi') ...[
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _loading ? null : _verifikasi,
                          child: const Text('Verifikasi'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _loading ? null : _tolak,
                          child: const Text('Tolak'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _loading ? null : _tugaskan,
                      child: const Text('Tugaskan Teknisi'),
                    ),
                  ),
                ],

                if (teknisiId.isNotEmpty &&
                    (status == 'ditugaskan' ||
                        status == 'dikerjakan')) ...[
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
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
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
