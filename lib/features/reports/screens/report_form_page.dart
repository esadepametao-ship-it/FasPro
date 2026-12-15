
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/report_model.dart';
import '../services/report_service.dart';
import '../../profile/services/profile_service.dart';

class ReportFormPage extends StatefulWidget {
  const ReportFormPage({super.key});

  @override
  State<ReportFormPage> createState() => _ReportFormPageState();
}

class _ReportFormPageState extends State<ReportFormPage> {
  final _formKey = GlobalKey<FormState>();

  final _judulController = TextEditingController();
  final _deskripsiController = TextEditingController();

  final ReportService _reportService = ReportService();
  final ProfileService _profileService = ProfileService();

  bool _isSubmitting = false;

  String? _selectedKategori;
  String? _selectedFakultas;
  String? _selectedGedung;
  String? _selectedLantai;
  String? _selectedRuangan;

  final List<String> _kategoriList = [
    'Kelistrikan',
    'Jaringan dan Internet',
    'Perangkat Komputer',
    'Pendingin Ruangan (AC)',
    'Fasilitas Ruangan',
    'Kebersihan',
    'Lainnya',
  ];

  final List<String> _fakultasList = [
    'Fakultas Kedokteran',
    'Fakultas Hukum',
    'Fakultas Pertanian',
    'Fakultas Teknik',
    'Fakultas Kedokteran Gigi',
    'Fakultas Ekonomi dan Bisnis',
    'Fakultas Ilmu Budaya',
    'Fakultas Matematika dan Ilmu Pengetahuan Alam (FMIPA)',
    'Fakultas Ilmu Sosial dan Ilmu Politik (FISIP)',
    'Fakultas Kesehatan Masyarakat (FKM)',
    'Fakultas Farmasi',
    'Fakultas Psikologi',
    'Fakultas Keperawatan',
    'Fakultas Ilmu Komputer dan Teknologi Informasi (Fasilkom-TI)',
    'Fakultas Kehutanan',
    'Fakultas Vokasi',
  ];

  // Data lokasi asli Fasilkom-TI untuk Gedung C dan D.
  Map<String, Map<String, List<String>>> get _lokasiFasilkom {
    return {
      'Gedung C': {
        'Lantai 1': [
          'Ruangan 101',
          'Ruangan 102',
          'Ruangan 103',
          'Ruangan 104',
          'Ruangan 105',
          'Ruangan 106',
          'Toilet',
        ],
        'Lantai 2': [
          'Ruang Sidang',
          'Ruang Administrasi Prodi',
          'Ruang Dosen',
          'Toilet',
        ],
        'Lantai 3': [
          'Lab Jaringan 1',
          'Lab Jaringan 2',
          'Lab Jaringan 3',
          'Lab Jaringan 4',
          'Ruang Dosen',
          'Toilet',
        ],
      },
      'Gedung D': {
        'Lantai 1': [
          'Ruangan 101',
          'Ruangan 102',
          'Ruangan 103',
          'Ruangan 104',
          'Ruangan 105',
          'Ruangan 106',
          'Toilet',
        ],
        'Lantai 2': [
          'Ruang Sidang',
          'Ruang Administrasi Prodi',
          'Ruang Dosen',
          'Toilet',
        ],
        'Lantai 3': [
          'Lab Pemrograman 1',
          'Lab Pemrograman 2',
          'Lab Pemrograman 3',
          'Lab Pemrograman 4',
          'Ruang Dosen',
          'Toilet',
        ],
      },
    };
  }

  // Data dummy untuk Gedung A, B, dan E.
  Map<String, List<String>> _dummyLokasi() {
    return {
      'Lantai 1': [
        'Ruangan 101',
        'Ruangan 102',
        'Ruangan 103',
        'Ruangan 104',
        'Ruangan 105',
        'Ruangan 106',
        'Toilet',
      ],
      'Lantai 2': [
        'Ruang Dosen',
        'Ruang Administrasi',
        'Ruang Rapat',
        'Toilet',
      ],
      'Lantai 3': [
        'Laboratorium 1',
        'Laboratorium 2',
        'Laboratorium 3',
        'Laboratorium 4',
        'Ruang Dosen',
        'Toilet',
      ],
    };
  }

  // Data dummy untuk fakultas selain Fasilkom-TI.
  Map<String, Map<String, List<String>>> _dummyFakultas() {
    return {
      'Gedung A': _dummyLokasi(),
      'Gedung B': _dummyLokasi(),
      'Gedung C': _dummyLokasi(),
    };
  }

  List<String> get _gedungList {
    if (_selectedFakultas ==
        'Fakultas Ilmu Komputer dan Teknologi Informasi (Fasilkom-TI)') {
      return [
        'Gedung A',
        'Gedung B',
        'Gedung C',
        'Gedung D',
        'Gedung E',
      ];
    }

    return ['Gedung A', 'Gedung B', 'Gedung C'];
  }

  Map<String, Map<String, List<String>>> get _lokasiTerpilih {
    if (_selectedFakultas ==
        'Fakultas Ilmu Komputer dan Teknologi Informasi (Fasilkom-TI)') {
      if (_selectedGedung == 'Gedung C' ||
          _selectedGedung == 'Gedung D') {
        return {
          _selectedGedung!: _lokasiFasilkom[_selectedGedung]!,
        };
      }

      return {
        _selectedGedung ?? 'Gedung A': _dummyLokasi(),
      };
    }

    return _dummyFakultas();
  }

  List<String> get _lantaiList {
    if (_selectedGedung == null) return [];

    return _lokasiTerpilih[_selectedGedung]!.keys.toList();
  }

  List<String> get _ruanganList {
    if (_selectedGedung == null || _selectedLantai == null) {
      return [];
    }

    return _lokasiTerpilih[_selectedGedung]![_selectedLantai] ?? [];
  }

  @override
  void dispose() {
    _judulController.dispose();
    _deskripsiController.dispose();
    super.dispose();
  }

  // Widget dropdown yang digunakan bersama.
  Widget _buildDropdown({
    required String label,
    required String hint,
    required String? value,
    required List<String> items,
    required Function(String?) onChanged,
    IconData? icon,
    bool enabled = true,
  }) {
    return DropdownButtonFormField<String>(
      value: items.contains(value) ? value : null,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon ?? Icons.arrow_drop_down),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        enabled: enabled,
        filled: !enabled,
        fillColor: Colors.grey.shade100,
      ),
      items: items.map((item) {
        return DropdownMenuItem<String>(
          value: item,
          child: Text(
            item,
            overflow: TextOverflow.ellipsis,
          ),
        );
      }).toList(),
      onChanged: enabled ? onChanged : null,
      validator: (value) {
        if (value == null || value.isEmpty) {
          return '$label wajib dipilih';
        }
        return null;
      },
    );
  }

  // Widget input teks dengan validasi panjang dan isi karakter.
  Widget _buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required IconData icon,
    int maxLines = 1,
    required int minLength,
    required int maxLength,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      maxLength: maxLength,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        alignLabelWithHint: maxLines > 1,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      validator: (value) {
        final text = value?.trim() ?? '';

        if (text.isEmpty) {
          return '$label tidak boleh kosong';
        }

        if (!RegExp(r'[a-zA-Z]').hasMatch(text)) {
          return '$label harus mengandung huruf';
        }

        if (text.length < minLength) {
          return '$label minimal $minLength karakter';
        }

        if (text.length > maxLength) {
          return '$label maksimal $maxLength karakter';
        }

        return null;
      },
    );
  }

  Widget _buildSectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: TextStyle(
            fontSize: 13,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  // Menyimpan laporan ke Firestore.
  Future<void> _submitReport() async {
    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan login terlebih dahulu.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      // Mengambil profil pengguna dari Firestore.
      final profile = await _profileService.getProfile(user.uid);

      if (!mounted) return;

      if (profile == null || profile.nama.trim().isEmpty) {
        throw Exception('Data profil pengguna tidak ditemukan.');
      }

      final report = ReportModel(
        uidPelapor: user.uid,
        namaPelapor: profile.nama,
        judul: _judulController.text.trim(),
        deskripsi: _deskripsiController.text.trim(),
        kategori: _selectedKategori!,
        fakultas: _selectedFakultas!,
        gedung: _selectedGedung!,
        lantai: _selectedLantai!,
        ruangan: _selectedRuangan!,
        fotoUrl: null,
        status: 'menunggu_verifikasi',
      );

      await _reportService.createReport(report);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Laporan berhasil dikirim!'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengirim laporan: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF198754);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Buat Laporan',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header form.
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.assignment_add,
                      size: 40,
                      color: primaryColor,
                    ),
                    SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Laporkan Kerusakan',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 5),
                          Text(
                            'Isi informasi kerusakan dan lokasi '
                            'agar laporan dapat segera ditindaklanjuti.',
                            style: TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              // Informasi laporan.
              _buildSectionTitle(
                'Informasi Laporan',
                'Jelaskan kerusakan yang ingin dilaporkan.',
              ),

              const SizedBox(height: 16),

              _buildTextField(
                label: 'Judul Laporan',
                hint: 'Contoh: Komputer tidak dapat menyala',
                controller: _judulController,
                icon: Icons.title,
                minLength: 5,
                maxLength: 100,
              ),

              const SizedBox(height: 16),

              _buildTextField(
                label: 'Deskripsi Kerusakan',
                hint: 'Jelaskan kondisi kerusakan secara lengkap...',
                controller: _deskripsiController,
                icon: Icons.description_outlined,
                maxLines: 4,
                minLength: 10,
                maxLength: 500,
              ),

              const SizedBox(height: 16),

              _buildDropdown(
                label: 'Kategori Kerusakan',
                hint: 'Pilih kategori kerusakan',
                value: _selectedKategori,
                items: _kategoriList,
                icon: Icons.category_outlined,
                onChanged: (value) {
                  setState(() {
                    _selectedKategori = value;
                  });
                },
              ),

              const SizedBox(height: 28),

              // Informasi lokasi.
              _buildSectionTitle(
                'Lokasi Kerusakan',
                'Pilih lokasi tempat kerusakan ditemukan.',
              ),

              const SizedBox(height: 16),

              _buildDropdown(
                label: 'Fakultas',
                hint: 'Pilih fakultas',
                value: _selectedFakultas,
                items: _fakultasList,
                icon: Icons.account_balance_outlined,
                onChanged: (value) {
                  setState(() {
                    _selectedFakultas = value;
                    _selectedGedung = null;
                    _selectedLantai = null;
                    _selectedRuangan = null;
                  });
                },
              ),

              const SizedBox(height: 16),

              _buildDropdown(
                label: 'Gedung',
                hint: 'Pilih gedung',
                value: _selectedGedung,
                items: _gedungList,
                icon: Icons.apartment,
                enabled: _selectedFakultas != null,
                onChanged: (value) {
                  setState(() {
                    _selectedGedung = value;
                    _selectedLantai = null;
                    _selectedRuangan = null;
                  });
                },
              ),

              const SizedBox(height: 16),

              _buildDropdown(
                label: 'Lantai',
                hint: 'Pilih lantai',
                value: _selectedLantai,
                items: _lantaiList,
                icon: Icons.stairs,
                enabled: _selectedGedung != null,
                onChanged: (value) {
                  setState(() {
                    _selectedLantai = value;
                    _selectedRuangan = null;
                  });
                },
              ),

              const SizedBox(height: 16),

              _buildDropdown(
                label: 'Ruangan',
                hint: 'Pilih ruangan',
                value: _selectedRuangan,
                items: _ruanganList,
                icon: Icons.meeting_room_outlined,
                enabled: _selectedLantai != null,
                onChanged: (value) {
                  setState(() {
                    _selectedRuangan = value;
                  });
                },
              ),

              const SizedBox(height: 28),

              // Informasi foto.
              _buildSectionTitle(
                'Foto Kerusakan',
                'Fitur unggah foto akan ditambahkan pada pengembangan berikutnya.',
              ),

              const SizedBox(height: 12),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.grey.shade300,
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.image_outlined,
                      size: 40,
                      color: Colors.grey.shade500,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Unggah foto belum tersedia',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Foto laporan akan bersifat opsional.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 30),

              // Tombol kirim.
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _isSubmitting ? null : _submitReport,
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send),
                  label: Text(
                    _isSubmitting
                        ? 'Mengirim Laporan...'
                        : 'Kirim Laporan',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 25),
            ],
          ),
        ),
      ),
    );
  }
}
