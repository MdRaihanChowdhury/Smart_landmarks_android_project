class VisitActivity {
  final int jobId;
  final int landmarkId;
  final String landmarkTitle;
  final DateTime visitTime;
  final double distance;

  const VisitActivity({
    required this.jobId,
    required this.landmarkId,
    required this.landmarkTitle,
    required this.visitTime,
    required this.distance,
  });

  Map<String, dynamic> toJson() {
    return {
      'jobId': jobId,
      'landmarkId': landmarkId,
      'landmarkTitle': landmarkTitle,
      'visitTime': visitTime.toIso8601String(),
      'distance': distance,
    };
  }

  factory VisitActivity.fromJson(Map<String, dynamic> json) {
    return VisitActivity(
      jobId: (json['jobId'] as num).toInt(),
      landmarkId: (json['landmarkId'] as num).toInt(),
      landmarkTitle: json['landmarkTitle']?.toString() ??
          'Unknown Landmark',
      visitTime: DateTime.parse(json['visitTime'].toString()),
      distance: (json['distance'] as num).toDouble(),
    );
  }
}
