import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/responsive_content.dart';
import '../../events/data/firestore_event_repository.dart';
import '../../media/data/cloudinary_uploader.dart';
import '../../profile/data/firestore_profile_repository.dart';
import 'organizer_event_form_view_model.dart';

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
  // Sin Firebase no se crea: el formulario solo muestra cómo configurarlo.
  late final OrganizerEventFormViewModel? _viewModel = widget.firebaseReady
      ? OrganizerEventFormViewModel(
          eventId: widget.eventId,
          userId: FirebaseAuth.instance.currentUser?.uid,
          events: FirestoreEventRepository(FirebaseFirestore.instance),
          roleOf: FirestoreProfileRepository(FirebaseFirestore.instance).roleOf,
          newEventId: () =>
              FirebaseFirestore.instance.collection('events').doc().id,
          createUploader: CloudinaryUploader.new,
        )
      : null;

  @override
  void initState() {
    super.initState();
    _viewModel?.load().then((_) => _fillFromExisting());
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _imageUrl.dispose();
    _venue.dispose();
    _capacity.dispose();
    _latitude.dispose();
    _longitude.dispose();
    _viewModel?.dispose();
    super.dispose();
  }

  /// Al editar, copia los datos del evento a los campos de texto.
  void _fillFromExisting() {
    final event = _viewModel?.existing;
    if (event == null || !mounted) return;
    _title.text = event.title;
    _description.text = event.description;
    _imageUrl.text = event.imageUrl;
    _venue.text = event.venue;
    _capacity.text = event.capacity.toString();
    _latitude.text = event.latitude?.toString() ?? '';
    _longitude.text = event.longitude?.toString() ?? '';
  }

  Future<void> _chooseDateTime(OrganizerEventFormViewModel viewModel) async {
    final current = viewModel.startsAt;
    final date = await showDatePicker(
      context: context,
      initialDate: current.isBefore(DateTime.now())
          ? DateTime.now().add(const Duration(days: 1))
          : current,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (!mounted || date == null) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (!mounted || time == null) return;
    viewModel.selectStartsAt(
      DateTime(date.year, date.month, date.day, time.hour, time.minute),
    );
  }

  /// Elige una foto de la galería y la sube a Cloudinary. La URL HTTPS queda
  /// en el formulario y se guarda en Firestore al guardar el evento.
  Future<void> _pickAndUploadPhoto(
    OrganizerEventFormViewModel viewModel,
  ) async {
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
    final result = await viewModel.uploadPhoto(
      bytes: await file.readAsBytes(),
      fileName: file.name,
    );
    if (!mounted) return;
    final url = result.url;
    if (url != null) _imageUrl.text = url;
    _showError(
      result.error ?? 'Fotografía subida. Guarda el evento para conservarla.',
    );
  }

  Future<void> _save(OrganizerEventFormViewModel viewModel) async {
    if (!_form.currentState!.validate()) return;
    final error = await viewModel.save(
      EventFormInput(
        title: _title.text,
        description: _description.text,
        imageUrl: _imageUrl.text,
        venue: _venue.text,
        capacity: _capacity.text,
        latitude: _latitude.text,
        longitude: _longitude.text,
      ),
    );
    if (!mounted) return;
    if (error == null) {
      context.pop();
    } else {
      _showError(error);
    }
  }

  void _showError(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final viewModel = _viewModel;
    if (viewModel == null) {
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
    if (viewModel.needsLogin) {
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
    return ListenableBuilder(
      listenable: Listenable.merge([viewModel, _imageUrl]),
      builder: (context, _) {
        if (viewModel.isLoading) {
          return Scaffold(
            appBar: AppBar(
              leading: const AppBackButton(fallbackLocation: '/organizador'),
            ),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        final loadError = viewModel.loadError;
        if (loadError != null) {
          return Scaffold(
            appBar: AppBar(
              leading: const AppBackButton(fallbackLocation: '/organizador'),
            ),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(loadError, textAlign: TextAlign.center),
              ),
            ),
          );
        }
        if (!viewModel.isOrganizer) {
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
        final existing = viewModel.existing;
        final busy = viewModel.isSaving || viewModel.isUploading;
        return Scaffold(
          appBar: AppBar(
            leading: const AppBackButton(fallbackLocation: '/organizador'),
            title: Text(existing == null ? 'Crear evento' : 'Editar evento'),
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
                    validator: OrganizerEventFormViewModel.requiredField,
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: viewModel.category,
                    decoration: const InputDecoration(labelText: 'Categoría'),
                    items: OrganizerEventFormViewModel.categories
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(value),
                          ),
                        )
                        .toList(),
                    onChanged: (value) =>
                        viewModel.selectCategory(value ?? viewModel.category),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _description,
                    minLines: 3,
                    maxLines: 5,
                    decoration: const InputDecoration(labelText: 'Descripción'),
                    validator: OrganizerEventFormViewModel.requiredField,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _imageUrl,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      labelText: 'URL de fotografía (HTTPS)',
                    ),
                    validator: OrganizerEventFormViewModel.imageUrlError,
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: busy || !viewModel.canUploadPhotos
                        ? null
                        : () => _pickAndUploadPhoto(viewModel),
                    icon: viewModel.isUploading
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.add_photo_alternate_outlined),
                    label: Text(
                      viewModel.isUploading
                          ? 'Subiendo fotografía...'
                          : 'Subir fotografía desde la galería',
                    ),
                  ),
                  if (!viewModel.canUploadPhotos)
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
                    validator: OrganizerEventFormViewModel.requiredField,
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: () => _chooseDateTime(viewModel),
                    icon: const Icon(Icons.calendar_month_outlined),
                    label: Text(
                      'Fecha y hora: ${_dateLabel(viewModel.startsAt)}',
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _capacity,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Cupos disponibles',
                    ),
                    validator: viewModel.capacityError,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _latitude,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                            signed: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Latitud (opcional)',
                          ),
                          validator: (value) =>
                              OrganizerEventFormViewModel.coordinateError(
                                value,
                                -90,
                                90,
                              ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _longitude,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                            signed: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Longitud (opcional)',
                          ),
                          validator: (value) =>
                              OrganizerEventFormViewModel.coordinateError(
                                value,
                                -180,
                                180,
                              ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _pickLocationOnMap,
                    icon: const Icon(Icons.map_outlined),
                    label: const Text('Elegir ubicación en el mapa'),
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
                    onPressed: busy ? null : () => _save(viewModel),
                    child: viewModel.isSaving
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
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
  }

  String _dateLabel(DateTime date) =>
      '${date.day}/${date.month}/${date.year} · ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

  Future<void> _pickLocationOnMap() async {
    final initialLat = double.tryParse(_latitude.text.trim()) ?? -16.5;
    final initialLng = double.tryParse(_longitude.text.trim()) ?? -68.15;
    var selected = LatLng(initialLat, initialLng);
    final confirmed = await showDialog<LatLng>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Toca el mapa para elegir ubicación'),
          content: SizedBox(
            width: 360,
            height: 320,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: selected,
                  initialZoom: 13,
                  onTap: (_, point) => setDialogState(() => selected = point),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'edu.eventpass.eventpass',
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: selected,
                        width: 44,
                        height: 44,
                        child: const Icon(
                          Icons.location_on,
                          color: AppColors.accent,
                          size: 40,
                        ),
                      ),
                    ],
                  ),
                  const SimpleAttributionWidget(
                    source: Text('© OpenStreetMap contributors'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, selected),
              child: const Text('Usar esta ubicación'),
            ),
          ],
        ),
      ),
    );
    if (confirmed == null || !mounted) return;
    _latitude.text = confirmed.latitude.toStringAsFixed(6);
    _longitude.text = confirmed.longitude.toStringAsFixed(6);
  }
}
