/// Datos públicos de Cloudinary para subir fotos con un preset sin firma.
/// No son secretos: el API secret nunca va en la app. Se pueden cambiar con
/// `--dart-define=CLOUDINARY_CLOUD_NAME=...` sin tocar el código.
abstract final class CloudinaryConfig {
  static const cloudName = String.fromEnvironment('CLOUDINARY_CLOUD_NAME', defaultValue: 'dmaohtuus');
  static const uploadPreset = String.fromEnvironment('CLOUDINARY_UPLOAD_PRESET', defaultValue: 'TaskFlow');
  static const folder = String.fromEnvironment('CLOUDINARY_FOLDER', defaultValue: 'eventpass');
}
