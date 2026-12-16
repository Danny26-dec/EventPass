import 'package:flutter/foundation.dart';

import '../../../core/errors/error_message.dart';
import '../domain/account_profile.dart';

/// Estado de "Mi cuenta": los datos del perfil y el cierre de sesión.
class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel({required this._loadProfile, required this._signOut});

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

  Future<void> signOut() => _signOut();
}
