import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/pending_visit.dart';

class OfflineQueueService {
  static const String _storageKey = 'pending_visit_queue';

  // Get all pending visits from local storage.
  Future<List<PendingVisit>> getPendingVisits() async {
    final prefs = await SharedPreferences.getInstance();
    final savedData = prefs.getString(_storageKey);

    if (savedData == null || savedData.isEmpty) {
      return [];
    }

    try {
      final List<dynamic> decodedData = jsonDecode(savedData);

      return decodedData
          .map(
            (item) => PendingVisit.fromJson(
          Map<String, dynamic>.from(item),
        ),
      )
          .toList();
    } catch (e) {
      throw Exception('Could not load offline queue: $e');
    }
  }

  // Add a new offline visit to the queue.
  Future<void> addPendingVisit(PendingVisit visit) async {
    final visits = await getPendingVisits();

    visits.add(visit);

    await _saveVisits(visits);
  }

  // Save the API job ID after an offline visit is submitted.
  Future<void> updatePendingVisitJobId(
      PendingVisit visit,
      int jobId,
      ) async {
    final visits = await getPendingVisits();

    final index = visits.indexWhere(
          (item) =>
      item.landmarkId == visit.landmarkId &&
          item.queuedAt.isAtSameMomentAs(visit.queuedAt),
    );

    if (index == -1) {
      return;
    }

    visits[index] = visits[index].copyWith(jobId: jobId);

    await _saveVisits(visits);
  }

  // Remove a visit after successful background processing.
  Future<void> removePendingVisit(PendingVisit visit) async {
    final visits = await getPendingVisits();

    visits.removeWhere(
          (item) =>
      item.landmarkId == visit.landmarkId &&
          item.queuedAt.isAtSameMomentAs(visit.queuedAt),
    );

    await _saveVisits(visits);
  }

  // Save the updated queue.
  Future<void> _saveVisits(List<PendingVisit> visits) async {
    final prefs = await SharedPreferences.getInstance();

    final encodedData = jsonEncode(
      visits.map((visit) => visit.toJson()).toList(),
    );

    await prefs.setString(_storageKey, encodedData);
  }

  // Get the number of pending visits.
  Future<int> getPendingCount() async {
    final visits = await getPendingVisits();

    return visits.length;
  }

  // Clear the entire queue.
  Future<void> clearQueue() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(_storageKey);
  }
}
