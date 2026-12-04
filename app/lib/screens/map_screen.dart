import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/landmark.dart';
import '../services/api_service.dart';
import '../widgets/landmark_card.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final ApiService _apiService = ApiService();

  late Future<List<Landmark>> _landmarksFuture;

  @override
  void initState() {
    super.initState();
    _loadLandmarks();
  }

  void _loadLandmarks() {
    _landmarksFuture = _apiService.getLandmarks();
  }

  Future<void> _refreshLandmarks() async {
    setState(_loadLandmarks);
    await _landmarksFuture;
  }

  Color _getMarkerColor(
      double score,
      double minScore,
      double maxScore,
      ) {
    if (maxScore == minScore) {
      return Colors.orange;
    }

    final normalizedScore =
        (score - minScore) / (maxScore - minScore);

    if (normalizedScore >= 0.67) {
      return Colors.green;
    } else if (normalizedScore >= 0.33) {
      return Colors.orange;
    } else {
      return Colors.red;
    }
  }

  void _showLandmarkDetails(Landmark landmark) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 12),
            child: LandmarkCard(landmark: landmark),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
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
                const SizedBox(height: 12),
                const Text('Could not load map data.'),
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

        // Keep active landmarks with valid coordinates.
        final landmarks = allLandmarks.where((landmark) {
          return landmark.isActive &&
              landmark.latitude >= -90 &&
              landmark.latitude <= 90 &&
              landmark.longitude >= -180 &&
              landmark.longitude <= 180;
        }).toList();

        if (landmarks.isEmpty) {
          return const Center(
            child: Text('No valid landmarks available.'),
          );
        }

        final scores = landmarks.map((e) => e.score).toList();
        final minScore = scores.reduce((a, b) => a < b ? a : b);
        final maxScore = scores.reduce((a, b) => a > b ? a : b);

        final markers = landmarks.map((landmark) {
          final markerColor = _getMarkerColor(
            landmark.score,
            minScore,
            maxScore,
          );

          return Marker(
            point: LatLng(
              landmark.latitude,
              landmark.longitude,
            ),
            width: 45,
            height: 45,
            child: GestureDetector(
              onTap: () => _showLandmarkDetails(landmark),
              child: Icon(
                Icons.location_on,
                color: markerColor,
                size: 40,
              ),
            ),
          );
        }).toList();

        return Stack(
          children: [
            FlutterMap(
              options: const MapOptions(
                initialCenter: LatLng(23.6850, 90.3563),
                initialZoom: 5.5,
                minZoom: 2,
                maxZoom: 18,
              ),
              children: [
                TileLayer(
                  urlTemplate:
                  'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName:
                  'com.raihan.cse489.smart_landmarks',
                ),
                MarkerLayer(
                  markers: markers,
                ),
                RichAttributionWidget(
                  attributions: [
                    TextSourceAttribution(
                      'OpenStreetMap contributors',
                    ),
                  ],
                ),
              ],
            ),

            Positioned(
              top: 12,
              right: 12,
              child: FloatingActionButton.small(
                heroTag: 'refreshMap',
                onPressed: _refreshLandmarks,
                child: const Icon(Icons.refresh),
              ),
            ),

            Positioned(
              bottom: 16,
              left: 12,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Landmark Score',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      _legendItem(Colors.green, 'High'),
                      _legendItem(Colors.orange, 'Medium'),
                      _legendItem(Colors.red, 'Low'),
                      const SizedBox(height: 4),
                      Text(
                        '${landmarks.length} landmarks',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _legendItem(Color color, String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(Icons.circle, color: color, size: 12),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}
