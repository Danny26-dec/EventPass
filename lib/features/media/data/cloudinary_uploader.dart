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
    final request = _request(cloudName: cloudName, preset: unsignedUploadPreset, folder: folder)
      ..files.add(http.MultipartFile.fromBytes('file', bytes, filename: fileName));
    return _send(request);
  }

  /// Copia a Cloudinary una imagen pública ya alojada en otra dirección HTTPS
  /// (Cloudinary la descarga por su cuenta). Se usa para los eventos de demostración.
  Future<Uri> uploadFromUrl({required Uri source, required String cloudName, required String unsignedUploadPreset, String? folder}) async {
    if (source.scheme != 'https') throw const AppException('La imagen de origen debe usar HTTPS.');
    if (cloudName.trim().isEmpty || unsignedUploadPreset.trim().isEmpty) {
      throw const AppException('Configura cloud_name y el preset de carga de Cloudinary.');
    }
    final request = _request(cloudName: cloudName, preset: unsignedUploadPreset, folder: folder)..fields['file'] = source.toString();
    return _send(request);
  }

  http.MultipartRequest _request({required String cloudName, required String preset, String? folder}) {
    final endpoint = Uri.https('api.cloudinary.com', '/v1_1/${cloudName.trim()}/image/upload');
    final request = http.MultipartRequest('POST', endpoint)..fields['upload_preset'] = preset.trim();
    if (folder != null && folder.trim().isNotEmpty) request.fields['folder'] = folder.trim();
    return request;
  }

  Future<Uri> _send(http.MultipartRequest request) async {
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
