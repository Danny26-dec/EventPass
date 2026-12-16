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
  String get uid => id.split('/').last;
  String get level => value('adminLevel', 'personal');
  String get role => level == 'personal' ? value('role') : 'admin';
  String get status => value('status');
}

class AdminAccess {
  const AdminAccess(this.level, this.ownerUid, this.leadUid);
  final String level;
  final String ownerUid;
  final String leadUid;

  bool isProtected(String uid) => uid == ownerUid || uid == leadUid;
  bool get canAssign => level == 'owner' || level == 'lead';

  bool canManage(AdminRecord user, String actor) =>
      canAssign &&
      !user.blocked &&
      user.uid != actor &&
      user.uid != ownerUid &&
      (user.uid != leadUid || level == 'owner');
}

String adminLabel(String value) => switch (value) {
  'participant' => 'Participante',
  'organizer' => 'Organizador',
  'admin' => 'Administrador',
  'owner' => 'Propietaria principal',
  'lead' => 'Administradora principal',
  'normal' => 'Administrador normal',
  'personal' => 'Cuenta personal',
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
