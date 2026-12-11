import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../events/data/firestore_event_repository.dart';
import '../../events/domain/event.dart';

class OrganizerEventFormScreen extends StatefulWidget {
  const OrganizerEventFormScreen({required this.firebaseReady, this.eventId, super.key});
  final bool firebaseReady;
  final String? eventId;

  @override
  State<OrganizerEventFormScreen> createState() => _OrganizerEventFormScreenState();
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
      : FirestoreEventRepository(FirebaseFirestore.instance).fetchById(widget.eventId!);
  String _category = 'Música';
  DateTime _startsAt = DateTime.now().add(const Duration(days: 7));
  bool _saving = false;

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
      initialDate: _startsAt.isBefore(DateTime.now()) ? DateTime.now().add(const Duration(days: 1)) : _startsAt,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (!mounted || date == null) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_startsAt));
    if (!mounted || time == null) return;
    setState(() => _startsAt = DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  Future<void> _save(Event? existing) async {
    if (!_form.currentState!.validate()) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      context.go('/ingresar');
      return;
    }
    setState(() => _saving = true);
    try {
      final isNew = existing == null;
      final eventId = existing?.id ?? FirebaseFirestore.instance.collection('events').doc().id;
      final event = Event(
        id: eventId,
        title: _title.text.trim(),
        category: _category,
        description: _description.text.trim(),
        imageUrl: _imageUrl.text.trim(),
        venue: _venue.text.trim(),
        startsAt: _startsAt,
        capacity: int.parse(_capacity.text),
        reservedCount: existing?.reservedCount ?? 0,
        status: existing?.status ?? 'draft',
        latitude: _latitude.text.trim().isEmpty ? null : double.parse(_latitude.text.trim()),
        longitude: _longitude.text.trim().isEmpty ? null : double.parse(_longitude.text.trim()),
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
      if (mounted) _showError('No se pudo guardar el evento: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showError(String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    if (!widget.firebaseReady) return const Scaffold(body: Center(child: Text('Conecta el proyecto Firebase de EventPass para continuar.')));
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return Scaffold(appBar: AppBar(), body: Center(child: FilledButton(onPressed: () => context.go('/ingresar'), child: const Text('Inicia sesión'))));
    return FutureBuilder<String?>(
      future: FirebaseFirestore.instance.collection('users').doc(user.uid).get().then((snapshot) => snapshot.data()?['role'] as String?),
      builder: (context, roleSnapshot) {
        if (roleSnapshot.connectionState == ConnectionState.waiting) return const Scaffold(body: Center(child: CircularProgressIndicator()));
        if (roleSnapshot.data != 'organizer') return const Scaffold(body: Center(child: Padding(padding: EdgeInsets.all(24), child: Text('El rol organizer debe habilitarse desde la consola de Firebase.', textAlign: TextAlign.center))));
        return FutureBuilder<Event?>(
          future: _existing,
          builder: (context, eventSnapshot) {
            if (eventSnapshot.connectionState == ConnectionState.waiting) return const Scaffold(body: Center(child: CircularProgressIndicator()));
            if (eventSnapshot.hasError) return Scaffold(appBar: AppBar(), body: Center(child: Text(eventSnapshot.error.toString())));
            final existing = eventSnapshot.data;
            _fill(existing);
            return Scaffold(
              appBar: AppBar(title: Text(existing == null ? 'Crear evento' : 'Editar evento')),
              body: Form(
                key: _form,
                child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
                  TextFormField(controller: _title, decoration: const InputDecoration(labelText: 'Nombre del evento'), validator: _required),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: _category,
                    decoration: const InputDecoration(labelText: 'Categoría'),
                    items: const ['Música', 'Cine', 'Deportes', 'Cultura', 'Comunidad'].map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
                    onChanged: (value) => setState(() => _category = value ?? _category),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(controller: _description, minLines: 3, maxLines: 5, decoration: const InputDecoration(labelText: 'Descripción'), validator: _required),
                  const SizedBox(height: 14),
                  TextFormField(controller: _imageUrl, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'URL de fotografía (HTTPS)'), validator: (value) => value == null || Uri.tryParse(value)?.scheme != 'https' ? 'Escribe una URL HTTPS válida.' : null),
                  const SizedBox(height: 14),
                  TextFormField(controller: _venue, decoration: const InputDecoration(labelText: 'Lugar'), validator: _required),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(onPressed: _chooseDateTime, icon: const Icon(Icons.calendar_month_outlined), label: Text('Fecha y hora: ${_dateLabel(_startsAt)}')),
                  const SizedBox(height: 14),
                  TextFormField(controller: _capacity, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Cupos disponibles'), validator: (value) => int.tryParse(value ?? '') == null || int.parse(value!) <= 0 ? 'Ingresa un número mayor que cero.' : null),
                  const SizedBox(height: 14),
                  Row(children: [
                    Expanded(child: TextFormField(controller: _latitude, keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true), decoration: const InputDecoration(labelText: 'Latitud (opcional)'), validator: (value) => _coordinateError(value, -90, 90))),
                    const SizedBox(width: 10),
                    Expanded(child: TextFormField(controller: _longitude, keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true), decoration: const InputDecoration(labelText: 'Longitud (opcional)'), validator: (value) => _coordinateError(value, -180, 180))),
                  ]),
                  if (existing != null) ...[
                    const SizedBox(height: 10),
                    Text('Cupos ya reservados: ${existing.reservedCount}. No puedes reducir la capacidad por debajo de esta cantidad.', style: const TextStyle(color: AppColors.muted)),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(onPressed: _saving ? null : () => _save(existing), child: _saving ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(existing == null ? 'Guardar borrador' : 'Guardar cambios')),
                ]),
              ),
            );
          },
        );
      },
    );
  }

  String? _required(String? value) => value == null || value.trim().isEmpty ? 'Este campo es obligatorio.' : null;

  String? _coordinateError(String? value, double min, double max) {
    if (value == null || value.trim().isEmpty) return null;
    final coordinate = double.tryParse(value.trim());
    return coordinate == null || coordinate < min || coordinate > max ? 'Valor entre $min y $max.' : null;
  }

  String _dateLabel(DateTime date) => '${date.day}/${date.month}/${date.year} · ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
}
