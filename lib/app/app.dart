import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';

import '../core/session/account_access_gate.dart';
import '../core/session/account_role.dart';
import '../features/admin/presentation/admin_screen.dart';
import '../core/theme/app_theme.dart';
import '../core/navigation/app_route_observer.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/register_screen.dart';
import '../features/events/presentation/event_detail_screen.dart';
import '../features/events/presentation/home_screen.dart';
import '../features/events/presentation/popular_events_screen.dart';
import '../features/favorites/presentation/favorites_screen.dart';
import '../features/map/presentation/event_map_screen.dart';
import '../features/organizer/presentation/organizer_dashboard_screen.dart';
import '../features/organizer/presentation/organizer_event_form_screen.dart';
import '../features/organizer/presentation/participants_screen.dart';
import '../features/profile/presentation/profile_screen.dart';
import '../features/tickets/presentation/my_tickets_screen.dart';

import '../features/welcome/presentation/welcome_screen.dart';

class EventPassApp extends StatelessWidget {
  EventPassApp({required this.firebaseReady, super.key});

  final bool firebaseReady;

  late final GoRouter _router = GoRouter(
    initialLocation: '/',
    observers: [appRouteObserver],
    redirect: (context, state) async {
      final requiredRole = state.matchedLocation == '/admin'
          ? 'admin'
          : state.matchedLocation.startsWith('/organizador')
          ? 'organizer'
          : null;
      if (!firebaseReady) return requiredRole == null ? null : '/ingresar';
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return requiredRole == null ? null : '/ingresar';
      try {
        final profile = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        final role = effectiveRole(profile.data());
        if (role == 'admin' &&
            !['/admin', '/perfil'].contains(state.matchedLocation)) {
          return '/admin';
        }
        if (requiredRole != null && role != requiredRole) return '/perfil';
        return null;
      } on FirebaseException {
        return requiredRole == null ? null : '/perfil';
      }
    },
    routes: [
      GoRoute(
        path: '/admin',
        builder: (context, state) {
          final user = firebaseReady ? FirebaseAuth.instance.currentUser : null;
          return user == null
              ? LoginScreen(firebaseReady: firebaseReady)
              : AdminScreen(uid: user.uid);
        },
      ),
      GoRoute(path: '/', builder: (context, state) => const WelcomeScreen()),
      GoRoute(
        path: '/inicio',
        builder: (context, state) => HomeScreen(firebaseReady: firebaseReady),
      ),
      GoRoute(
        path: '/perfil',
        builder: (context, state) =>
            ProfileScreen(firebaseReady: firebaseReady),
      ),
      GoRoute(
        path: '/eventos',
        builder: (context, state) =>
            PopularEventsScreen(firebaseReady: firebaseReady),
      ),
      GoRoute(
        path: '/organizador',
        builder: (context, state) =>
            OrganizerDashboardScreen(firebaseReady: firebaseReady),
      ),
      GoRoute(
        path: '/organizador/eventos/nuevo',
        builder: (context, state) =>
            OrganizerEventFormScreen(firebaseReady: firebaseReady),
      ),
      GoRoute(
        path: '/organizador/eventos/:id/editar',
        builder: (context, state) => OrganizerEventFormScreen(
          firebaseReady: firebaseReady,
          eventId: state.pathParameters['id'],
        ),
      ),
      GoRoute(
        path: '/organizador/eventos/:id/participantes',
        builder: (context, state) => ParticipantsScreen(
          eventId: state.pathParameters['id']!,
          firebaseReady: firebaseReady,
        ),
      ),
      GoRoute(
        path: '/eventos/:id',
        builder: (context, state) => EventDetailScreen(
          eventId: state.pathParameters['id']!,
          firebaseReady: firebaseReady,
        ),
      ),
      GoRoute(
        path: '/ingresar',
        builder: (context, state) => LoginScreen(firebaseReady: firebaseReady),
      ),
      GoRoute(
        path: '/registro',
        builder: (context, state) =>
            RegisterScreen(firebaseReady: firebaseReady),
      ),

      GoRoute(
        path: '/mapa',
        builder: (context, state) =>
            EventMapScreen(firebaseReady: firebaseReady),
      ),
      GoRoute(
        path: '/favoritos',
        builder: (context, state) =>
            FavoritesScreen(firebaseReady: firebaseReady),
      ),
      GoRoute(
        path: '/mis-entradas',
        builder: (context, state) =>
            MyTicketsScreen(firebaseReady: firebaseReady),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'EventPass',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.dark,
    routerConfig: _router,
    builder: firebaseReady
        ? (context, child) =>
              AccountAccessGate(onRoleChanged: _router.refresh, child: child!)
        : null,
  );
}
