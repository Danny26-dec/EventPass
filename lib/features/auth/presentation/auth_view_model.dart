import 'package:flutter/foundation.dart';

import '../../../core/errors/app_exception.dart';
import '../domain/auth_repository.dart';

class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._repository);

  final AuthRepository _repository;
  bool isLoading = false;
  String? errorMessage;
  String? role;

  String get landingPath => switch (role) {
    'organizer' => '/organizador',
    'admin' => '/admin',
    _ => '/inicio',
  };

  Future<bool> signIn(String email, String password) =>
      _run(() => _repository.signIn(email: email, password: password));

  Future<bool> register(String email, String password, String role) => _run(
    () => _repository.register(email: email, password: password, role: role),
  );

  Future<bool> _run(Future<String> Function() action) async {
    isLoading = true;
    errorMessage = null;
    role = null;
    notifyListeners();
    try {
      role = await action();
      return true;
    } on AppException catch (error) {
      errorMessage = error.message;
    } catch (_) {
      errorMessage = 'Ocurrió un error. Inténtalo de nuevo.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
    return false;
  }
}
