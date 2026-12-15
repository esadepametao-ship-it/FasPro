
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart';

enum PhotoType {
  profile,
  report,
  repair,
}

class StorageService {
  static const String cloudName = 'faspro-07';

  String _getUploadPreset(PhotoType type) {
    switch (type) {
      case PhotoType.profile:
        return 'faspro_profile';
      case PhotoType.report:
        return 'faspro_report';
      case PhotoType.repair:
        return 'faspro_repair';
    }
  }

  Future<String> uploadImage(
    XFile image, {
    PhotoType type = PhotoType.profile,
  }) async {
    final bytes = await image.readAsBytes();

    if (bytes.isEmpty) {
      throw Exception('File foto kosong.');
    }

    if (bytes.length > 5 * 1024 * 1024) {
      throw Exception('Ukuran foto maksimal 5 MB.');
    }

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
    );

    final request = http.MultipartRequest('POST', uri);

    request.fields['upload_preset'] =
        _getUploadPreset(type);

    final filename = image.name.trim().isNotEmpty
        ? image.name
        : 'photo_${DateTime.now().millisecondsSinceEpoch}.jpg';

    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: filename,
      ),
    );

    debugPrint('Nama file: $filename');
    debugPrint('Ukuran file: ${bytes.length} bytes');
    debugPrint('Preset: ${_getUploadPreset(type)}');
    debugPrint('Jumlah file: ${request.files.length}');

    final streamedResponse = await request.send().timeout(
      const Duration(seconds: 60),
    );

    final response = await http.Response.fromStream(
      streamedResponse,
    ).timeout(
      const Duration(seconds: 60),
    );

    debugPrint('Cloudinary status: ${response.statusCode}');

    final data = jsonDecode(response.body);

    if (response.statusCode < 200 ||
        response.statusCode >= 300) {
      throw Exception(
        data['error']?['message'] ??
            'Gagal mengunggah foto.',
      );
    }

    final url = data['secure_url'];

    if (url is! String || url.isEmpty) {
      throw Exception('URL foto tidak ditemukan.');
    }

    return url;
  }
}
