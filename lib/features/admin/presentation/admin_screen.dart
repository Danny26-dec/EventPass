import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../data/admin_repository.dart';
import '../domain/admin_record.dart';
import 'admin_view_model.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({required this.uid, super.key});
  final String uid;

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  late final _repository = AdminRepository(
    FirebaseFirestore.instance,
    widget.uid,
  );
  late final _access = _repository.watchAccess();
  late final _model = AdminViewModel(_repository);

  @override
  void dispose() {
    _search.dispose();
    _model.dispose();
    super.dispose();
  }

  static const _destinations = {
    AdminSection.dashboard: ('Inicio', Icons.dashboard_outlined),
    AdminSection.users: ('Usuarios', Icons.people_outline),
    AdminSection.events: ('Eventos', Icons.event_outlined),
    AdminSection.reservations: ('Reservas', Icons.confirmation_number_outlined),
    AdminSection.administrators: (
      'Administradores',
      Icons.admin_panel_settings_outlined,
    ),
    AdminSection.account: ('Mi cuenta', Icons.person_outline),
  };

  AdminAccess? _permissions;
  bool _loaded = false;
  final _search = TextEditingController();

  void _navigate(AdminSection section) {
    if (section == AdminSection.account) {
      context.push('/perfil');
      return;
    }
    _search.clear();
    _model.select(section);
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<AdminAccess?>(
    stream: _access,
    builder: (context, access) {
      if (access.connectionState == ConnectionState.waiting) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      _permissions = access.data;
      if (_permissions == null) {
        _loaded = false;
        return Scaffold(
          appBar: AppBar(title: const Text('Administración')),
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Tu cuenta no tiene acceso al panel.'),
                TextButton(
                  onPressed: () => context.go('/perfil'),
                  child: const Text('Ir a Mi cuenta'),
                ),
              ],
            ),
          ),
        );
      }
      if (!_loaded) {
        _loaded = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _model.load();
        });
      }
      return ListenableBuilder(
        listenable: _model,
        builder: (context, _) => _panel(),
      );
    },
  );

  Widget _panel() => Scaffold(
    appBar: AppBar(
      title: const Text('EventPass · Administración'),
      actions: [
        IconButton(
          onPressed: _model.loading ? null : _model.load,
          tooltip: 'Actualizar',
          icon: const Icon(Icons.refresh),
        ),
        IconButton(
          tooltip: 'Cerrar sesión',
          onPressed: () async {
            await FirebaseAuth.instance.signOut();
            if (mounted) context.go('/');
          },
          icon: const Icon(Icons.logout),
        ),
      ],
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: _destinations.entries
                      .map(
                        (entry) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(entry.value.$1),
                            avatar: Icon(entry.value.$2, size: 18),
                            selected: _model.section == entry.key,
                            selectedColor: AppColors.accent,
                            labelStyle: TextStyle(
                              color: _model.section == entry.key
                                  ? AppColors.background
                                  : AppColors.text,
                            ),
                            iconTheme: IconThemeData(
                              color: _model.section == entry.key
                                  ? AppColors.background
                                  : AppColors.accent,
                            ),
                            onSelected: (_) => _navigate(entry.key),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              Expanded(child: _content()),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _content() {
    if (_model.loading) return const Center(child: CircularProgressIndicator());
    if (_model.error case final String error) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(error, textAlign: TextAlign.center),
            TextButton(onPressed: _model.load, child: const Text('Reintentar')),
          ],
        ),
      );
    }
    if (_model.section == AdminSection.dashboard) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Resumen general',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: _model.stats.entries
                .map(
                  (entry) => SizedBox(
                    width: 156,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${entry.value}',
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                            Text(
                              entry.key,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 12),
          const Text(
            'Los totales incluyen los eventos retirados y las reservas canceladas.',
          ),
        ],
      );
    }
    final section = _model.section;
    final options = <String>{
      '',
      ...switch (section) {
        AdminSection.users || AdminSection.administrators => [
          'participant',
          'organizer',
          'admin',
          'active',
          'blocked',
        ],
        AdminSection.events => [
          'draft',
          'published',
          'cancelled',
          'moderated',
          'deleted',
          ..._model.records
              .map((event) => event.value('category'))
              .where((category) => category.isNotEmpty)
              .toSet(),
        ],
        AdminSection.reservations => ['reserved', 'cancelled'],
        _ => <String>[],
      },
    };
    final matches =
        section == AdminSection.administrators &&
            _permissions?.canAssign != true
        ? _model.visibleRecords
              .where((record) => record.role == 'admin')
              .toList()
        : _model.visibleRecords;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        TextField(
          controller: _search,
          onChanged: _model.setSearch,
          decoration: const InputDecoration(
            labelText: 'Buscar',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: options
              .map(
                (option) => FilterChip(
                  label: Text(option.isEmpty ? 'Todos' : adminLabel(option)),
                  selected: _model.filter == option,
                  selectedColor: AppColors.accent,
                  checkmarkColor: AppColors.background,
                  labelStyle: TextStyle(
                    color: _model.filter == option
                        ? AppColors.background
                        : AppColors.text,
                  ),
                  onSelected: (_) => _model.setFilter(option),
                ),
              )
              .toList(),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text('${matches.length} resultados'),
        ),
        for (final record in matches) _recordTile(record),
        if (section == AdminSection.administrators) ...[
          const Divider(),
          Text(
            'Actividad administrativa reciente',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          if (_model.audit.isEmpty)
            const Text('Todavía no hay acciones registradas.'),
          for (final entry in _model.audit)
            ListTile(
              title: Text(
                '${adminLabel(entry.value('from'))} → ${adminLabel(entry.value('to'))}',
              ),
              subtitle: Text(
                'Destino: ${entry.value('target')}\nResponsable: ${entry.value('actor')} · ${_display(entry.fields['at'])}',
              ),
            ),
        ],
      ],
    );
  }

  Widget _recordTile(AdminRecord record) {
    final section = _model.section;
    final (title, description) = switch (section) {
      AdminSection.events => (
        record.value('title', record.id),
        '${record.value('category')} · ${adminLabel(record.status)}',
      ),
      AdminSection.reservations => (
        'Evento ${record.value('eventId')}',
        'Cuenta ${record.value('userId')} · ${adminLabel(record.status)}',
      ),
      _ => (
        record.value('email', record.id),
        '${adminLabel(record.role == 'admin' ? record.level : record.role)} · ${record.blocked ? 'Bloqueado' : 'Activo'}',
      ),
    };
    return Card(
      child: ListTile(
        title: Text(title),
        subtitle: Text(description),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _details(record, title, section),
      ),
    );
  }

  String _display(Object? value) {
    if (value is Timestamp) {
      final local = value.toDate().toLocal();
      final locale = MaterialLocalizations.of(context);
      return "${locale.formatShortDate(local)} ${locale.formatTimeOfDay(TimeOfDay.fromDateTime(local), alwaysUse24HourFormat: true)}";
    }
    return value?.toString() ?? '—';
  }

  Future<void> _details(
    AdminRecord record,
    String title,
    AdminSection section,
  ) async {
    final actions = <String, Future<void> Function()>{};
    final isSelf = record.id == 'users/${widget.uid}';
    if (section == AdminSection.users &&
        record.role != 'admin' &&
        !isSelf &&
        _permissions?.isProtected(record.uid) == false) {
      actions[record.blocked ? 'Desbloquear' : 'Bloquear'] = () =>
          _repository.setBlocked(record, !record.blocked);
    }
    const grantLabel = 'Asignar permisos';
    if (section == AdminSection.administrators &&
        _permissions?.canManage(record, widget.uid) == true) {
      final grant = record.role != 'admin';
      actions[grant ? grantLabel : 'Retirar permisos'] = () => _repository
          .setAdministrator(record, grant, dedicatedAccountConfirmed: grant);
    }
    if (section == AdminSection.events && record.status != 'deleted') {
      if (record.status == 'moderated') {
        actions['Devolver a borrador'] = () =>
            _repository.moderate(record, 'draft');
      } else {
        actions['Retirar de publicación'] = () =>
            _repository.moderate(record, 'moderated');
      }
      actions['Eliminar lógicamente'] = () =>
          _repository.moderate(record, 'deleted');
    }
    final labels = switch (section) {
      AdminSection.events => const {
        'title': 'Título',
        'category': 'Categoría',
        'description': 'Descripción',
        'venue': 'Lugar',
        'startsAt': 'Fecha y hora',
        'capacity': 'Cupos',
        'reservedCount': 'Reservas activas',
        'status': 'Estado',
        'organizerId': 'Organizador',
      },
      AdminSection.reservations => const {
        'eventId': 'Evento',
        'userId': 'Participante',
        'status': 'Estado',
        'reservedAt': 'Fecha de reserva',
        'cancelledAt': 'Fecha de cancelación',
      },
      _ => const {
        'email': 'Correo',
        'displayName': 'Nombre',
        'role': 'Último rol personal',
        'adminLevel': 'Autoridad administrativa',
        'createdAt': 'Fecha de registro',
      },
    };
    final action = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SelectableText(record.id),
              for (final entry in labels.entries)
                if (record.fields.containsKey(entry.key))
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(entry.value),
                    subtitle: SelectableText(
                      adminLabel(_display(record.fields[entry.key])),
                    ),
                  ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
          for (final entry in actions.entries)
            FilledButton(
              onPressed: _model.saving
                  ? null
                  : () => Navigator.pop(context, entry.key),
              child: Text(
                entry.key,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
    if (!mounted || action == null) return;
    String confirmation = '¿Confirmas esta acción sobre $title?';
    if (action == grantLabel) {
      try {
        final (events, reservations) = await _repository.personalDataCounts(
          record,
        );
        confirmation =
            'Esta cuenta tiene $events eventos y $reservations reservas vinculados. '
            'Los datos y el UID se conservan. La cuenta accederá solo al panel. '
            'Confirma únicamente si verificaste que este correo es independiente del personal.';
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No se pudieron verificar los datos vinculados.'),
            ),
          );
        }
        return;
      }
    }
    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(action),
        content: Text(confirmation),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final error = await _model.act(actions[action]!);
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error ?? 'Acción registrada.')));
    }
  }
}
