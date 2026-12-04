class PendingVisit {
  final int landmarkId;
  final String landmarkTitle;
  final double userLatitude;
  final double userLongitude;
  final DateTime queuedAt;

  // Server job ID; null until the visit is submitted.
  final int? jobId;

  const PendingVisit({
    required this.landmarkId,
    required this.landmarkTitle,
    required this.userLatitude,
    required this.userLongitude,
    required this.queuedAt,
    this.jobId,
  });

  // Create an updated copy with the server job ID.
  PendingVisit copyWith({
    int? jobId,
  }) {
    return PendingVisit(
      landmarkId: landmarkId,
      landmarkTitle: landmarkTitle,
      userLatitude: userLatitude,
      userLongitude: userLongitude,
      queuedAt: queuedAt,
      jobId: jobId ?? this.jobId,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'landmarkId': landmarkId,
      'landmarkTitle': landmarkTitle,
      'userLatitude': userLatitude,
      'userLongitude': userLongitude,
      'queuedAt': queuedAt.toIso8601String(),
      'jobId': jobId,
    };
  }

  factory PendingVisit.fromJson(Map<String, dynamic> json) {
    return PendingVisit(
      landmarkId: (json['landmarkId'] as num).toInt(),
      landmarkTitle:
      json['landmarkTitle']?.toString() ?? 'Unknown Landmark',
      userLatitude: (json['userLatitude'] as num).toDouble(),
      userLongitude: (json['userLongitude'] as num).toDouble(),
      queuedAt: DateTime.parse(json['queuedAt'].toString()),
      jobId: json['jobId'] == null
          ? null
          : (json['jobId'] as num).toInt(),
    );
  }
}
