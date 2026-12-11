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
        title: data['title'] as String? ?? '',
        category: data['category'] as String? ?? '',
        description: data['description'] as String? ?? '',
        imageUrl: data['imageUrl'] as String? ?? '',
        venue: data['venue'] as String? ?? '',
        startsAt: DateTime.tryParse(data['startsAt'] as String? ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0),
        capacity: (data['capacity'] as num?)?.toInt() ?? 0,
        reservedCount: (data['reservedCount'] as num?)?.toInt() ?? 0,
        status: data['status'] as String? ?? 'published',
        latitude: (data['latitude'] as num?)?.toDouble(),
        longitude: (data['longitude'] as num?)?.toDouble(),
      );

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
