import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  static const _image = 'https://images.unsplash.com/photo-1506157786151-b8491531f063?auto=format&fit=crop&w=1400&q=90';

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(_image, fit: BoxFit.cover, errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.elevated)),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x220E0821), Color(0x55190D32), AppColors.background],
                  stops: [0.15, 0.47, 0.78],
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Icon(Icons.confirmation_number_rounded, color: AppColors.accent),
                      const SizedBox(width: 8),
                      Text('EventPass', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                    ]),
                    const Spacer(),
                    Text('Tu próximo plan\nempieza aquí', style: Theme.of(context).textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.w800, height: 1.05)),
                    const SizedBox(height: 14),
                    Text('Descubre eventos cerca de ti y reserva tu entrada gratuita.', style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.text.withValues(alpha: .86))),
                    const SizedBox(height: 28),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => context.go('/inicio'),
                        child: const Text('Explorar eventos'),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Center(
                      child: TextButton(
                        onPressed: () => context.push('/ingresar'),
                        child: const Text('Ya tengo una cuenta · Iniciar sesión'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}
