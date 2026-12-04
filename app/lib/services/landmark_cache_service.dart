import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/landmark.dart';

class LandmarkCacheService {
  static const String _cacheKey = 'cached_landmarks';

  Future<void> saveLandmarks(List<Landmark> landmarks) async {
    final prefs = await SharedPreferences.getInstance();

    final data = landmarks.map((landmark) {
      return {
        'id': landmark.id,
        'title': landmark.title,
        'lat': landmark.latitude,
        'lon': landmark.longitude,
        'image': landmark.image,
        'is_active': landmark.isActive ? 1 : 0,
        'visit_count': landmark.visitCount,
        'avg_distance': landmark.averageDistance,
        'score': landmark.score,
      };
    }).toList();

    await prefs.setString(_cacheKey, jsonEncode(data));
  }

  Future<List<Landmark>> getCachedLandmarks() async {
    final prefs = await SharedPreferences.getInstance();

    final savedData = prefs.getString(_cacheKey);

    if (savedData == null || savedData.isEmpty) {
      return [];
    }

    try {
      final List<dynamic> decodedData = jsonDecode(savedData);

      return decodedData
          .map(
            (item) => Landmark.fromJson(
          Map<String, dynamic>.from(item),
        ),
      )
          .toList();
    } catch (e) {
      throw Exception('Could not load cached landmarks: $e');
    }
  }

  Future<void> clearCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cacheKey);
  }
}
