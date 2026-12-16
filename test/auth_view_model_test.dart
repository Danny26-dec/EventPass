import 'package:eventpass/features/auth/domain/auth_repository.dart';
import 'package:eventpass/features/auth/presentation/auth_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

class _AuthRepositoryStub implements AuthRepository {
  _AuthRepositoryStub(this.role);

  final String role;
  String? registeredRole;

  @override
  Future<String> signIn({
    required String email,
    required String password,
  }) async => role;

  @override
  Future<String> register({
    required String email,
    required String password,
    required String role,
  }) async {
    registeredRole = role;
    return role;
  }

  @override
  Future<void> signOut() async {}
}

void main() {
  test('participants enter the catalog after sign-in', () async {
    final viewModel = AuthViewModel(_AuthRepositoryStub('participant'));
    expect(await viewModel.signIn('p@example.test', 'pass123'), isTrue);
    expect(viewModel.landingPath, '/inicio');
    viewModel.dispose();
  });

  test('organizers enter their panel after sign-in', () async {
    final viewModel = AuthViewModel(_AuthRepositoryStub('organizer'));
    expect(await viewModel.signIn('o@example.test', 'pass123'), isTrue);
    expect(viewModel.landingPath, '/organizador');
    viewModel.dispose();
  });

  test(
    'registration persists the selected organizer role and opens its panel',
    () async {
      final repository = _AuthRepositoryStub('participant');
      final viewModel = AuthViewModel(repository);
      expect(
        await viewModel.register('o@example.test', 'pass123', 'organizer'),
        isTrue,
      );
      expect(repository.registeredRole, 'organizer');
      expect(viewModel.landingPath, '/organizador');
      viewModel.dispose();
    },
  );
}
