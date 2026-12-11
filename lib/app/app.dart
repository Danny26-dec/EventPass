import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_theme.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/register_screen.dart';
import '../features/events/presentation/event_detail_screen.dart';
import '../features/events/presentation/home_screen.dart';
import '../features/events/presentation/popular_events_screen.dart';
import '../features/welcome/presentation/welcome_screen.dart';

class EventPassApp extends StatelessWidget {
  EventPassApp({required this.firebaseReady, super.key});

  final bool firebaseReady;

  late final GoRouter _router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (context, state) => const WelcomeScreen()),
      GoRoute(path: '/inicio', builder: (context, state) => HomeScreen(firebaseReady: firebaseReady)),
      GoRoute(path: '/eventos', builder: (context, state) => const PopularEventsScreen()),
      GoRoute(
        path: '/eventos/:id',
        builder: (context, state) => EventDetailScreen(eventId: state.pathParameters['id']!, firebaseReady: firebaseReady),
      ),
      GoRoute(path: '/ingresar', builder: (context, state) => LoginScreen(firebaseReady: firebaseReady)),
      GoRoute(path: '/registro', builder: (context, state) => RegisterScreen(firebaseReady: firebaseReady)),
    ],
  );

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        title: 'EventPass',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        routerConfig: _router,
      );
}
