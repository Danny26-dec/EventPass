import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../../core/errors/app_exception.dart';

/// Sube imágenes con un preset de Cloudinary sin firma (unsigned).
/// Nunca se incluye el API secret de Cloudinary en la app.
class CloudinaryUploader {
  CloudinaryUploader({http.Client? client}) : _client = client ?? http.Client();

  static const maxBytes = 5 * 1024 * 1024;
  static const allowedExtensions = {'jpg', 'jpeg', 'png', 'webp'};

  final http.Client _client;

  Future<Uri> upload({
    required Uint8List bytes,
    required String fileName,
    required String cloudName,
    required String unsignedUploadPreset,
    String? folder,
  }) async {
    if (bytes.isEmpty) throw const AppException('Selecciona una imagen antes de subirla.');
    if (bytes.length > maxBytes) throw const AppException('La imagen supera los 5 MB. Elige una más liviana.');
    final extension = fileName.contains('.') ? fileName.split('.').last.toLowerCase() : '';
    if (!allowedExtensions.contains(extension)) throw const AppException('Solo se permiten imágenes JPG, PNG o WEBP.');
    if (cloudName.trim().isEmpty || unsignedUploadPreset.trim().isEmpty) {
      throw const AppException('Configura cloud_name y el preset de carga de Cloudinary.');
    }
    final endpoint = Uri.https('api.cloudinary.com', '/v1_1/${cloudName.trim()}/image/upload');
    final request = http.MultipartRequest('POST', endpoint)
      ..fields['upload_preset'] = unsignedUploadPreset.trim()
      ..files.add(http.MultipartFile.fromBytes('file', bytes, filename: fileName));
    if (folder != null && folder.trim().isNotEmpty) request.fields['folder'] = folder.trim();
    try {
      final response = await http.Response.fromStream(await _client.send(request).timeout(const Duration(seconds: 60)));
      final body = jsonDecode(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300 || body is! Map<String, dynamic>) {
        throw AppException('Cloudinary rechazó la imagen (HTTP ${response.statusCode}).');
      }
      final secureUrl = body['secure_url'];
      if (secureUrl is! String || Uri.tryParse(secureUrl)?.scheme != 'https') {
        throw const AppException('Cloudinary no devolvió una dirección HTTPS válida.');
      }
      return Uri.parse(secureUrl);
    } on AppException {
      rethrow;
    } catch (error) {
      throw AppException('No se pudo subir la imagen. Revisa la conexión y la configuración.', cause: error);
    }
  }

  void close() => _client.close();
}
