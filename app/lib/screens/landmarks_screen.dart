import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/landmark.dart';
import '../services/api_service.dart';
import '../widgets/landmark_card.dart';
import 'landmark_details_screen.dart';

class LandmarksScreen extends StatefulWidget {
  const LandmarksScreen({super.key});

  @override
  State<LandmarksScreen> createState() => _LandmarksScreenState();
}

class _LandmarksScreenState extends State<LandmarksScreen> {
  final ApiService _apiService = ApiService();

  late Future<List<Landmark>> _landmarksFuture;

  final List<Landmark> _recentlyDeleted = [];

  static const String _deletedStorageKey = 'recently_deleted_landmarks';

  bool _deletedStorageLoaded = false;
  double? _minimumScore;
  bool _highestScoreFirst = true;
  final Set<int> _processingIds = {};

  @override
  void initState() {
    super.initState();
    _loadLandmarks();
    _loadRecentlyDeleted();
  }

  void _loadLandmarks() {
    _landmarksFuture = _apiService.getLandmarks();
  }

  // Load deleted landmarks from local storage.
  Future<void> _loadRecentlyDeleted() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedData = prefs.getString(_deletedStorageKey);

      if (savedData != null) {
        final decodedData = jsonDecode(savedData) as List<dynamic>;

        final loadedLandmarks = decodedData.map((item) {
          return Landmark.fromJson(
            Map<String, dynamic>.from(item as Map),
          );
        }).toList();

        _recentlyDeleted
          ..clear()
          ..addAll(loadedLandmarks);
      }
    } catch (e) {
      debugPrint('Recently Deleted loading failed: $e');
    }

    if (mounted) {
      setState(() {
        _deletedStorageLoaded = true;
      });
    }
  }

  // Save deleted landmarks to local storage.
  Future<void> _saveRecentlyDeleted() async {
    final prefs = await SharedPreferences.getInstance();

    final data = _recentlyDeleted.map((landmark) {
      return {
        'id': landmark.id,
        'title': landmark.title,
        'lat': landmark.latitude,
        'lon': landmark.longitude,
        'image': landmark.image,
        'is_active': 0,
        'visit_count': landmark.visitCount,
        'avg_distance': landmark.averageDistance,
        'score': landmark.score,
      };
    }).toList();

    await prefs.setString(
      _deletedStorageKey,
      jsonEncode(data),
    );
  }

  Future<void> _refreshLandmarks() async {
    setState(() {
      _loadLandmarks();
    });

    await _landmarksFuture;
  }

  Future<bool> _confirmAction({
    required String title,
    required String message,
    required String confirmText,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(confirmText),
          ),
        ],
      ),
    );

    return result ?? false;
  }

  Future<void> _deleteLandmark(Landmark landmark) async {
    final confirmed = await _confirmAction(
      title: 'Delete Landmark?',
      message:
      'Are you sure you want to delete "${landmark.title}"? '
          'You can restore it from the Recently Deleted section.',
      confirmText: 'Delete',
    );

    if (!confirmed || !mounted) return;

    setState(() {
      _processingIds.add(landmark.id);
    });

    try {
      final response = await _apiService.deleteLandmark(
        landmarkId: landmark.id,
      );

      if (!mounted) return;

      setState(() {
        _recentlyDeleted.removeWhere(
              (item) => item.id == landmark.id,
        );

        _recentlyDeleted.insert(0, landmark);

        _processingIds.remove(landmark.id);
        _loadLandmarks();
      });

      await _saveRecentlyDeleted();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            response['message']?.toString() ??
                'Landmark deleted successfully.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _processingIds.remove(landmark.id);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Delete failed: ${e.toString().replaceFirst('Exception: ', '')}',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _restoreLandmark(Landmark landmark) async {
    final confirmed = await _confirmAction(
      title: 'Restore Landmark?',
      message: 'Restore "${landmark.title}" to the active landmarks list?',
      confirmText: 'Restore',
    );

    if (!confirmed || !mounted) return;

    setState(() {
      _processingIds.add(landmark.id);
    });

    try {
      final response = await _apiService.restoreLandmark(
        landmarkId: landmark.id,
      );

      if (!mounted) return;

      setState(() {
        _recentlyDeleted.removeWhere(
              (item) => item.id == landmark.id,
        );

        _processingIds.remove(landmark.id);
        _loadLandmarks();
      });

      await _saveRecentlyDeleted();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            response['message']?.toString() ??
                'Landmark restored successfully.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _processingIds.remove(landmark.id);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Restore failed: ${e.toString().replaceFirst('Exception: ', '')}',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Wait until locally deleted landmarks have loaded.
    if (!_deletedStorageLoaded) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    return FutureBuilder<List<Landmark>>(
      future: _landmarksFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 45,
                  color: Colors.red,
                ),
                const SizedBox(height: 10),
                Text('Error: ${snapshot.error}'),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () {
                    setState(_loadLandmarks);
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        final allLandmarks = snapshot.data ?? [];

        if (allLandmarks.isEmpty && _recentlyDeleted.isEmpty) {
          return const Center(
            child: Text('No landmarks available from API.'),
          );
        }

        final scores = allLandmarks
            .map((landmark) => landmark.score)
            .toList();

        final lowestScore =
        scores.isEmpty ? 0.0 : scores.reduce(math.min);

        final highestScore =
        scores.isEmpty ? 1.0 : scores.reduce(math.max);

        final sliderMax = highestScore > lowestScore
            ? highestScore
            : lowestScore + 1;

        final selectedMinimum = (_minimumScore ?? lowestScore)
            .clamp(lowestScore, sliderMax)
            .toDouble();

        final filteredLandmarks = allLandmarks
            .where((landmark) => landmark.score >= selectedMinimum)
            .toList();

        filteredLandmarks.sort((a, b) {
          return _highestScoreFirst
              ? b.score.compareTo(a.score)
              : a.score.compareTo(b.score);
        });

        return Column(
          children: [
            if (allLandmarks.isNotEmpty)
              _buildFilterSection(
                lowestScore: lowestScore,
                highestScore: sliderMax,
                selectedMinimum: selectedMinimum,
                totalCount: allLandmarks.length,
                filteredCount: filteredLandmarks.length,
              ),

            if (_recentlyDeleted.isNotEmpty)
              _buildRecentlyDeletedSection(),

            Expanded(
              child: RefreshIndicator(
                onRefresh: _refreshLandmarks,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 16),
                  children: [
                    if (filteredLandmarks.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(30),
                        child: Center(
                          child: Text('No landmarks found.'),
                        ),
                      ),

                    ...filteredLandmarks.map((landmark) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: LandmarkCard(
                              landmark: landmark,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        LandmarkDetailsScreen(
                                          landmark: landmark,
                                        ),
                                  ),
                                );
                              },
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: _processingIds.contains(landmark.id)
                                ? const SizedBox(
                              width: 40,
                              height: 40,
                              child: Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            )
                                : IconButton(
                              tooltip: 'Delete landmark',
                              onPressed: () =>
                                  _deleteLandmark(landmark),
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                              ),
                            ),
                          ),
                        ],
                      );
                    }),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildRecentlyDeletedSection() {
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      color: Colors.orange.shade50,
      child: ExpansionTile(
        key: ValueKey(_recentlyDeleted.length),
        initiallyExpanded: true,
        leading: const Icon(
          Icons.delete_sweep_outlined,
          color: Colors.deepOrange,
        ),
        title: const Text(
          'Recently Deleted',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text('${_recentlyDeleted.length} landmark(s)'),
        children: _recentlyDeleted.map((landmark) {
          return ListTile(
            title: Text(landmark.title),
            subtitle: const Text('Deleted landmark'),
            trailing: _processingIds.contains(landmark.id)
                ? const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
              ),
            )
                : TextButton.icon(
              onPressed: () => _restoreLandmark(landmark),
              icon: const Icon(Icons.restore),
              label: const Text('Restore'),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildFilterSection({
    required double lowestScore,
    required double highestScore,
    required double selectedMinimum,
    required int totalCount,
    required int filteredCount,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Filter by minimum score',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              Text(
                selectedMinimum.toStringAsFixed(2),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.teal,
                ),
              ),
            ],
          ),
          Slider(
            value: selectedMinimum,
            min: lowestScore,
            max: highestScore,
            divisions: 100,
            label: selectedMinimum.toStringAsFixed(2),
            onChanged: (value) {
              setState(() {
                _minimumScore = value;
              });
            },
          ),
          Text(
            'Showing $filteredCount of $totalCount landmarks',
            style: const TextStyle(
              fontSize: 12,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Sort by score:',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              DropdownButton<bool>(
                value: _highestScoreFirst,
                items: const [
                  DropdownMenuItem(
                    value: true,
                    child: Text('Highest first'),
                  ),
                  DropdownMenuItem(
                    value: false,
                    child: Text('Lowest first'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _highestScoreFirst = value;
                    });
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
