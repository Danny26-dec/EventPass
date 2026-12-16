enum AdminSection {
  dashboard,
  users,
  events,
  reservations,
  administrators,
  account,
}

typedef AdminFields = Map<String, dynamic>;

class AdminRecord {
  const AdminRecord(this.id, this.fields);

  final String id;
  final AdminFields fields;

  String value(String key, [String fallback = '']) =>
      fields[key]?.toString() ?? fallback;

  bool get blocked => fields['blocked'] == true;
  String get role => value('role');
  String get status => value('status');
}

String adminLabel(String value) => switch (value) {
  'participant' => 'Participante',
  'organizer' => 'Organizador',
  'admin' => 'Administrador',
  'draft' => 'Borrador',
  'published' => 'Publicado',
  'cancelled' => 'Cancelado',
  'reserved' => 'Reservada',
  'moderated' => 'Moderado',
  'deleted' => 'Eliminado',
  'blocked' => 'Bloqueado',
  'active' => 'Activo',
  _ => value,
};
