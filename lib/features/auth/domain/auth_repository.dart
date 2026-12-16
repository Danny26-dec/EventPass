abstract interface class AuthRepository {
  Future<String> signIn({required String email, required String password});
  Future<String> register({
    required String email,
    required String password,
    required String role,
  });
  Future<void> signOut();
}
