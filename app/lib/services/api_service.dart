import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/landmark.dart';
import 'landmark_cache_service.dart';

class ApiService {
  static const String _baseUrl =
      'https://labs.anontech.info/cse489/exm3/api.php';

  static const String _studentKey = '21201796';

  final LandmarkCacheService _cacheService = LandmarkCacheService();

  Future<List<Landmark>> getLandmarks() async {
    final uri = Uri.parse(_baseUrl).replace(
      queryParameters: {
        'action': 'get_landmarks',
        'key': _studentKey,
      },
    );

    try {
      final response = await http
          .get(uri)
          .timeout(const Duration(seconds: 12));

      if (response.statusCode != 200) {
        throw Exception(
          'Failed to load landmarks. Status: ${response.statusCode}',
        );
      }

      final dynamic decodedData = jsonDecode(response.body);

      if (decodedData is! List) {
        throw Exception('Invalid API response format');
      }

      final landmarks = decodedData
          .whereType<Map>()
          .map(
            (json) => Landmark.fromJson(
          Map<String, dynamic>.from(json),
        ),
      )
          .toList();

      try {
        await _cacheService.saveLandmarks(landmarks);
      } catch (e) {
        print('LANDMARK CACHE SAVE ERROR: $e');
      }

      return landmarks;
    } catch (e) {
      print('ONLINE LANDMARK FETCH FAILED: $e');

      try {
        final cachedLandmarks =
        await _cacheService.getCachedLandmarks();

        if (cachedLandmarks.isNotEmpty) {
          return cachedLandmarks;
        }
      } catch (cacheError) {
        print('LANDMARK CACHE LOAD ERROR: $cacheError');
      }

      throw Exception(
        'Could not load landmarks. '
            'Please check your internet connection. Details: $e',
      );
    }
  }

  // Create a landmark using multipart/form-data.
  Future<Map<String, dynamic>> createLandmark({
    required String title,
    required double latitude,
    required double longitude,
    File? imageFile,
  }) async {
    if (imageFile != null) {
      final imageSize = await imageFile.length();

      if (imageSize > 2 * 1024 * 1024) {
        throw Exception('Image size must not exceed 2 MB.');
      }
    }

    final uri = Uri.parse(_baseUrl).replace(
      queryParameters: {
        'action': 'create_landmark',
        'key': _studentKey,
      },
    );

    try {
      final request = http.MultipartRequest('POST', uri);

      request.fields['title'] = title.trim();
      request.fields['lat'] = latitude.toString();
      request.fields['lon'] = longitude.toString();

      if (imageFile != null) {
        request.files.add(
          await http.MultipartFile.fromPath(
            'image',
            imageFile.path,
          ),
        );
      }

      final streamedResponse = await request
          .send()
          .timeout(const Duration(seconds: 30));

      final response =
      await http.Response.fromStream(streamedResponse);

      final dynamic decodedData = jsonDecode(response.body);

      if (response.statusCode == 200) {
        if (decodedData is Map<String, dynamic>) {
          try {
            await getLandmarks();
          } catch (e) {
            print('CACHE REFRESH AFTER CREATE FAILED: $e');
          }

          return decodedData;
        }

        throw Exception('Invalid create landmark response.');
      }

      final message = decodedData is Map
          ? decodedData['error'] ??
          decodedData['message'] ??
          'HTTP ${response.statusCode}'
          : 'HTTP ${response.statusCode}';

      throw Exception(message.toString());
    } catch (e) {
      throw Exception('Could not create landmark: $e');
    }
  }

  // Delete a landmark (soft delete).
  Future<Map<String, dynamic>> deleteLandmark({
    required int landmarkId,
  }) async {
    return _sendLandmarkAction(
      action: 'delete_landmark',
      landmarkId: landmarkId,
    );
  }

  // Restore a previously deleted landmark.
  Future<Map<String, dynamic>> restoreLandmark({
    required int landmarkId,
  }) async {
    return _sendLandmarkAction(
      action: 'restore_landmark',
      landmarkId: landmarkId,
    );
  }

  // Shared POST method for delete and restore.
  Future<Map<String, dynamic>> _sendLandmarkAction({
    required String action,
    required int landmarkId,
  }) async {
    final uri = Uri.parse(_baseUrl).replace(
      queryParameters: {
        'action': action,
        'key': _studentKey,
      },
    );

    try {
      final response = await http
          .post(
        uri,
        headers: {
          'Content-Type':
          'application/x-www-form-urlencoded',
        },
        body: {
          'id': landmarkId.toString(),
        },
      )
          .timeout(const Duration(seconds: 15));

      final dynamic decodedData = jsonDecode(response.body);

      if (response.statusCode == 200) {
        if (decodedData is! Map<String, dynamic>) {
          throw Exception('Invalid $action response format.');
        }

        // Refresh local cache after successful operation.
        try {
          await getLandmarks();
        } catch (e) {
          print('CACHE REFRESH AFTER $action FAILED: $e');
        }

        return decodedData;
      }

      final message = decodedData is Map
          ? decodedData['error'] ??
          decodedData['message'] ??
          'HTTP ${response.statusCode}'
          : 'HTTP ${response.statusCode}';

      throw Exception(message.toString());
    } catch (e) {
      throw Exception('Could not perform $action: $e');
    }
  }

  Future<Map<String, dynamic>> visitLandmark({
    required int landmarkId,
    required double userLatitude,
    required double userLongitude,
  }) async {
    final uri = Uri.parse(_baseUrl).replace(
      queryParameters: {
        'action': 'visit_landmark',
        'key': _studentKey,
      },
    );

    try {
      final response = await http
          .post(
        uri,
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'landmark_id': landmarkId,
          'user_lat': userLatitude,
          'user_lon': userLongitude,
        }),
      )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final dynamic data = jsonDecode(response.body);

        if (data is! Map<String, dynamic>) {
          throw Exception('Invalid visit response format');
        }

        if (data['job_id'] == null) {
          throw Exception(
            data['message'] ?? 'Visit request was not accepted.',
          );
        }

        return data;
      } else {
        throw Exception(
          'Visit request failed. Status: ${response.statusCode}',
        );
      }
    } catch (e) {
      throw Exception('Could not submit visit: $e');
    }
  }

  Future<Map<String, dynamic>> getJobStatus({
    required int jobId,
  }) async {
    final uri = Uri.parse(_baseUrl).replace(
      queryParameters: {
        'action': 'get_job_status',
        'key': _studentKey,
        'job_id': jobId.toString(),
      },
    );

    try {
      final response = await http
          .get(uri)
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final dynamic data = jsonDecode(response.body);

        if (data is! Map<String, dynamic>) {
          throw Exception('Invalid job status response');
        }

        return data;
      } else {
        throw Exception(
          'Job status request failed. Status: ${response.statusCode}',
        );
      }
    } catch (e) {
      throw Exception('Could not check job status: $e');
    }
  }
}
