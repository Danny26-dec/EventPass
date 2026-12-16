import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/responsive_content.dart';
import '../data/firestore_profile_repository.dart';
import 'profile_view_model.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({required this.firebaseReady, super.key});

  final bool firebaseReady;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final ProfileViewModel? _viewModel = _createViewModel();

  /// Sin Firebase o sin sesión no se crea: la pantalla solo muestra el aviso.
  ProfileViewModel? _createViewModel() {
    final user = widget.firebaseReady
        ? FirebaseAuth.instance.currentUser
        : null;
    if (user == null) return null;
    final repository = FirestoreProfileRepository(FirebaseFirestore.instance);
    return ProfileViewModel(
      loadProfile: () => repository.fetch(user),
      switchRole: (role) => repository.switchRole(user, role),
      signOut: FirebaseAuth.instance.signOut,
    );
  }

  @override
  void initState() {
    super.initState();
    _viewModel?.load();
  }

  @override
  void dispose() {
    _viewModel?.dispose();
    super.dispose();
  }

  Future<void> _signOut() async {
    await _viewModel?.signOut();
    if (mounted) context.go('/');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: const AppBackButton(fallbackLocation: '/inicio'),
      title: const Text('Mi cuenta'),
    ),
    body: ResponsiveContent(maxWidth: 620, child: _readyBody(context)),
  );

  Widget _readyBody(BuildContext context) {
    if (!widget.firebaseReady) {
      return const _MessageCard(
        text: 'Firebase no está disponible en esta ejecución.',
      );
    }
    final viewModel = _viewModel;
    if (viewModel == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.account_circle_outlined,
                size: 54,
                color: AppColors.accent,
              ),
              const SizedBox(height: 16),
              const Text('Inicia sesión para consultar tu perfil.'),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () => context.push('/ingresar'),
                child: const Text('Iniciar sesión'),
              ),
            ],
          ),
        ),
      );
    }
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        if (viewModel.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        final error = viewModel.errorMessage;
        final profile = viewModel.profile;
        if (error != null || profile == null) {
          return _MessageCard(
            text: error ?? 'No se pudieron cargar los datos de tu cuenta.',
            action: TextButton.icon(
              onPressed: viewModel.load,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
          children: [
            CircleAvatar(
              radius: 38,
              backgroundColor: AppColors.elevated,
              child: Text(
                (profile.displayName?.trim().isNotEmpty == true
                        ? profile.displayName!.trim()[0]
                        : profile.email.isNotEmpty
                        ? profile.email[0]
                        : 'E')
                    .toUpperCase(),
                style: const TextStyle(
                  color: AppColors.accent,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              profile.displayName?.trim().isNotEmpty == true
                  ? profile.displayName!
                  : 'Tu perfil EventPass',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 24),
            _ProfileInfoRow(
              icon: Icons.email_outlined,
              label: 'Correo',
              value: profile.email,
            ),
            const SizedBox(height: 12),
            _ProfileInfoRow(
              icon: Icons.badge_outlined,
              label: 'Rol',
              value: profile.roleLabel,
            ),
            const SizedBox(height: 24),
            if (['participant', 'organizer'].contains(profile.role)) ...[
              OutlinedButton.icon(
                onPressed: viewModel.changingRole
                    ? null
                    : () async {
                        final role = await viewModel.changeRole(
                          profile.role == 'participant'
                              ? 'organizer'
                              : 'participant',
                        );
                        if (context.mounted && role != null) {
                          context.go(
                            role == 'organizer' ? '/organizador' : '/inicio',
                          );
                        }
                      },
                icon: const Icon(Icons.swap_horiz),
                label: const Text('Cambiar de rol'),
              ),
              const SizedBox(height: 12),
            ],
            if (profile.role == 'admin') ...[
              FilledButton.icon(
                onPressed: () => context.push('/admin'),
                icon: const Icon(Icons.admin_panel_settings_outlined),
                label: const Text('Abrir panel de administración'),
              ),
            ] else if (profile.role == 'organizer') ...[
              FilledButton.icon(
                onPressed: () => context.push('/organizador'),
                icon: const Icon(Icons.event_available_outlined),
                label: const Text('Abrir panel de organización'),
              ),
            ] else if (profile.role == 'participant') ...[
              const _MessageCard(
                text: 'Tu cuenta tiene el rol Participante. Puedes consultar eventos publicados y gestionar tus entradas.',
              ),
            ] else ...[
              const _MessageCard(
                text: 'No se pudo verificar un rol válido para esta cuenta. Cierra sesión e inténtalo nuevamente.',
              ),
            ],
            const SizedBox(height: 22),
            TextButton.icon(
              onPressed: _signOut,
              icon: const Icon(Icons.logout),
              label: const Text('Cerrar sesión'),
            ),
          ],
        );
      },
    );
  }
}

class _ProfileInfoRow extends StatelessWidget {
  const _ProfileInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: AppColors.elevated,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        Icon(icon, color: AppColors.accent),
        const SizedBox(width: 12),
        Text('$label  ', style: const TextStyle(color: AppColors.muted)),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({required this.text, this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.elevated,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.text, height: 1.45),
        ),
        if (action != null) ...[const SizedBox(height: 8), action!],
      ],
    ),
  );
}
