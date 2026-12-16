class AccountProfile {
  const AccountProfile({
    required this.email,
    required this.role,
    this.displayName,
  });

  final String email;
  final String role;
  final String? displayName;

  String get roleLabel => switch (role) {
    'admin' => 'Administrador',
    'organizer' => 'Organizador',
    'participant' => 'Participante',
    _ => 'Sin asignar',
  };
}
