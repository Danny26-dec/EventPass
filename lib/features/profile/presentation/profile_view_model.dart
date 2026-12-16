import 'package:flutter/foundation.dart';

import '../../../core/errors/error_message.dart';
import '../domain/account_profile.dart';

/// Estado de "Mi cuenta": los datos del perfil y el cierre de sesión.
class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel({
    required this._loadProfile,
    required this._signOut,
    this._switchRole,
  });

  final Future<String> Function(String)? _switchRole;
  bool changingRole = false;
  bool _disposed = false;

  final Future<AccountProfile> Function() _loadProfile;
  final Future<void> Function() _signOut;

  AccountProfile? profile;
  bool isLoading = false;
  String? errorMessage;

  Future<void> load() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      profile = await _loadProfile();
    } catch (error) {
      errorMessage = userMessage(
        error,
        fallback: 'No se pudieron cargar los datos de tu cuenta.',
      );
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> changeRole(String role) async {
    if (changingRole || _switchRole == null) return null;
    changingRole = true;
    notifyListeners();
    try {
      return await _switchRole(role);
    } catch (error) {
      errorMessage = userMessage(error, fallback: 'No se pudo cambiar el rol.');
      return null;
    } finally {
      changingRole = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> signOut() => _signOut();
}
