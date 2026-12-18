import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:faspro/core/theme/app_colors.dart';
import '../services/admin_service.dart';

class KelolaTeknisiPage extends StatelessWidget {
  const KelolaTeknisiPage({super.key});

  @override
  Widget build(BuildContext context) {
    final service = AdminService();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primaryDark,
        foregroundColor: AppColors.white,
        elevation: 0,
        title: const Text('Kelola Teknisi',
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.white,
        onPressed: () => _showForm(context, service),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Tambah Teknisi'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: service.getTeknisiStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final docs = (snapshot.data?.docs ?? []).toList()
            ..sort((a, b) {
              final da = a.data() as Map<String, dynamic>;
              final db = b.data() as Map<String, dynamic>;
              final na =
                  (da['nama'] ?? da['name'] ?? '').toString().toLowerCase().trim();
              final nb =
                  (db['nama'] ?? db['name'] ?? '').toString().toLowerCase().trim();
              return na.compareTo(nb);
            });

          if (docs.isEmpty) {
            return const Center(
              child: Text('Belum ada teknisi.',
                  style: TextStyle(color: AppColors.muted)),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            itemCount: docs.length,
            itemBuilder: (context, i) {
              final doc = docs[i];
              final d = doc.data() as Map<String, dynamic>;
              final isActive = d['isActive'] != false;
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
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
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.lightGreen,
                    child: Icon(Icons.engineering, color: AppColors.primary),
                  ),
                  title: Text(d['nama'] ?? d['name'] ?? 'Tanpa Nama',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.ink)),
                  subtitle: Text('${d['email'] ?? '-'}',
                      style: const TextStyle(color: AppColors.muted)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: isActive
                              ? const Color(0xFF16A34A).withOpacity(0.15)
                              : const Color(0xFFDC2626).withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(isActive ? 'Aktif' : 'Nonaktif',
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: isActive
                                    ? const Color(0xFF16A34A)
                                    : const Color(0xFFDC2626))),
                      ),
                      PopupMenuButton<String>(
                        onSelected: (v) async {
                          if (v == 'edit') {
                            _showForm(context, service, doc: doc);
                          } else if (v == 'toggle') {
                            await service.setTeknisiActive(doc.id, !isActive);
                          }
                        },
                        itemBuilder: (_) => [
                          const PopupMenuItem(
                              value: 'edit', child: Text('Edit')),
                          PopupMenuItem(
                              value: 'toggle',
                              child: Text(isActive
                                  ? 'Nonaktifkan'
                                  : 'Aktifkan')),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _showForm(BuildContext context, AdminService service,
      {DocumentSnapshot? doc}) {
    final data = doc?.data() as Map<String, dynamic>?;
    final namaCtrl = TextEditingController(text: data?['nama'] ?? '');
    final emailCtrl = TextEditingController(text: data?['email'] ?? '');
    final passCtrl = TextEditingController();
    final isEdit = doc != null;
    bool obscure = true;
    bool loading = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => StatefulBuilder(
        builder: (context, setStateDialog) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            title: Text(isEdit ? 'Edit Teknisi' : 'Tambah Teknisi'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                      controller: namaCtrl,
                      enabled: !loading,
                      decoration: const InputDecoration(labelText: 'Nama')),
                  TextField(
                      controller: emailCtrl,
                      enabled: !loading,
                      decoration: const InputDecoration(labelText: 'Email')),
                  if (!isEdit)
                    TextField(
                      controller: passCtrl,
                      enabled: !loading,
                      obscureText: obscure,
                      decoration: InputDecoration(
                        labelText: 'Password (min 6)',
                        suffixIcon: IconButton(
                          icon: Icon(obscure
                              ? Icons.visibility_off
                              : Icons.visibility),
                          onPressed: loading
                              ? null
                              : () {
                                  setStateDialog(() {
                                    obscure = !obscure;
                                  });
                                },
                        ),
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                  onPressed: loading ? null : () => Navigator.pop(context),
                  child: const Text('Batal')),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
                onPressed: loading
                    ? null
                    : () async {
                        final nama = namaCtrl.text.trim();
                        final email = emailCtrl.text.trim();
                        final pass = passCtrl.text.trim();

                        if (nama.isEmpty || email.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Nama dan email wajib diisi.')),
                          );
                          return;
                        }

                        if (isEdit) {
                          setStateDialog(() => loading = true);
                          try {
                            await service.editTeknisi(doc!.id, {
                              'nama': nama,
                              'email': email,
                            });
                            if (context.mounted) {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text('Data teknisi diperbarui.')),
                              );
                            }
                          } catch (e) {
                            setStateDialog(() => loading = false);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                    content: Text('Gagal menyimpan: $e')),
                              );
                            }
                          }
                          return;
                        }

                        if (pass.length < 6) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content:
                                    Text('Password minimal 6 karakter')),
                          );
                          return;
                        }

                        setStateDialog(() => loading = true);
                        try {
                          await service.tambahTeknisi(
                            nama: nama,
                            email: email,
                            nim: '-',
                            noHp: '-',
                            password: pass,
                          );
                          if (context.mounted) {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                    'Akun teknisi berhasil dibuat. '
                                    'Cek email untuk verifikasi.'),
                              ),
                            );
                          }
                        } catch (e) {
                          setStateDialog(() => loading = false);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Gagal membuat akun: $e')),
                            );
                          }
                        }
                      },
                child: loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Text(isEdit ? 'Simpan' : 'Tambah'),
              ),
            ],
          );
        },
      ),
    );
  }
}
