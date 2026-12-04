import '../models/pending_visit.dart';
import '../models/visit_activity.dart';
import 'activity_service.dart';
import 'api_service.dart';
import 'offline_queue_service.dart';

class BackgroundSyncService {
  final ApiService _apiService = ApiService();
  final OfflineQueueService _queueService = OfflineQueueService();
  final ActivityService _activityService = ActivityService();

  Future<bool> syncPendingVisits() async {
    try {
      final pendingVisits =
      await _queueService.getPendingVisits();

      if (pendingVisits.isEmpty) {
        print('BACKGROUND SYNC: No pending visits.');
        return true;
      }

      bool allCompleted = true;

      for (final visit in pendingVisits) {
        try {
          await _processVisit(visit);
        } catch (e) {
          print(
            'BACKGROUND SYNC FAILED '
                'for ${visit.landmarkTitle}: $e',
          );

          allCompleted = false;
        }
      }

      return allCompleted;
    } catch (e) {
      print('BACKGROUND SYNC ERROR: $e');
      return false;
    }
  }

  Future<void> _processVisit(PendingVisit visit) async {
    int? jobId = visit.jobId;

    // Submit the visit only if it has not been submitted before.
    if (jobId == null) {
      final response = await _apiService.visitLandmark(
        landmarkId: visit.landmarkId,
        userLatitude: visit.userLatitude,
        userLongitude: visit.userLongitude,
      );

      final dynamic receivedJobId = response['job_id'];

      if (receivedJobId == null) {
        throw Exception('API did not return a job ID.');
      }

      jobId = (receivedJobId as num).toInt();

      // Save job ID immediately to prevent duplicate submissions.
      await _queueService.updatePendingVisitJobId(
        visit,
        jobId,
      );

      print(
        'BACKGROUND SYNC: Job $jobId submitted '
            'for ${visit.landmarkTitle}.',
      );
    }

    // Check the job status.
    final statusResponse =
    await _apiService.getJobStatus(jobId: jobId);

    final status =
    statusResponse['status']?.toString().toLowerCase();

    if (status == 'done') {
      final dynamic receivedDistance =
      statusResponse['distance'];

      if (receivedDistance == null) {
        throw Exception(
          'Completed job did not return a distance.',
        );
      }

      final distance = (receivedDistance as num).toDouble();

      // Save the completed visit to activity history.
      await _activityService.addActivity(
        VisitActivity(
          jobId: jobId,
          landmarkId: visit.landmarkId,
          landmarkTitle: visit.landmarkTitle,
          visitTime: visit.queuedAt,
          distance: distance,
        ),
      );

      // Remove the visit only after successful processing.
      await _queueService.removePendingVisit(visit);

      print(
        'BACKGROUND SYNC: ${visit.landmarkTitle} completed. '
            'Distance: $distance meters.',
      );

      return;
    }

    // Pending or unknown status: keep it in the queue.
    throw Exception(
      'Job $jobId is not completed yet. Status: $status',
    );
  }
}
