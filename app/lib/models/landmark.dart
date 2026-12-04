class Landmark {
  final int id;
  final String title;
  final double latitude;
  final double longitude;
  final String image;
  final bool isActive;
  final int visitCount;
  final double averageDistance;
  final double score;

  const Landmark({
    required this.id,
    required this.title,
    required this.latitude,
    required this.longitude,
    required this.image,
    required this.isActive,
    required this.visitCount,
    required this.averageDistance,
    required this.score,
  });

  factory Landmark.fromJson(Map<String, dynamic> json) {
    return Landmark(
      id: _toInt(json['id']),
      title: (json['title'] ?? 'Untitled Landmark').toString(),
      latitude: _toDouble(json['lat']),
      longitude: _toDouble(json['lon']),
      image: (json['image'] ?? '').toString(),
      isActive: _toInt(json['is_active'], defaultValue: 1) == 1,
      visitCount: _toInt(json['visit_count']),
      averageDistance: _toDouble(json['avg_distance']),
      score: _toDouble(json['score']),
    );
  }

  static int _toInt(dynamic value, {int defaultValue = 0}) {
    if (value == null) return defaultValue;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString()) ?? defaultValue;
  }

  static double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0.0;
  }
}
