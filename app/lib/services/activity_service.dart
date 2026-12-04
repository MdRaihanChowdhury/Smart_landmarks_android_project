import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/visit_activity.dart';

class ActivityService {
  static const String _storageKey = 'visit_activity_history';

  Future<List<VisitActivity>> getActivities() async {
    final prefs = await SharedPreferences.getInstance();

    final savedData = prefs.getString(_storageKey);

    if (savedData == null || savedData.isEmpty) {
      return [];
    }

    try {
      final List<dynamic> decodedData = jsonDecode(savedData);

      return decodedData
          .map(
            (item) => VisitActivity.fromJson(
          Map<String, dynamic>.from(item),
        ),
      )
          .toList()
        ..sort(
              (a, b) => b.visitTime.compareTo(a.visitTime),
        );
    } catch (e) {
      throw Exception('Could not load activity history: $e');
    }
  }

  Future<void> addActivity(VisitActivity activity) async {
    final activities = await getActivities();

    // Prevent duplicate entries for the same job.
    if (activities.any((item) => item.jobId == activity.jobId)) {
      return;
    }

    activities.insert(0, activity);

    final prefs = await SharedPreferences.getInstance();

    final encodedData = jsonEncode(
      activities.map((item) => item.toJson()).toList(),
    );

    await prefs.setString(_storageKey, encodedData);
  }

  Future<void> clearActivities() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
  }
}
