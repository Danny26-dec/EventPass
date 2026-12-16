import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/responsive_content.dart';
import '../data/firebase_auth_repository.dart';
import 'auth_view_model.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({required this.firebaseReady, super.key});
  final bool firebaseReady;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _selectedRole;
  bool _obscurePassword = true;
  late final AuthViewModel? _viewModel = widget.firebaseReady
      ? AuthViewModel(FirebaseAuthRepository(FirebaseAuth.instance))
      : null;
  final _emptyListenable = _NoopListenable();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _viewModel?.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final viewModel = _viewModel;
    if (viewModel == null) return;
    final success = await viewModel.register(
      _email.text,
      _password.text,
      _selectedRole!,
    );
    if (!mounted) return;
    if (success) context.go(viewModel.landingPath);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(leading: const AppBackButton(fallbackLocation: '/ingresar')),
    body: ResponsiveContent(
      maxWidth: 500,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
        children: [
          const Icon(Icons.person_add_alt_1, color: AppColors.accent, size: 42),
          const SizedBox(height: 22),
          Text(
            'Crea tu cuenta',
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          const Text(
            'Guarda tus planes y reserva entradas gratuitas.',
            style: TextStyle(color: AppColors.muted),
          ),
          if (!widget.firebaseReady) ...[
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.elevated,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Text(
                'La autenticación no está conectada. Configura el proyecto Firebase propio siguiendo README.md.',
                style: TextStyle(color: AppColors.muted),
              ),
            ),
          ],
          const SizedBox(height: 26),
          Form(
            key: _form,
            child: Column(
              children: [
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Correo electrónico',
                  ),
                  validator: (value) => value == null || !value.contains('@')
                      ? 'Escribe un correo válido.'
                      : null,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  key: const Key('registration-role'),
                  initialValue: _selectedRole,
                  decoration: const InputDecoration(
                    labelText: 'Tipo de cuenta',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'participant',
                      child: Text('Participante'),
                    ),
                    DropdownMenuItem(
                      value: 'organizer',
                      child: Text('Organizador'),
                    ),
                  ],
                  validator: (value) => value == null
                      ? 'Selecciona Participante u Organizador.'
                      : null,
                  onChanged: (value) => setState(() => _selectedRole = value),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _password,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Contraseña (mínimo 6 caracteres)',
                    suffixIcon: IconButton(
                      tooltip: _obscurePassword
                          ? 'Mostrar contraseña'
                          : 'Ocultar contraseña',
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                    ),
                  ),
                  validator: (value) => value == null || value.length < 6
                      ? 'Usa al menos 6 caracteres.'
                      : null,
                ),
                const SizedBox(height: 22),
                AnimatedBuilder(
                  animation: _viewModel ?? _emptyListenable,
                  builder: (context, _) => SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed:
                          !widget.firebaseReady ||
                              (_viewModel?.isLoading ?? false)
                          ? null
                          : _submit,
                      child: _viewModel?.isLoading == true
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Crear cuenta'),
                    ),
                  ),
                ),
                AnimatedBuilder(
                  animation: _viewModel ?? _emptyListenable,
                  builder: (context, _) {
                    final message = _viewModel?.errorMessage;
                    if (message == null) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        message,
                        style: const TextStyle(color: Colors.redAccent),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => context.go('/ingresar'),
            child: const Text('Ya tengo una cuenta'),
          ),
        ],
      ),
    ),
  );
}

class _NoopListenable extends ChangeNotifier {}
