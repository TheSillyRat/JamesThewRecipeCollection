import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/network/base_client.dart';

class MediaUploadService {
  final BaseClient _client;
  MediaUploadService(this._client);

  Future<String> uploadImage(XFile file, {String folder = 'tips'}) async {
    final bytes = await file.readAsBytes();
    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(bytes, filename: file.name),
    });

    final response = await _client.postMultipart(
      '/media/upload',
      formData: formData,
      queryParameters: {'folder': folder},
    );

    if (response is Map<String, dynamic> && response['url'] is String) {
      return response['url'] as String;
    }
    throw Exception('Unexpected upload response from server.');
  }
}
