import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/api_service.dart';
import '../services/location_service.dart';

class AddLandmarkScreen extends StatefulWidget {
  const AddLandmarkScreen({super.key});

  @override
  State<AddLandmarkScreen> createState() => _AddLandmarkScreenState();
}

class _AddLandmarkScreenState extends State<AddLandmarkScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _latitudeController = TextEditingController();
  final _longitudeController = TextEditingController();

  final _imagePicker = ImagePicker();
  final _locationService = LocationService();
  final _apiService = ApiService();

  File? _selectedImage;
  bool _isGettingLocation = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isGettingLocation = true);

    try {
      final coordinates = await _locationService.getCoordinates();

      if (!mounted) return;

      _latitudeController.text =
          coordinates['latitude']!.toString();
      _longitudeController.text =
          coordinates['longitude']!.toString();

      _showMessage('Current GPS location added.');
    } catch (e) {
      _showMessage(
        e.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isGettingLocation = false);
      }
    }
  }

  Future<void> _pickImage() async {
    try {
      final pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );

      if (pickedFile == null || !mounted) return;

      final imageFile = File(pickedFile.path);
      final imageSize = await imageFile.length();

      if (imageSize > 2 * 1024 * 1024) {
        _showMessage(
          'Image size must not exceed 2 MB.',
          isError: true,
        );
        return;
      }

      setState(() {
        _selectedImage = imageFile;
      });
    } catch (e) {
      _showMessage(
        'Could not select image: $e',
        isError: true,
      );
    }
  }

  String? _validateLatitude(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Latitude is required.';
    }

    final latitude = double.tryParse(value.trim());

    if (latitude == null) {
      return 'Enter a valid number.';
    }

    if (latitude < -90 || latitude > 90) {
      return 'Latitude must be between -90 and 90.';
    }

    return null;
  }

  String? _validateLongitude(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Longitude is required.';
    }

    final longitude = double.tryParse(value.trim());

    if (longitude == null) {
      return 'Enter a valid number.';
    }

    if (longitude < -180 || longitude > 180) {
      return 'Longitude must be between -180 and 180.';
    }

    return null;
  }

  Future<void> _submitLandmark() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      final response = await _apiService.createLandmark(
        title: _titleController.text.trim(),
        latitude: double.parse(_latitudeController.text.trim()),
        longitude: double.parse(_longitudeController.text.trim()),
        imageFile: _selectedImage,
      );

      if (!mounted) return;

      _titleController.clear();
      _latitudeController.clear();
      _longitudeController.clear();

      setState(() {
        _selectedImage = null;
      });

      _showMessage(
        response['message']?.toString() ??
            'Landmark created successfully!',
      );
    } catch (e) {
      _showMessage(
        e.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Add a New Landmark',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Enter the landmark details and submit it.',
                style: TextStyle(
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 24),

              TextFormField(
                controller: _titleController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Landmark Title',
                  hintText: 'e.g. Lalbagh Fort',
                  prefixIcon: Icon(Icons.place),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Landmark title is required.';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 18),

              TextFormField(
                controller: _latitudeController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Latitude',
                  hintText: 'e.g. 23.8103',
                  prefixIcon: Icon(Icons.explore),
                  border: OutlineInputBorder(),
                ),
                validator: _validateLatitude,
              ),

              const SizedBox(height: 16),

              TextFormField(
                controller: _longitudeController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Longitude',
                  hintText: 'e.g. 90.4125',
                  prefixIcon: Icon(Icons.explore_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: _validateLongitude,
              ),

              const SizedBox(height: 12),

              OutlinedButton.icon(
                onPressed:
                _isGettingLocation ? null : _getCurrentLocation,
                icon: _isGettingLocation
                    ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                )
                    : const Icon(Icons.my_location),
                label: Text(
                  _isGettingLocation
                      ? 'Getting Location...'
                      : 'Use Current GPS Location',
                ),
              ),

              const SizedBox(height: 24),

              const Text(
                'Landmark Image',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),

              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  height: 180,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    border: Border.all(
                      color: Colors.grey.shade400,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _selectedImage != null
                      ? Image.file(
                    _selectedImage!,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  )
                      : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_photo_alternate_outlined,
                        size: 48,
                        color: Colors.grey.shade600,
                      ),
                      const SizedBox(height: 8),
                      const Text('Tap to select an image'),
                      const SizedBox(height: 4),
                      Text(
                        'Maximum size: 2 MB',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (_selectedImage != null) ...[
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () {
                    setState(() => _selectedImage = null);
                  },
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Remove Image'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red,
                  ),
                ),
              ],

              const SizedBox(height: 28),

              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _isSubmitting ? null : _submitLandmark,
                  icon: _isSubmitting
                      ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : const Icon(Icons.add_location_alt),
                  label: Text(
                    _isSubmitting
                        ? 'Submitting...'
                        : 'Create Landmark',
                  ),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
