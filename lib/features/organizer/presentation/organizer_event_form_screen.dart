import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/config/cloudinary_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_message.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/responsive_content.dart';
import '../../events/data/firestore_event_repository.dart';
import '../../events/domain/event.dart';
import '../../media/data/cloudinary_uploader.dart';

class OrganizerEventFormScreen extends StatefulWidget {
  const OrganizerEventFormScreen({
    required this.firebaseReady,
    this.eventId,
    super.key,
  });
  final bool firebaseReady;
  final String? eventId;

  @override
  State<OrganizerEventFormScreen> createState() =>
      _OrganizerEventFormScreenState();
}

class _OrganizerEventFormScreenState extends State<OrganizerEventFormScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _imageUrl = TextEditingController();
  final _venue = TextEditingController();
  final _capacity = TextEditingController();
  final _latitude = TextEditingController();
  final _longitude = TextEditingController();
  late final Future<Event?> _existing = widget.eventId == null
      ? Future.value(null)
      : FirestoreEventRepository(FirebaseFirestore.instance)
            .fetchById(widget.eventId!);
  String _category = 'Música';
  DateTime _startsAt = DateTime.now().add(const Duration(days: 7));
  bool _saving = false;
  bool _uploading = false;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _imageUrl.dispose();
    _venue.dispose();
    _capacity.dispose();
    _latitude.dispose();
    _longitude.dispose();
    super.dispose();
  }

  void _fill(Event? event) {
    if (event == null || _title.text.isNotEmpty) return;
    _title.text = event.title;
    _description.text = event.description;
    _imageUrl.text = event.imageUrl;
    _venue.text = event.venue;
    _capacity.text = event.capacity.toString();
    _latitude.text = event.latitude?.toString() ?? '';
    _longitude.text = event.longitude?.toString() ?? '';
    _category = event.category;
    _startsAt = event.startsAt;
  }

  Future<void> _chooseDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _startsAt.isBefore(DateTime.now())
          ? DateTime.now().add(const Duration(days: 1))
          : _startsAt,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (!mounted || date == null) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_startsAt),
    );
    if (!mounted || time == null) return;
    setState(
      () => _startsAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      ),
    );
  }

  /// Elige una foto de la galería, la sube a Cloudinary y deja su URL HTTPS
  /// en el formulario. Esa URL es la que se guarda en Firestore al guardar.
  Future<void> _pickAndUploadPhoto() async {
    final XFile? file;
    try {
      file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
    } catch (_) {
      _showError(
        'No se pudo abrir la galería. Revisa los permisos de la aplicación.',
      );
      return;
    }
    if (file == null || !mounted) return;
    setState(() => _uploading = true);
    final uploader = CloudinaryUploader();
    try {
      final url = await uploader.upload(
        bytes: await file.readAsBytes(),
        fileName: file.name,
        cloudName: CloudinaryConfig.cloudName,
        unsignedUploadPreset: CloudinaryConfig.uploadPreset,
        folder: CloudinaryConfig.folder,
      );
      if (!mounted) return;
      setState(() => _imageUrl.text = url.toString());
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Fotografía subida. Guarda el evento para conservarla.',
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        _showError(
          userMessage(error, fallback: 'No se pudo subir la fotografía.'),
        );
      }
    } finally {
      uploader.close();
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _save(Event? existing) async {
    if (!_form.currentState!.validate()) return;
    if ((existing == null || existing.startsAt != _startsAt) &&
        !_startsAt.isAfter(DateTime.now())) {
      _showError('Elige una fecha y hora que todavía no hayan pasado.');
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      context.go('/ingresar');
      return;
    }
    setState(() => _saving = true);
    try {
      final isNew = existing == null;
      final eventId =
          existing?.id ??
          FirebaseFirestore.instance.collection('events').doc().id;
      final event = Event(
        id: eventId,
        title: _title.text.trim(),
        category: _category,
        description: _description.text.trim(),
        imageUrl: _imageUrl.text.trim(),
        venue: _venue.text.trim(),
        startsAt: _startsAt,
        capacity: int.parse(_capacity.text.trim()),
        reservedCount: existing?.reservedCount ?? 0,
        status: existing?.status ?? 'draft',
        latitude: _latitude.text.trim().isEmpty
            ? null
            : double.parse(_latitude.text.trim()),
        longitude: _longitude.text.trim().isEmpty
            ? null
            : double.parse(_longitude.text.trim()),
      );
      final repository = FirestoreEventRepository(FirebaseFirestore.instance);
      if (isNew) {
        await repository.create(event: event, organizerId: user.uid);
      } else {
        await repository.save(event);
      }
      if (mounted) context.pop();
    } on AppException catch (error) {
      if (mounted) _showError(error.message);
    } catch (error) {
      if (mounted) {
        _showError(
          userMessage(
            error,
            fallback: 'No se pudo guardar el evento. Revisa tu conexión e intenta de nuevo.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showError(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    if (!widget.firebaseReady) {
      return Scaffold(
        appBar: AppBar(
          leading: const AppBackButton(fallbackLocation: '/organizador'),
        ),
        body: const Center(
          child: Text(
            'Conecta el proyecto Firebase de EventPass para continuar.',
          ),
        ),
      );
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(
          leading: const AppBackButton(fallbackLocation: '/perfil'),
        ),
        body: Center(
          child: FilledButton(
            onPressed: () => context.go('/ingresar'),
            child: const Text('Inicia sesión'),
          ),
        ),
      );
    }
    return FutureBuilder<String?>(
      future: FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get()
          .then((snapshot) => snapshot.data()?['role'] as String?),
      builder: (context, roleSnapshot) {
        if (roleSnapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            appBar: AppBar(
              leading: const AppBackButton(fallbackLocation: '/organizador'),
            ),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        if (roleSnapshot.hasError) {
          return Scaffold(
            appBar: AppBar(
              leading: const AppBackButton(fallbackLocation: '/organizador'),
            ),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'No se pudo verificar tu rol: ${roleSnapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        }
        if (roleSnapshot.data != 'organizer') {
          return Scaffold(
            appBar: AppBar(
              leading: const AppBackButton(fallbackLocation: '/perfil'),
            ),
            body: const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Esta función está disponible únicamente para cuentas con el rol Organizador.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        }
        return FutureBuilder<Event?>(
          future: _existing,
          builder: (context, eventSnapshot) {
            if (eventSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            if (eventSnapshot.hasError) {
              return Scaffold(
                appBar: AppBar(
                  leading: const AppBackButton(
                    fallbackLocation: '/organizador',
                  ),
                ),
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      eventSnapshot.error.toString(),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              );
            }
            final existing = eventSnapshot.data;
            _fill(existing);
            return Scaffold(
              appBar: AppBar(
                leading: const AppBackButton(fallbackLocation: '/organizador'),
                title: Text(
                  existing == null ? 'Crear evento' : 'Editar evento',
                ),
              ),
              body: ResponsiveContent(
                maxWidth: 680,
                child: Form(
                  key: _form,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                    children: [
                      TextFormField(
                        controller: _title,
                        decoration: const InputDecoration(
                          labelText: 'Nombre del evento',
                        ),
                        validator: _required,
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: _category,
                        decoration: const InputDecoration(
                          labelText: 'Categoría',
                        ),
                        items: const ['Música', 'Cine', 'Deportes']
                            .map(
                              (value) => DropdownMenuItem(
                                value: value,
                                child: Text(value),
                              ),
                            )
                            .toList(),
                        onChanged: (value) =>
                            setState(() => _category = value ?? _category),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _description,
                        minLines: 3,
                        maxLines: 5,
                        decoration: const InputDecoration(
                          labelText: 'Descripción',
                        ),
                        validator: _required,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _imageUrl,
                        keyboardType: TextInputType.url,
                        decoration: const InputDecoration(
                          labelText: 'URL de fotografía (HTTPS)',
                        ),
                        validator: (value) =>
                            value == null ||
                                Uri.tryParse(value)?.scheme != 'https'
                            ? 'Escribe una URL HTTPS válida.'
                            : null,
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed:
                            _uploading ||
                                _saving ||
                                !CloudinaryConfig.isConfigured
                            ? null
                            : _pickAndUploadPhoto,
                        icon: _uploading
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.add_photo_alternate_outlined),
                        label: Text(
                          _uploading
                              ? 'Subiendo fotografía...'
                              : 'Subir fotografía desde la galería',
                        ),
                      ),
                      if (!CloudinaryConfig.isConfigured)
                        const Text(
                          'Configura Cloudinary de EventPass para subir fotografías.',
                          style: TextStyle(color: AppColors.muted),
                        ),
                      if (Uri.tryParse(_imageUrl.text.trim())?.scheme ==
                          'https') ...[
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: AspectRatio(
                            aspectRatio: 16 / 9,
                            child: Image.network(
                              _imageUrl.text.trim(),
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const ColoredBox(
                                color: AppColors.elevated,
                                child: Center(
                                  child: Text('No se pudo mostrar la imagen.'),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _venue,
                        decoration: const InputDecoration(labelText: 'Lugar'),
                        validator: _required,
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        onPressed: _chooseDateTime,
                        icon: const Icon(Icons.calendar_month_outlined),
                        label: Text('Fecha y hora: ${_dateLabel(_startsAt)}'),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _capacity,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Cupos disponibles',
                        ),
                        validator: (value) => _capacityError(value, existing),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _latitude,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                    signed: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'Latitud (opcional)',
                              ),
                              validator: (value) =>
                                  _coordinateError(value, -90, 90),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: _longitude,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                    signed: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'Longitud (opcional)',
                              ),
                              validator: (value) =>
                                  _coordinateError(value, -180, 180),
                            ),
                          ),
                        ],
                      ),
                      if (existing != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          'Cupos ya reservados: ${existing.reservedCount}. No puedes reducir la capacidad por debajo de esta cantidad.',
                          style: const TextStyle(color: AppColors.muted),
                        ),
                      ],
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: _saving || _uploading
                            ? null
                            : () => _save(existing),
                        child: _saving
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                existing == null
                                    ? 'Guardar borrador'
                                    : 'Guardar cambios',
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  String? _required(String? value) => value == null || value.trim().isEmpty
      ? 'Este campo es obligatorio.'
      : null;

  String? _capacityError(String? value, Event? existing) {
    final capacity = int.tryParse(value?.trim() ?? '');
    if (capacity == null || capacity <= 0) {
      return 'Ingresa un número mayor que cero.';
    }
    if (existing != null && capacity < existing.reservedCount) {
      return 'Ya hay ${existing.reservedCount} cupos reservados.';
    }
    return null;
  }

  String? _coordinateError(String? value, double min, double max) {
    if (value == null || value.trim().isEmpty) return null;
    final coordinate = double.tryParse(value.trim());
    return coordinate == null || coordinate < min || coordinate > max
        ? 'Valor entre $min y $max.'
        : null;
  }

  String _dateLabel(DateTime date) =>
      '${date.day}/${date.month}/${date.year} · ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
}
