import '../../organizer/data/demo_events.dart';
import '../domain/event.dart';

/// Visual fixtures used until EventPass's own Firebase project is configured.
final sampleEvents = <Event>[
  Event(
    id: 'festival-colores',
    title: 'Festival de Colores',
    category: 'Música',
    description: 'Una tarde de música en vivo, baile y colores para compartir con la comunidad.',
    imageUrl: 'https://images.unsplash.com/photo-1533174072545-7a4b6ad7a6c3?auto=format&fit=crop&w=1200&q=85',
    venue: 'Parque Urbano Central, La Paz',
    startsAt: DateTime(2026, 12, 18, 18),
    capacity: 300,
    reservedCount: 184,
    latitude: -16.5048,
    longitude: -68.1310,
  ),
  Event(
    id: 'noche-electronica',
    title: 'Noche electrónica',
    category: 'Música',
    description: 'Sets de música electrónica con artistas locales y una puesta de luces envolvente.',
    imageUrl: 'https://images.unsplash.com/photo-1470229722913-7c0e2dbbafd3?auto=format&fit=crop&w=1200&q=85',
    venue: 'Campo Ferial Chuquiago Marka, La Paz',
    startsAt: DateTime(2026, 12, 20, 20),
    capacity: 220,
    reservedCount: 92,
    latitude: -16.5396,
    longitude: -68.0796,
  ),
  Event(
    id: 'cine-al-aire-libre',
    title: 'Cine al aire libre',
    category: 'Cine',
    description: 'Proyección bajo las estrellas. Trae una manta y disfruta la función con entrada gratuita.',
    imageUrl: 'https://images.unsplash.com/photo-1489599849927-2ee91cede3ba?auto=format&fit=crop&w=1200&q=85',
    venue: 'Parque Laikakota, La Paz',
    startsAt: DateTime(2026, 12, 22, 19),
    capacity: 120,
    reservedCount: 55,
    latitude: -16.5050,
    longitude: -68.1218,
  ),
  ...demoEvents(),
];
