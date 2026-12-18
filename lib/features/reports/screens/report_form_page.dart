import 'dart:io';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';

import '../models/report_model.dart';
import '../services/report_service.dart';
import '../../profile/services/profile_service.dart';
import '../../../shared/services/storage_service.dart';
import '../../../core/theme/app_colors.dart';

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
  final StorageService _storageService = StorageService();
  final ImagePicker _imagePicker = ImagePicker();

  bool _isSubmitting = false;

  XFile? _selectedImage;

  String? _selectedKategori;
  String? _selectedFakultas;
  String? _selectedGedung;
  String? _selectedLantai;
  String? _selectedRuangan;

  static const int _maxPhotoSize = 5 * 1024 * 1024;

  static const Color primaryColor = AppColors.primary;
  static const Color darkColor = AppColors.primaryDark;
  static const Color lightColor = AppColors.lightGreen;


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
      return ['Gedung A', 'Gedung B', 'Gedung C', 'Gedung D', 'Gedung E'];
    }

    return ['Gedung A', 'Gedung B', 'Gedung C'];
  }

  Map<String, Map<String, List<String>>> get _lokasiTerpilih {
    if (_selectedFakultas ==
        'Fakultas Ilmu Komputer dan Teknologi Informasi (Fasilkom-TI)') {
      if (_selectedGedung == 'Gedung C' || _selectedGedung == 'Gedung D') {
        return {_selectedGedung!: _lokasiFasilkom[_selectedGedung]!};
      }

      return {_selectedGedung ?? 'Gedung A': _dummyLokasi()};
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

  // Menampilkan pilihan sumber foto: kamera atau galeri.
  Future<void> _showImageSourceDialog() async {
    if (_isSubmitting) return;

    await showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (bottomSheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Pilih Sumber Foto',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: const Icon(
                    Icons.camera_alt_outlined,
                    color: primaryColor,
                  ),
                  title: const Text('Ambil dari Kamera'),
                  onTap: () {
                    Navigator.pop(bottomSheetContext);
                    _pickImage(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.photo_library_outlined,
                    color: primaryColor,
                  ),
                  title: const Text('Pilih dari Galeri'),
                  onTap: () {
                    Navigator.pop(bottomSheetContext);
                    _pickImage(ImageSource.gallery);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Mengambil foto dari kamera atau galeri.
  Future<void> _pickImage(ImageSource source) async {
    if (_isSubmitting) return;

    try {
      final XFile? image = await _imagePicker.pickImage(source: source);

      if (!mounted || image == null) return;

      final int fileSize = await image.length();

      if (fileSize == 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('File foto kosong. Silakan pilih foto lain.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      if (fileSize > _maxPhotoSize) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ukuran foto maksimal 5 MB.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      setState(() {
        _selectedImage = image;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengambil foto: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Menghapus foto yang sudah dipilih.
  void _removeImage() {
    if (_isSubmitting) return;

    setState(() {
      _selectedImage = null;
    });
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
        prefixIcon: Icon(icon ?? Icons.arrow_drop_down, color: primaryColor),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryColor, width: 1.5),
        ),
        enabled: enabled,
        filled: !enabled,
        fillColor: AppColors.background,
      ),
      items: items.map((item) {
        return DropdownMenuItem<String>(
          value: item,
          child: Text(item, overflow: TextOverflow.ellipsis),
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
Widget _buildKategoriDropdown() {
  return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance
        .collection('kategori')
        .snapshots(),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Text('Gagal memuat kategori: ${snapshot.error}');
      }

      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Center(
          child: CircularProgressIndicator(),
        );
      }

      final kategoriList = snapshot.data!.docs
          .map((doc) => doc.data()['nama']?.toString() ?? '')
          .where((nama) => nama.isNotEmpty)
          .toList();

      return _buildDropdown(
        label: 'Kategori Kerusakan',
        hint: 'Pilih kategori kerusakan',
        value: _selectedKategori,
        items: kategoriList,
        icon: Icons.category_outlined,
        enabled: kategoriList.isNotEmpty,
        onChanged: (value) {
          setState(() {
            _selectedKategori = value;
          });
        },
      );
    },
  );
}

Widget _buildFakultasDropdown() {
  return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance
        .collection('fakultas')
        .orderBy('nama')
        .snapshots(),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Text('Gagal memuat fakultas: ${snapshot.error}');
      }

      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Center(
          child: CircularProgressIndicator(),
        );
      }

      final fakultasList = snapshot.data!.docs
          .map((doc) => doc.data()['nama']?.toString() ?? '')
          .where((nama) => nama.isNotEmpty)
          .toList();

      return _buildDropdown(
        label: 'Fakultas',
        hint: 'Pilih fakultas',
        value: _selectedFakultas,
        items: fakultasList,
        icon: Icons.account_balance_outlined,
        enabled: fakultasList.isNotEmpty,
        onChanged: (value) {
          setState(() {
            _selectedFakultas = value;
            _selectedGedung = null;
            _selectedLantai = null;
            _selectedRuangan = null;
          });
        },
      );
    },
  );
}
Widget _buildGedungDropdown() {
  if (_selectedFakultas == null) {
    return _buildDropdown(
      label: 'Gedung',
      hint: 'Pilih fakultas terlebih dahulu',
      value: null,
      items: [],
      icon: Icons.apartment,
      enabled: false,
      onChanged: (_) {},
    );
  }

  return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance
        .collection('fakultas')
        .where('nama', isEqualTo: _selectedFakultas)
        .snapshots(),
    builder: (context, fakultasSnapshot) {
      if (fakultasSnapshot.hasError) {
        return Text('Gagal memuat fakultas: ${fakultasSnapshot.error}');
      }

      if (!fakultasSnapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }

      if (fakultasSnapshot.data!.docs.isEmpty) {
        return const Text('Data fakultas tidak ditemukan.');
      }

      final fakultasId = fakultasSnapshot.data!.docs.first.id;

      return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('gedung')
            .where('fakultasId', isEqualTo: fakultasId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Text('Gagal memuat gedung: ${snapshot.error}');
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final gedungList = snapshot.data!.docs
              .map((doc) => doc.data()['nama']?.toString() ?? '')
              .where((nama) => nama.isNotEmpty)
              .toList();

          return _buildDropdown(
            label: 'Gedung',
            hint: 'Pilih gedung',
            value: _selectedGedung,
            items: gedungList,
            icon: Icons.apartment,
            enabled: gedungList.isNotEmpty,
            onChanged: (value) {
              setState(() {
                _selectedGedung = value;
                _selectedLantai = null;
                _selectedRuangan = null;
              });
            },
          );
        },
      );
    },
  );
}

Widget _buildLantaiDropdown() {
  if (_selectedGedung == null) {
    return _buildDropdown(
      label: 'Lantai',
      hint: 'Pilih gedung terlebih dahulu',
      value: null,
      items: [],
      icon: Icons.stairs,
      enabled: false,
      onChanged: (_) {},
    );
  }

  return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance
    .collection('fakultas')
    .where('nama', isEqualTo: _selectedFakultas)
    .snapshots(),
    builder: (context, gedungSnapshot) {
      if (gedungSnapshot.hasError) {
        return Text('Gagal memuat gedung: ${gedungSnapshot.error}');
      }

      if (gedungSnapshot.connectionState == ConnectionState.waiting) {
        return const Center(child: CircularProgressIndicator());
      }

      if (gedungSnapshot.data!.docs.isEmpty) {
        return const Text('Data gedung tidak ditemukan.');
      }

      final gedungId = gedungSnapshot.data!.docs.first.id;

      return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('lantai')
            .where('gedungId', isEqualTo: gedungId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Text('Gagal memuat lantai: ${snapshot.error}');
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final lantaiList = snapshot.data!.docs
              .map((doc) => doc.data()['nama']?.toString() ?? '')
              .where((nama) => nama.isNotEmpty)
              .toList();

          return _buildDropdown(
            label: 'Lantai',
            hint: 'Pilih lantai',
            value: _selectedLantai,
            items: lantaiList,
            icon: Icons.stairs,
            enabled: lantaiList.isNotEmpty,
            onChanged: (value) {
              setState(() {
                _selectedLantai = value;
                _selectedRuangan = null;
              });
            },
          );
        },
      );
    },
  );
}

Widget _buildRuanganDropdown() {
  if (_selectedLantai == null || _selectedGedung == null) {
    return _buildDropdown(
      label: 'Ruangan',
      hint: 'Pilih lantai terlebih dahulu',
      value: null,
      items: [],
      icon: Icons.meeting_room_outlined,
      enabled: false,
      onChanged: (_) {},
    );
  }

  return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance
        .collection('gedung')
        .where('nama', isEqualTo: _selectedGedung)
        .snapshots(),
    builder: (context, gedungSnapshot) {
      if (gedungSnapshot.hasError) {
        return Text('Gagal memuat gedung: ${gedungSnapshot.error}');
      }

      if (gedungSnapshot.connectionState == ConnectionState.waiting) {
        return const Center(child: CircularProgressIndicator());
      }

      if (gedungSnapshot.data!.docs.isEmpty) {
        return const Text('Data gedung tidak ditemukan.');
      }

      final gedungId = gedungSnapshot.data!.docs.first.id;

      return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('lantai')
            .where('gedungId', isEqualTo: gedungId)
            .where('nama', isEqualTo: _selectedLantai)
            .snapshots(),
        builder: (context, lantaiSnapshot) {
          if (lantaiSnapshot.hasError) {
            return Text('Gagal memuat lantai: ${lantaiSnapshot.error}');
          }

          if (lantaiSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (lantaiSnapshot.data!.docs.isEmpty) {
            return const Text('Data lantai tidak ditemukan.');
          }

          final lantaiId = lantaiSnapshot.data!.docs.first.id;

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('ruangan')
                .where('lantaiId', isEqualTo: lantaiId)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text('Gagal memuat ruangan: ${snapshot.error}');
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              final ruanganList = snapshot.data!.docs
                  .map((doc) => doc.data()['nama']?.toString() ?? '')
                  .where((nama) => nama.isNotEmpty)
                  .toList();

              return _buildDropdown(
                label: 'Ruangan',
                hint: 'Pilih ruangan',
                value: _selectedRuangan,
                items: ruanganList,
                icon: Icons.meeting_room_outlined,
                enabled: ruanganList.isNotEmpty,
                onChanged: (value) {
                  setState(() {
                    _selectedRuangan = value;
                  });
                },
              );
            },
          );
        },
      );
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
        prefixIcon: Icon(icon, color: primaryColor),
        alignLabelWithHint: maxLines > 1,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryColor, width: 1.5),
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
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(fontSize: 13, color: AppColors.muted),
        ),
      ],
    );
  }

  // Widget unggah foto dan preview.
  Widget _buildPhotoSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(
          'Foto Kerusakan',
          'Tambahkan foto sebagai bukti kerusakan (opsional).',
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.lightGreen,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: _selectedImage == null
              ? Column(
                  children: [
                    const Icon(
                      Icons.add_a_photo_outlined,
                      size: 42,
                      color: primaryColor,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Belum ada foto yang dipilih',
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Format foto dari kamera atau galeri. Maksimal 5 MB.',
                      style: TextStyle(fontSize: 12, color: AppColors.muted),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isSubmitting
                                ? null
                                : () => _pickImage(ImageSource.camera),
                            icon: const Icon(Icons.camera_alt_outlined),
                            label: const Text('Kamera'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: primaryColor,
                              side: const BorderSide(color: primaryColor),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isSubmitting
                                ? null
                                : () => _pickImage(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library_outlined),
                            label: const Text('Galeri'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: primaryColor,
                              side: const BorderSide(color: primaryColor),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.file(
                        File(_selectedImage!.path),
                        width: double.infinity,
                        height: 200,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            height: 200,
                            alignment: Alignment.center,
                            color: AppColors.background,
                            child: const Text(
                              'Preview foto tidak dapat ditampilkan.',
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _selectedImage!.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w500,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    FutureBuilder<int>(
                      future: _selectedImage!.length(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) {
                          return const SizedBox.shrink();
                        }

                        final sizeInMb = snapshot.data! / (1024 * 1024);

                        return Text(
                          'Ukuran: ${sizeInMb.toStringAsFixed(2)} MB',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isSubmitting
                                ? null
                                : () => _showImageSourceDialog(),
                            icon: const Icon(Icons.refresh),
                            label: const Text('Ganti Foto'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: primaryColor,
                              side: const BorderSide(color: primaryColor),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isSubmitting ? null : _removeImage,
                            icon: const Icon(Icons.delete_outline),
                            label: const Text('Hapus Foto'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red,
                              side: const BorderSide(color: Colors.red),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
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

      // Upload foto ke Cloudinary jika pengguna memilih foto.
      String? fotoUrl;

      if (_selectedImage != null) {
        fotoUrl = await _storageService.uploadImage(
          _selectedImage!,
          type: PhotoType.report,
        );
      }

      if (!mounted) return;

      // Membuat data laporan dengan URL foto dari Cloudinary.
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
        fotoUrl: fotoUrl,
        status: 'menunggu_verifikasi',
      );

      // Menyimpan laporan ke Firestore.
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
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: null,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.black),
        elevation: 0,
        scrolledUnderElevation: 0,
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
                  color: lightColor,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.assignment_add, size: 40, color: primaryColor),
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
                              color: AppColors.ink,
                            ),
                          ),
                          SizedBox(height: 5),
                          Text(
                            'Isi informasi kerusakan dan lokasi '
                            'agar laporan dapat segera ditindaklanjuti.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.muted,
                            ),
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

              _buildKategoriDropdown(),
              const SizedBox(height: 28),

              // Informasi lokasi.
              _buildSectionTitle(
                'Lokasi Kerusakan',
                'Pilih lokasi tempat kerusakan ditemukan.',
              ),

              const SizedBox(height: 16),

              _buildFakultasDropdown(),
              const SizedBox(height: 16),

            _buildGedungDropdown(),
              const SizedBox(height: 16),

              _buildLantaiDropdown(),
              const SizedBox(height: 16),

              _buildRuanganDropdown(),
              const SizedBox(height: 28),

              // Foto kerusakan.
              _buildPhotoSection(),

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
                    _isSubmitting ? 'Mengirim Laporan...' : 'Kirim Laporan',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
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
