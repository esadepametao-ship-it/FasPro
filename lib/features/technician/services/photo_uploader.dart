import 'package:image_picker/image_picker.dart';
import 'package:faspro/shared/services/storage_service.dart';

class PhotoUploader {
  final ImagePicker _picker = ImagePicker();
  final StorageService _storage = StorageService();

  static const int maxSize = 5 * 1024 * 1024;

  Future<XFile?> pickPhoto(ImageSource source) async {
    final photo = await _picker.pickImage(
      source: source,
      imageQuality: 80,
      maxWidth: 1600,
      maxHeight: 1600,
    );

    if (photo == null) return null;

    final size = await photo.length();

    if (size == 0) {
      throw Exception('File foto kosong.');
    }

    if (size > maxSize) {
      throw Exception('Ukuran foto maksimal 5 MB.');
    }

    return photo;
  }

  Future<String> uploadPhoto(XFile photo) async {
    return await _storage.uploadImage(
      photo,
      type: PhotoType.repair,
    );
  }

  Future<List<String>> uploadPhotos(
    List<XFile> photos,
  ) async {
    final List<String> urls = [];

    for (final photo in photos) {
      final url = await uploadPhoto(photo);
      urls.add(url);
    }

    return urls;
  }
}
