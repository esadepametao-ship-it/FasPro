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
    _tabController = TabController(length: 4, vsync: this);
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
  final counterRef =
      _db.collection('master_data_counters').doc(koleksi);

  return _db.runTransaction<String>((transaction) async {
    final counterSnapshot = await transaction.get(counterRef);

    int nomor = counterSnapshot.exists
        ? (counterSnapshot.data()?['lastNumber'] as num?)?.toInt() ?? 0
        : 0;

    DocumentReference<Map<String, dynamic>> dataRef;

    while (true) {
      nomor++;

      final id = '${koleksi}_$nomor';
      dataRef = _db.collection(koleksi).doc(id);

      final existing = await transaction.get(dataRef);

      if (!existing.exists) break;
    }

    transaction.set(dataRef, data);

    transaction.set(counterRef, {
      'lastNumber': nomor,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return dataRef.id;
  });
}

  Future<void> _tambahData({
    required String koleksi,
    required String judul,
    required bool perluGedung,
  }) async {
    final namaController = TextEditingController();
    String? gedungId;

    try {
      final hasil = await showDialog<bool>(
        context: context,
        builder: (context) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                title: Text('Tambah $judul'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: namaController,
                      decoration: InputDecoration(
                        labelText: 'Nama $judul',
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    if (perluGedung) ...[
                      const SizedBox(height: 12),
                      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: _db.collection('gedung').snapshots(),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) {
                            return const CircularProgressIndicator();
                          }

                          final gedung = snapshot.data!.docs;

                          if (gedung.isEmpty) {
                            return const Text(
                              'Tambahkan gedung terlebih dahulu.',
                            );
                          }

                          return DropdownButtonFormField<String>(
                            initialValue: gedungId,
                            decoration: const InputDecoration(
                              labelText: 'Pilih Gedung',
                              border: OutlineInputBorder(),
                            ),
                            items: gedung.map((doc) {
                              final data = doc.data();

                              return DropdownMenuItem<String>(
                                value: doc.id,
                                child: Text(data['nama'] ?? '-'),
                              );
                            }).toList(),
                            onChanged: (value) {
                              setDialogState(() {
                                gedungId = value;
                              });
                            },
                          );
                        },
                      ),
                    ],
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Batal'),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      if (namaController.text.trim().isEmpty) return;
                      if (perluGedung && gedungId == null) return;

                      Navigator.pop(context, true);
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
  'dibuatPada': FieldValue.serverTimestamp(),
};

if (perluGedung) {
  data['gedungId'] = gedungId;
}

final idBaru = await _simpanDataBerurutan(
  koleksi: koleksi,
  data: data,
);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$judul berhasil ditambahkan dengan ID $idBaru.'),
          ),
        );
      }
    } catch (e) {
      _pesanError(e);
    } finally {
      namaController.dispose();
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
          return const Center(child: Text('Gagal memuat data.'));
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
            Tab(text: 'Gedung'),
            Tab(text: 'Ruangan'),
            Tab(text: 'Teknisi'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _daftarData('kategori', 'kategori'),
          _daftarData('gedung', 'gedung'),
          _daftarData('ruangan', 'ruangan'),
          _daftarTeknisi(),
        ],
      ),
      floatingActionButton: AnimatedBuilder(
        animation: _tabController,
        builder: (context, child) {
          final index = _tabController.index;

          if (index == 3) {
            return const SizedBox.shrink();
          }

          final koleksi = ['kategori', 'gedung', 'ruangan'][index];

          final judul = ['Kategori', 'Gedung', 'Ruangan'][index];

          return FloatingActionButton(
            onPressed: () => _tambahData(
              koleksi: koleksi,
              judul: judul,
              perluGedung: index == 2,
            ),
            child: const Icon(Icons.add),
          );
        },
      ),
    );
  }
}
