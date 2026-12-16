import 'package:cloud_firestore/cloud_firestore.dart';

class Event {
  const Event({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    required this.imageUrl,
    required this.venue,
    required this.startsAt,
    required this.capacity,
    required this.reservedCount,
    this.status = 'published',
    this.latitude,
    this.longitude,
  });

  final String id;
  final String title;
  final String category;
  final String description;
  final String imageUrl;
  final String venue;
  final DateTime startsAt;
  final int capacity;
  final int reservedCount;
  final String status;
  final double? latitude;
  final double? longitude;

  int get remainingPlaces => (capacity - reservedCount).clamp(0, capacity);

  factory Event.fromMap(String id, Map<String, dynamic> data) => Event(
    id: id,
    title: data['title']?.toString() ?? '',
    category: data['category']?.toString() ?? '',
    description: data['description']?.toString() ?? '',
    imageUrl: data['imageUrl']?.toString() ?? '',
    venue: data['venue']?.toString() ?? '',
    startsAt: _dateFrom(data['startsAt']),
    capacity: (data['capacity'] as num?)?.toInt() ?? 0,
    reservedCount: (data['reservedCount'] as num?)?.toInt() ?? 0,
    status: data['status'] as String? ?? 'published',
    latitude: (data['latitude'] as num?)?.toDouble(),
    longitude: (data['longitude'] as num?)?.toDouble(),
  );

  static DateTime _dateFrom(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) {
      return DateTime.tryParse(value) ?? DateTime.fromMillisecondsSinceEpoch(0);
    }
    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  Map<String, Object?> toMap() => {
    'title': title,
    'category': category,
    'description': description,
    'imageUrl': imageUrl,
    'venue': venue,
    'startsAt': startsAt.toIso8601String(),
    'capacity': capacity,
    'reservedCount': reservedCount,
    'status': status,
    'latitude': latitude,
    'longitude': longitude,
  };
}
