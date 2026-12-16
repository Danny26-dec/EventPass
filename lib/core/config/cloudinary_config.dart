/// Configuración pública de Cloudinary del proyecto EventPass.
abstract final class CloudinaryConfig {
  static const cloudName = String.fromEnvironment(
    'CLOUDINARY_CLOUD_NAME',
    defaultValue: 'ypfdwtjf',
  );
  static const uploadPreset = String.fromEnvironment(
    'CLOUDINARY_UPLOAD_PRESET',
    defaultValue: 'eventpass_upload',
  );
  static const folder = String.fromEnvironment(
    'CLOUDINARY_FOLDER',
    defaultValue: 'eventpass/events',
  );
  static bool get isConfigured =>
      cloudName.isNotEmpty && uploadPreset.isNotEmpty;
}
