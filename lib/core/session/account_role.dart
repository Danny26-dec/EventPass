/// Personal preferences and administrative authority are stored separately.
const personalRoles = {'participant', 'organizer'};
const administratorLevels = {'owner', 'lead', 'normal'};

String? effectiveRole(Map<String, dynamic>? profile) {
  if (profile == null || profile['blocked'] == true) return null;
  if (administratorLevels.contains(profile['adminLevel'])) return 'admin';
  final role = profile['role'];
  return role is String && personalRoles.contains(role) ? role : null;
}
