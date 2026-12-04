import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

import '../models/landmark.dart';
import '../models/visit_activity.dart';
import '../models/pending_visit.dart';
import '../services/api_service.dart';
import '../services/activity_service.dart';
import '../services/offline_queue_service.dart';
import '../services/location_service.dart';
import '../services/background_sync_scheduler.dart';

class LandmarkDetailsScreen extends StatefulWidget {
  final Landmark landmark;

  const LandmarkDetailsScreen({
    super.key,
    required this.landmark,
  });

  @override
  State<LandmarkDetailsScreen> createState() =>
      _LandmarkDetailsScreenState();
}

class _LandmarkDetailsScreenState
    extends State<LandmarkDetailsScreen> {
  final ApiService _apiService = ApiService();
  final LocationService _locationService = LocationService();
  final ActivityService _activityService = ActivityService();
  final OfflineQueueService _offlineQueueService =
  OfflineQueueService();

  late Landmark _currentLandmark;

  bool _isVisiting = false;
  bool _isCheckingStatus = false;
  bool _isRefreshingData = false;

  String? _message;
  String? _jobStatus;
  String? _distance;

  @override
  void initState() {
    super.initState();
    _currentLandmark = widget.landmark;
  }

  Future<void> _visitLandmark() async {
    setState(() {
      _isVisiting = true;
      _isCheckingStatus = false;
      _message = null;
      _jobStatus = null;
      _distance = null;
    });

    try {
      // Get current GPS location.
      final position =
      await _locationService.getCurrentLocation();

      debugPrint(
        'USER GPS: ${position.latitude}, ${position.longitude}',
      );

      // Check network connectivity.
      final connectivityResults =
      await Connectivity().checkConnectivity();

      final isOffline = connectivityResults.every(
            (result) => result == ConnectivityResult.none,
      );

      // Save request locally if device has no network.
      if (isOffline) {
        await _saveOfflineVisit(
          position.latitude,
          position.longitude,
        );
        return;
      }

      // Submit visit request to API.
      Map<String, dynamic> result;

      try {
        result = await _apiService.visitLandmark(
          landmarkId: _currentLandmark.id,
          userLatitude: position.latitude,
          userLongitude: position.longitude,
        );
      } catch (e) {
        if (_isNetworkError(e)) {
          await _saveOfflineVisit(
            position.latitude,
            position.longitude,
          );
          return;
        }

        rethrow;
      }

      final jobId = int.tryParse(result['job_id'].toString());

      if (jobId == null) {
        throw Exception('Invalid Job ID received from API.');
      }

      if (!mounted) return;

      setState(() {
        _jobStatus =
            result['status']?.toString() ?? 'pending';
        _message =
        'Visit request submitted successfully!\nJob ID: $jobId';
        _isCheckingStatus = true;
      });

      await _pollJobStatus(jobId);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _message = 'Visit failed: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isVisiting = false;
          _isCheckingStatus = false;
        });
      }
    }
  }

  bool _isNetworkError(Object error) {
    final message = error.toString().toLowerCase();

    return message.contains('socketexception') ||
        message.contains('failed host lookup') ||
        message.contains('connection refused') ||
        message.contains('connection reset') ||
        message.contains('network is unreachable') ||
        message.contains('timed out') ||
        message.contains('handshakeexception');
  }

  Future<void> _saveOfflineVisit(
      double latitude,
      double longitude,
      ) async {
    // Save visit in local queue first.
    await _offlineQueueService.addPendingVisit(
      PendingVisit(
        landmarkId: _currentLandmark.id,
        landmarkTitle: _currentLandmark.title,
        userLatitude: latitude,
        userLongitude: longitude,
        queuedAt: DateTime.now(),
      ),
    );

    // Schedule background sync when internet becomes available.
    try {
      await BackgroundSyncScheduler().scheduleSync();
      debugPrint('BACKGROUND SYNC: Task scheduled.');
    } catch (e) {
      debugPrint('BACKGROUND SYNC SCHEDULING ERROR: $e');
    }

    if (!mounted) return;

    final count = await _offlineQueueService.getPendingCount();

    if (!mounted) return;

    setState(() {
      _message =
      'No internet connection. Visit saved for later sync.\n'
          'Pending visits: $count';
      _jobStatus = 'Queued Offline';
    });
  }

  Future<void> _pollJobStatus(int jobId) async {
    const int maxAttempts = 20;
    const Duration pollingInterval = Duration(seconds: 3);

    for (int attempt = 1; attempt <= maxAttempts; attempt++) {
      await Future.delayed(pollingInterval);

      if (!mounted) return;

      try {
        final result =
        await _apiService.getJobStatus(jobId: jobId);

        final status =
            result['status']?.toString().toLowerCase() ??
                'unknown';

        debugPrint('JOB STATUS RESPONSE: $result');

        if (!mounted) return;

        setState(() {
          _jobStatus = status;
        });

        if ([
          'done',
          'completed',
          'success',
          'successful',
        ].contains(status)) {
          final distanceValue = result['distance'];
          final distanceMeters =
          double.tryParse(distanceValue.toString());

          if (!mounted) return;

          setState(() {
            _distance = distanceMeters == null
                ? 'Not provided'
                : _formatDistance(distanceMeters);
            _message = 'Visit completed successfully!';
          });

          if (distanceMeters != null) {
            try {
              await _activityService.addActivity(
                VisitActivity(
                  jobId: jobId,
                  landmarkId: _currentLandmark.id,
                  landmarkTitle: _currentLandmark.title,
                  visitTime: DateTime.now(),
                  distance: distanceMeters,
                ),
              );

              if (!mounted) return;

              setState(() {
                _message =
                'Visit completed successfully! '
                    'Saved to Activity History.';
              });
            } catch (e) {
              debugPrint('ACTIVITY SAVE ERROR: $e');
            }
          }

          await _refreshLandmarkData();
          return;
        }

        if (status == 'failed' || status == 'error') {
          setState(() {
            _message =
            'Visit processing failed: '
                '${result['message'] ?? 'Unknown error'}';
          });
          return;
        }

        if (status != 'pending' &&
            status != 'processing' &&
            status != 'running') {
          setState(() {
            _message = 'Unexpected server response: $result';
          });
          return;
        }
      } catch (e) {
        if (!mounted) return;

        setState(() {
          _message =
          'Status check attempt $attempt failed. Retrying...';
        });
      }
    }

    if (!mounted) return;

    setState(() {
      _message =
      'Job is still processing. Please check again later.';
    });
  }

  Future<void> _refreshLandmarkData() async {
    if (!mounted) return;

    setState(() {
      _isRefreshingData = true;
    });

    try {
      final landmarks = await _apiService.getLandmarks();

      final updatedLandmark = landmarks.firstWhere(
            (landmark) => landmark.id == _currentLandmark.id,
      );

      if (!mounted) return;

      setState(() {
        _currentLandmark = updatedLandmark;
      });
    } catch (e) {
      debugPrint('LANDMARK REFRESH ERROR: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isRefreshingData = false;
        });
      }
    }
  }

  String _formatDistance(double distance) {
    if (distance >= 1000) {
      return '${(distance / 1000).toStringAsFixed(2)} km';
    }

    return '${distance.toStringAsFixed(2)} m';
  }

  @override
  Widget build(BuildContext context) {
    final landmark = _currentLandmark;

    final imageUrl = landmark.image.isNotEmpty
        ? 'https://labs.anontech.info/cse489/exm3/${landmark.image}'
        : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Landmark Details'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                width: double.infinity,
                height: 230,
                child: imageUrl != null
                    ? CachedNetworkImage(
                  imageUrl: imageUrl,
                  fit: BoxFit.cover,
                  placeholder: (context, url) =>
                      _imagePlaceholder(),
                  errorWidget: (context, url, error) =>
                      _imagePlaceholder(),
                )
                    : _imagePlaceholder(),
              ),
            ),

            const SizedBox(height: 20),

            Text(
              landmark.title,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 16),

            _infoRow(
              Icons.star,
              'Score',
              landmark.score.toStringAsFixed(2),
            ),

            _infoRow(
              Icons.visibility,
              'Total Visits',
              landmark.visitCount.toString(),
            ),

            _infoRow(
              Icons.location_on,
              'Latitude',
              landmark.latitude.toString(),
            ),

            _infoRow(
              Icons.location_on,
              'Longitude',
              landmark.longitude.toString(),
            ),

            if (_isRefreshingData) ...[
              const SizedBox(height: 8),
              const Row(
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  ),
                  SizedBox(width: 10),
                  Text('Refreshing landmark data...'),
                ],
              ),
            ],

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isVisiting ? null : _visitLandmark,
                icon: _isVisiting
                    ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                )
                    : const Icon(Icons.check_circle_outline),
                label: Text(
                  _isVisiting
                      ? 'Processing Visit...'
                      : 'Visit Landmark',
                ),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
              ),
            ),

            if (_message != null) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.teal.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _message!,
                      style: const TextStyle(
                        fontWeight: FontWeight.w500,
                      ),
                    ),

                    if (_jobStatus != null) ...[
                      const SizedBox(height: 10),
                      Text('Job Status: $_jobStatus'),
                    ],

                    if (_isCheckingStatus) ...[
                      const SizedBox(height: 12),
                      const Row(
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text('Checking job status...'),
                          ),
                        ],
                      ),
                    ],

                    if (_distance != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        'Distance: $_distance',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _infoRow(
      IconData icon,
      String label,
      String value,
      ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Icon(icon, color: Colors.teal),
          const SizedBox(width: 12),
          Text(
            '$label: ',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      color: Colors.grey.shade200,
      child: const Center(
        child: Icon(
          Icons.image_not_supported,
          size: 50,
        ),
      ),
    );
  }
}
