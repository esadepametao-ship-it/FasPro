import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class MasterDataPage extends StatefulWidget {
  const MasterDataPage({super.key});

  @override
  State<MasterDataPage> createState() => _MasterDataPageState();
}

class _MasterDataPageState extends State<MasterDataPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // Membuat ID otomatis berurutan tanpa menimpa dokumen lama.

Future<String> _simpanDataBerurutan({
  required String koleksi,
  required Map<String, dynamic> data,
}) async {
  final nama = data['nama'].toString().trim();

  final id = nama
      .toLowerCase()
      .replaceAll(RegExp(r'\s+'), '_')
      .replaceAll(RegExp(r'[^a-z0-9_-]'), '');

  final dataRef = _db.collection(koleksi).doc(id);

  final existing = await dataRef.get();

  if (existing.exists) {
    throw Exception('Data dengan nama tersebut sudah ada.');
  }

  await dataRef.set(data);

  return dataRef.id;
}


Future<void> _tambahData({
  required String koleksi,
  required String judul,
}) async {
  final namaController = TextEditingController();

  String? fakultasId;
  String? gedungId;
  String? lantaiId;

  try {
    List<QueryDocumentSnapshot<Map<String, dynamic>>> pilihan = [];

    // Ambil data induk sesuai jenis data yang ditambahkan.
    if (koleksi == 'gedung') {
      final hasil = await _db.collection('fakultas').get();
      pilihan = hasil.docs;
    } else if (koleksi == 'lantai') {
      final hasil = await _db.collection('gedung').get();
      pilihan = hasil.docs;
    } else if (koleksi == 'ruangan') {
      final hasil = await _db.collection('lantai').get();
      pilihan = hasil.docs;
    }

    if (!mounted) return;

    if (['gedung', 'lantai', 'ruangan'].contains(koleksi) &&
        pilihan.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            koleksi == 'gedung'
                ? 'Tambahkan fakultas terlebih dahulu.'
                : koleksi == 'lantai'
                    ? 'Tambahkan gedung terlebih dahulu.'
                    : 'Tambahkan lantai terlebih dahulu.',
          ),
        ),
      );
      return;
    }

    final hasil = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('Tambah $judul'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: namaController,
                      decoration: InputDecoration(
                        labelText: 'Nama $judul',
                        border: const OutlineInputBorder(),
                      ),
                    ),

                    if (koleksi == 'gedung' ||
                        koleksi == 'lantai' ||
                        koleksi == 'ruangan') ...[
                      const SizedBox(height: 12),

                      DropdownButtonFormField<String>(
                        initialValue: koleksi == 'gedung'
                            ? fakultasId
                            : koleksi == 'lantai'
                                ? gedungId
                                : lantaiId,
                        decoration: InputDecoration(
                          labelText: koleksi == 'gedung'
                              ? 'Pilih Fakultas'
                              : koleksi == 'lantai'
                                  ? 'Pilih Gedung'
                                  : 'Pilih Lantai',
                          border: const OutlineInputBorder(),
                        ),
                        items: pilihan.map((doc) {
                          return DropdownMenuItem<String>(
                            value: doc.id,
                            child: Text(
                              doc.data()['nama']?.toString() ?? '-',
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setDialogState(() {
                            if (koleksi == 'gedung') {
                              fakultasId = value;
                            } else if (koleksi == 'lantai') {
                              gedungId = value;
                            } else {
                              lantaiId = value;
                            }
                          });
                        },
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () =>
                      Navigator.pop(dialogContext, false),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: () {
                    if (namaController.text.trim().isEmpty) {
                      return;
                    }

                    if (koleksi == 'gedung' && fakultasId == null) {
                      return;
                    }

                    if (koleksi == 'lantai' && gedungId == null) {
                      return;
                    }
                    if (koleksi == 'ruangan' && lantaiId == null) {
                      return;
                    }

                    Navigator.pop(dialogContext, true);
                  },
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    if (hasil != true) return;

    final data = <String, dynamic>{
  'nama': namaController.text.trim(),
};

    if (koleksi == 'gedung') {
      data['fakultasId'] = fakultasId;
    } else if (koleksi == 'lantai') {
      data['gedungId'] = gedungId;
    } else if (koleksi == 'ruangan') {
      data['lantaiId'] = lantaiId;

      final lantaiDoc =
          pilihan.firstWhere((doc) => doc.id == lantaiId);

      data['gedungId'] = lantaiDoc.data()['gedungId'];
    }

    final idBaru = await _simpanDataBerurutan(
      koleksi: koleksi,
      data: data,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '$judul berhasil ditambahkan dengan ID $idBaru.',
          ),
        ),
      );
    }
  } catch (e) {
    _pesanError(e);
  } 
}

  Future<void> _hapusData(String koleksi, String id, String nama) async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Data'),
        content: Text('Yakin ingin menghapus "$nama"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (konfirmasi != true) return;

    try {
      await _db.collection(koleksi).doc(id).delete();

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Data berhasil dihapus.')));
      }
    } catch (e) {
      _pesanError(e);
    }
  }

  void _pesanError(Object error) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Terjadi kesalahan: $error')));
  }

  Widget _daftarData(String koleksi, String judul) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _db.collection(koleksi).orderBy('nama').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Text(
        'Gagal memuat $judul:\n${snapshot.error}',
        textAlign: TextAlign.center,
      ),
    ),
  );
}

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data?.docs ?? [];

        if (docs.isEmpty) {
          return Center(child: Text('Belum ada data $judul.'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final nama = doc.data()['nama']?.toString() ?? '-';

            return Card(
  child: ListTile(
    leading: const CircleAvatar(child: Icon(Icons.folder)),
    title: Text(nama),
    subtitle: Text('ID: ${doc.id}'),

    onTap: () {
      _tampilkanDetailData(
        koleksi,
        doc.id,
        doc.data(),
      );
    },

    trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () => _hapusData(koleksi, doc.id, nama),
                ),
              ),
            );
          },
        );
      },
    );
  }

void _tampilkanDetailData(
  String koleksi,
  String id,
  Map<String, dynamic> data,
) {
  showDialog(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: Text('Detail ${koleksi.toUpperCase()}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('ID: $id'),
              const SizedBox(height: 12),
              ...data.entries.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text('${entry.key}: ${entry.value}'),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      );
    },
  );
}

  Widget _daftarTeknisi() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _db
          .collection('users')
          .where('role', isEqualTo: 'teknisi')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Gagal memuat data teknisi.'));
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data?.docs ?? [];

        if (docs.isEmpty) {
          return const Center(child: Text('Belum ada akun teknisi.'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final data = docs[index].data();

            return Card(
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.engineering)),
                title: Text(data['nama'] ?? 'Tanpa Nama'),
                subtitle: Text(data['email'] ?? '-'),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Master Data'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
         tabs: const [
  Tab(text: 'Kategori'),
  Tab(text: 'Fakultas'),
  Tab(text: 'Gedung'),
  Tab(text: 'Lantai'),
  Tab(text: 'Ruangan'),
  Tab(text: 'Teknisi'),
],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
  _daftarData('kategori', 'kategori'),
  _daftarData('fakultas', 'fakultas'),
  _daftarData('gedung', 'gedung'),
  _daftarData('lantai', 'lantai'),
  _daftarData('ruangan', 'ruangan'),
  _daftarTeknisi(),
],
      ),
    
floatingActionButton: AnimatedBuilder(
  animation: _tabController,
  builder: (context, child) {
    final index = _tabController.index;

    if (index == 5) {
      return const SizedBox.shrink();
    }

    final koleksi = [
      'kategori',
      'fakultas',
      'gedung',
      'lantai',
      'ruangan',
    ][index];

    final judul = [
      'Kategori',
      'Fakultas',
      'Gedung',
      'Lantai',
      'Ruangan',
    ][index];

    return FloatingActionButton(
      onPressed: () => _tambahData(
        koleksi: koleksi,
        judul: judul,
      ),
      child: const Icon(Icons.add),
    );
  },
),

    );
  }
}
