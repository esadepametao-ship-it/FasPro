
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:crop_your_image/crop_your_image.dart';

import 'package:faspro/shared/models/app_user.dart';
import 'package:faspro/features/profile/services/profile_service.dart';
import 'package:faspro/shared/services/storage_service.dart';

class EditProfilePage extends StatefulWidget {
  final AppUser user;

  const EditProfilePage({
    super.key,
    required this.user,
  });

  @override
  State<EditProfilePage> createState() =>
      _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();

  late final TextEditingController _nama;

  XFile? _selectedImage;
  Uint8List? _imageBytes;
  bool _hapusFoto = false;
  bool _loading = false;
  bool _isPicking = false;

  @override
  void initState() {
    super.initState();

    _nama = TextEditingController(
      text: widget.user.nama,
    );
  }

  @override
  void dispose() {
    _nama.dispose();
    super.dispose();
  }

  // Memilih foto dari kamera atau galeri
  Future<void> _pickImage(ImageSource source) async {
    if (_loading || _isPicking) return;

    setState(() => _isPicking = true);

    try {
      final image = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1600,
        maxHeight: 1600,
      );

      if (image == null || !mounted) return;

      final originalBytes = await image.readAsBytes();

      if (!mounted) return;

      // Membuka dialog crop foto
      final croppedBytes = await _showCropDialog(
        originalBytes,
      );

      if (croppedBytes == null || !mounted) return;

      if (croppedBytes.length > 5 * 1024 * 1024) {
        throw Exception('Ukuran foto maksimal 5 MB.');
      }

      // Menyimpan hasil crop untuk preview dan upload
      setState(() {
        _hapusFoto = false;
        _imageBytes = croppedBytes;

        _selectedImage = XFile.fromData(
          croppedBytes,
          name: 'profile_cropped',
          length: croppedBytes.length,
        );
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memproses foto: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isPicking = false);
      }
    }
  }

  // Dialog crop foto dalam file Edit Profile
  Future<Uint8List?> _showCropDialog(
    Uint8List originalBytes,
  ) async {
    final cropController = CropController();

    bool isCropping = false;
    bool isReady = false;

    return showDialog<Uint8List>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return PopScope(
              canPop: !isCropping,
              child: Dialog.fullscreen(
                backgroundColor: Colors.black,
                child: Scaffold(
                  backgroundColor: Colors.black,

                  appBar: AppBar(
                    backgroundColor: Colors.black,
                    foregroundColor: Colors.white,
                    title: const Text('Sesuaikan Foto'),
                    centerTitle: true,

                    leading: IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: isCropping
                          ? null
                          : () => Navigator.pop(
                                dialogContext,
                              ),
                    ),
                  ),

                  body: SafeArea(
                    child: Column(
                      children: [
                        const Padding(
                          padding: EdgeInsets.all(16),
                          child: Text(
                            'Geser dan perbesar foto agar '
                            'sesuai dengan lingkaran profil.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                        ),

                        Expanded(
                          child: Stack(
                            children: [
                              Crop(
                                image: originalBytes,
                                controller: cropController,
                                aspectRatio: 1,
                                withCircleUi: true,
                                interactive: true,
                                fixCropRect: true,
                                baseColor: Colors.black,
                                maskColor: Colors.black54,

                                onStatusChanged: (status) {
                                  WidgetsBinding.instance
                                      .addPostFrameCallback(
                                    (_) {
                                      if (!context.mounted) {
                                        return;
                                      }

                                      setDialogState(() {
                                        isReady =
                                            status ==
                                                CropStatus
                                                    .ready;
                                      });
                                    },
                                  );
                                },

                                onCropped: (result) {
                                  if (!context.mounted) {
                                    return;
                                  }

                                  if (result is CropSuccess) {
                                    Navigator.pop(
                                      dialogContext,
                                      result.croppedImage,
                                    );
                                  } else {
                                    setDialogState(() {
                                      isCropping = false;
                                    });

                                    ScaffoldMessenger.of(
                                      context,
                                    ).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Gagal crop foto.',
                                        ),
                                      ),
                                    );
                                  }
                                },
                              ),

                              if (isCropping)
                                const Positioned.fill(
                                  child: ColoredBox(
                                    color: Colors.black54,
                                    child: Center(
                                      child:
                                          CircularProgressIndicator(
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),

                        const Padding(
                          padding: EdgeInsets.all(16),
                          child: Text(
                            'Cubit layar untuk memperbesar foto. ',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ),

                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            24, 0, 24, 24,
                          ),

                          child: SizedBox(
                            width: double.infinity,
                            height: 52,

                            child: FilledButton.icon(
                              onPressed:
                                  isCropping || !isReady
                                      ? null
                                      : () {
                                          setDialogState(() {
                                            isCropping = true;
                                          });

                                          cropController.crop();
                                        },

                              icon: const Icon(Icons.check),

                              label: Text(
                                isCropping
                                    ? 'Memproses...'
                                    : 'Gunakan Foto',
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // Pilihan kamera atau galeri
// Pilihan kamera atau galeri
void _showImageOptions() {
  if (_loading || _isPicking) return;

  final hasExistingPhoto =
      widget.user.fotoUrl?.trim().isNotEmpty ?? false;

  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Judul dan ikon hapus foto
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 4,
              ),
              child: Row(
                children: [
                  const SizedBox(width: 48),

                  const Expanded(
                    child: Text(
                      'Ganti Foto Profil',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  if (!_hapusFoto &&
                      (hasExistingPhoto ||
                          _selectedImage != null))
                    IconButton(
                      tooltip: 'Hapus Foto Profil',
                      icon: const Icon(
                        Icons.delete_outline,
                        color: Colors.red,
                        size: 24,
                      ),
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        _confirmDeletePhoto();
                      },
                    )
                  else
                    const SizedBox(width: 48),
                ],
              ),
            ),

            // Kamera
            ListTile(
              leading: const Icon(
                Icons.camera_alt_outlined,
              ),
              title: const Text('Ambil Foto'),
              onTap: () {
                Navigator.pop(sheetContext);
                _pickImage(ImageSource.camera);
              },
            ),

            // Galeri
            ListTile(
              leading: const Icon(
                Icons.photo_library_outlined,
              ),
              title: const Text('Pilih dari Galeri'),
              onTap: () {
                Navigator.pop(sheetContext);
                _pickImage(ImageSource.gallery);
              },
            ),

            // Batalkan foto baru
            if (_selectedImage != null)
              ListTile(
                leading: const Icon(Icons.close),
                title: const Text('Batalkan Foto Baru'),
                onTap: () {
                  Navigator.pop(sheetContext);

                  setState(() {
                    _selectedImage = null;
                    _imageBytes = null;
                    _hapusFoto = false;
                  });
                },
              ),

            // Batalkan penghapusan foto
            if (_hapusFoto && hasExistingPhoto)
              ListTile(
                leading: const Icon(Icons.undo),
                title: const Text('Batalkan Hapus Foto'),
                onTap: () {
                  Navigator.pop(sheetContext);

                  setState(() {
                    _hapusFoto = false;
                  });
                },
              ),

            const SizedBox(height: 12),
          ],
        ),
      );
    },
  );
}

Future<void> _confirmDeletePhoto() async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Hapus Foto Profil?'),
      content: const Text(
        'Foto profil akan dihapus setelah kamu '
        'menyimpan perubahan.',
      ),
      actions: [
        TextButton(
          onPressed: () =>
              Navigator.pop(dialogContext, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Colors.red,
            foregroundColor: Colors.white,
          ),
          onPressed: () =>
              Navigator.pop(dialogContext, true),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );

  if (confirmed != true || !mounted) return;

  setState(() {
    _hapusFoto = true;
    _selectedImage = null;
    _imageBytes = null;
  });
}


  // Menentukan foto yang ditampilkan

ImageProvider? _getProfileImage() {
  // Jika foto dihapus, tampilkan avatar default
  if (_hapusFoto) {
    return null;
  }

  // Jika ada foto baru, tampilkan hasil crop
  if (_imageBytes != null) {
    return MemoryImage(_imageBytes!);
  }

  // Jika tidak ada perubahan, tampilkan foto lama
  final currentPhoto = widget.user.fotoUrl;

  if (currentPhoto != null &&
      currentPhoto.trim().isNotEmpty) {
    return NetworkImage(currentPhoto);
  }

  return null;
}

  // Menyimpan perubahan profil
 
Future<void> _save() async {
  if (_loading || _isPicking) return;

  if (!_formKey.currentState!.validate()) return;

  FocusScope.of(context).unfocus();

  setState(() => _loading = true);

  try {
    String? photoUrl;

    // Upload hanya jika ada foto baru
    if (!_hapusFoto && _selectedImage != null) {
      photoUrl = await StorageService().uploadImage(
        _selectedImage!,
        type: PhotoType.profile,
      );
    }

    // Simpan perubahan ke Firestore
    await ProfileService().updateProfile(
      uid: widget.user.uid,
      nama: _nama.text.trim(),
      fotoUrl: photoUrl,
      hapusFoto: _hapusFoto,
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Profil berhasil diperbarui.'),
        backgroundColor: Colors.green,
      ),
    );

    Navigator.pop(context);
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Gagal memperbarui profil: $e'),
        backgroundColor: Colors.red,
      ),
    );
  } finally {
    if (mounted) {
      setState(() => _loading = false);
    }
  }
}

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final profileImage = _getProfileImage();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profil'),
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),

          child: Form(
            key: _formKey,

            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.stretch,

              children: [
                const SizedBox(height: 12),

                // Foto profil
                Center(
                  child: Stack(
                    clipBehavior: Clip.none,

                    children: [
                      CircleAvatar(
                        radius: 58,

                        backgroundColor:
                            colors.primaryContainer,

                        backgroundImage: profileImage,

                        child: profileImage == null
                            ? Icon(
                                Icons.person_outline,
                                size: 58,
                                color: colors.primary,
                              )
                            : null,
                      ),

                      Positioned(
                        bottom: 0,
                        right: 0,

                        child: Material(
                          color: colors.primary,
                          shape: const CircleBorder(),

                          child: IconButton(
                            onPressed:
                                _loading || _isPicking
                                    ? null
                                    : _showImageOptions,

                            icon: Icon(
                              Icons.camera_alt_outlined,
                              color: colors.onPrimary,
                              size: 21,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                Center(
                  child: TextButton(
                    onPressed: _loading || _isPicking
                        ? null
                        : _showImageOptions,

                    child: const Text(
                      'Ganti Foto Profil',
                    ),
                  ),
                ),

                const Center(
                  child: Text(
                    'Kamera atau Galeri • Maksimal 5 MB',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                ),

                const SizedBox(height: 28),

                // Nama lengkap
                TextFormField(
                  controller: _nama,
                  enabled: !_loading,

                  decoration: const InputDecoration(
                    labelText: 'Nama lengkap',

                    prefixIcon: Icon(
                      Icons.person_outline,
                    ),

                    border: OutlineInputBorder(),
                  ),

                  validator: (v) =>
                      v == null || v.trim().isEmpty
                          ? 'Nama tidak boleh kosong'
                          : null,
                ),

                const SizedBox(height: 16),
                  
            // NIM / NIP hanya ditampilkan jika tersedia
            if (widget.user.nimNip.trim().isNotEmpty) ...[
              TextFormField(
                initialValue: widget.user.nimNip,
                readOnly: true,
                decoration: const InputDecoration(
                  labelText: 'NIM / NIP',
                  prefixIcon: Icon(Icons.badge_outlined),
                  suffixIcon: Icon(
                    Icons.lock_outline,
                    size: 18,
                  ),
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 16),
            ],


                // Email
                TextFormField(
                  initialValue: widget.user.email,
                  readOnly: true,

                  decoration: const InputDecoration(
                    labelText: 'Email',

                    prefixIcon: Icon(
                      Icons.email_outlined,
                    ),

                    suffixIcon: Icon(
                      Icons.lock_outline,
                      size: 18,
                    ),

                    border: OutlineInputBorder(),
                  ),
                ),

                const SizedBox(height: 28),

                // Tombol simpan
                FilledButton(
                  onPressed: _loading || _isPicking
                      ? null
                      : _save,

                  style: FilledButton.styleFrom(
                    minimumSize:
                        const Size.fromHeight(52),
                  ),

                  child: _loading
                      ? const Row(
                          mainAxisAlignment:
                              MainAxisAlignment.center,

                          children: [
                            SizedBox(
                              width: 20,
                              height: 20,

                              child:
                                  CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            ),

                            SizedBox(width: 12),

                            Text('Menyimpan...'),
                          ],
                        )
                      : const Text(
                          'Simpan Perubahan',
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
