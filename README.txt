# SMART GEO-TAGGED LANDMARKS
## CSE489 - Android App Development

**Developer:** Md. Raihan Chowdhury  
**Student ID:** 21201796  
**Platform:** Android  
**Framework:** Flutter  
**Language:** Dart  

---

# 1. PROJECT OVERVIEW

Smart Geo-Tagged Landmarks is a location-based Android application developed using Flutter for the CSE489 Android App Development course.

The application allows users to explore geo-tagged landmarks through an interactive map and a landmark list. Users can view landmark details, visit locations using their current GPS position, track visit activities, and manage landmarks.

The application communicates with a provided REST API to retrieve and manage landmark information. It also supports offline visit queuing and background synchronization so that visits can be submitted when an internet connection becomes available again.

The main objective is to provide an interactive landmark exploration experience with GPS-based visit tracking, activity history, and offline support.

---

# 2. FEATURES IMPLEMENTED

## 2.1 Interactive Map
- Displays landmarks using an interactive map.
- Uses OpenStreetMap tiles through the Flutter Map package.
- Initially centers the map on Bangladesh.
- Displays valid landmark coordinates as map markers.
- Uses different marker colors based on landmark scores.
- Allows users to tap markers to view landmark information.
- Provides a map refresh option.

## 2.2 Landmark List
- Retrieves active landmarks from the REST API.
- Displays landmark titles, images, and scores.
- Supports sorting landmarks by score.
- Includes a minimum score filter.
- Uses cached images to improve image loading and offline availability.

## 2.3 Landmark Details and Visit Tracking
- Displays detailed landmark information.
- Retrieves the user's current GPS coordinates.
- Submits visit requests to the API.
- Handles asynchronous visit jobs using job IDs.
- Retrieves job status and visit distance.
- Saves completed visits in local activity history.

## 2.4 Add Landmark
- Allows users to add new landmarks.
- Accepts a landmark title.
- Supports latitude and longitude input.
- Provides automatic GPS coordinate filling.
- Allows users to select an image from the device gallery.
- Checks the selected image size against the 2 MB limit.
- Submits landmark information to the API.

## 2.5 Delete and Restore Landmarks
- Allows users to delete landmarks through the API.
- Displays deleted landmarks in a Recently Deleted section.
- Supports restoring deleted landmarks.
- Persists the Recently Deleted list locally using SharedPreferences.

## 2.6 Activity History
- Records completed landmark visits.
- Displays landmark name, visit time, and visit distance.
- Stores activity history locally.
- Prevents duplicate activity entries for the same completed job ID.

## 2.7 Offline Support
- Caches landmark information locally.
- Uses cached landmark data when network requests fail.
- Saves offline visit requests in a local queue.
- Retains queued visits when the application is closed.
- Uses WorkManager for network-constrained background synchronization.
- Retries pending synchronization work using backoff.

---

# 3. API USAGE

The application uses the provided REST API.

**Base URL:**
https://labs.anontech.info/cse489/exm3/api.php

**Student API Key:**
21201796

The student key is included as a query parameter in API requests.

## 3.1 Get Landmarks

**Method:** GET

**Endpoint:**
?action=get_landmarks&key=21201796

Retrieves active landmarks, including their titles, coordinates, images, visit counts, average distances, and scores.

## 3.2 Visit Landmark

**Method:** POST

**Endpoint:**
?action=visit_landmark&key=21201796

Submits a visit request with:
- landmark_id
- user_lat
- user_lon

The API returns a job ID and pending status for asynchronous processing.

## 3.3 Get Job Status

**Method:** GET

**Endpoint:**
?action=get_job_status&key=21201796&job_id=JOB_ID

Checks the processing status of a visit request. When processing is complete, the API returns the calculated visit distance.

## 3.4 Create Landmark

**Method:** POST

**Endpoint:**
?action=create_landmark&key=21201796

Uses multipart/form-data to submit:
- title
- lat
- lon
- image (optional)

## 3.5 Delete Landmark

**Method:** POST

**Endpoint:**
?action=delete_landmark&key=21201796

Uses application/x-www-form-urlencoded with the landmark ID.

## 3.6 Restore Landmark

**Method:** POST

**Endpoint:**
?action=restore_landmark&key=21201796

Uses application/x-www-form-urlencoded with the landmark ID.

---

# 4. OFFLINE STRATEGY

The application uses local storage and background synchronization to handle temporary internet connectivity problems.

## 4.1 Landmark Data Caching

SharedPreferences is used to store previously fetched landmark data in JSON format.

When an API request fails, the application can load the cached landmark data instead of showing an empty screen.

## 4.2 Offline Visit Queue

When a user attempts to visit a landmark without an internet connection:
1. The application retrieves the user's GPS coordinates.
2. The visit information is saved locally.
3. The visit is added to the pending queue.
4. The user receives an offline queue status.

The pending visit information includes the landmark ID, landmark title, user coordinates, queued time, and job ID when available.

## 4.3 Background Synchronization

WorkManager is used to schedule background synchronization tasks with a network-connected constraint.

When connectivity becomes available:
1. The application processes pending visits.
2. It submits visits that do not yet have a job ID.
3. It stores the returned job ID.
4. It checks the job processing status.
5. Completed visits are added to activity history.
6. Successfully completed queue entries are removed.

Pending work can be retried using WorkManager's backoff mechanism.

## 4.4 Local Data Persistence

SharedPreferences is used for:
- Landmark cache
- Offline visit queue
- Visit activity history
- Recently Deleted landmark records

**Offline limitation: Previously loaded OpenStreetMap tiles may remain visible when available in the local cache. However, new map areas or tiles that have not been cached require an internet connection. Landmark information and cached images remain available locally when possible.

---

# 5. ARCHITECTURE USED

The application follows a modular, service-based Flutter architecture.

The codebase is organized into models, screens, services, and reusable widgets.

## 5.1 Project Structure

app/
|
|-- android/
|
|-- assets/
|
|-- lib/
|   |
|   |-- main.dart
|   |
|   |-- models/
|   |   |-- landmark.dart
|   |   |-- pending_visit.dart
|   |   |-- visit_activity.dart
|   |
|   |-- screens/
|   |   |-- home_screen.dart
|   |   |-- map_screen.dart
|   |   |-- landmarks_screen.dart
|   |   |-- activity_screen.dart
|   |   |-- add_landmark_screen.dart
|   |   |-- landmark_details_screen.dart
|   |
|   |-- services/
|   |   |-- api_service.dart
|   |   |-- location_service.dart
|   |   |-- activity_service.dart
|   |   |-- offline_queue_service.dart
|   |   |-- landmark_cache_service.dart
|   |   |-- background_sync_service.dart
|   |   |-- background_sync_scheduler.dart
|   |
|   |-- widgets/
|       |-- landmark_card.dart
|
|-- test/
|
|-- pubspec.yaml
|-- pubspec.lock

## 5.2 Architecture Components

**Models:**
Define the data structures for landmarks, pending visits, and visit activities. They handle JSON serialization and deserialization.

**Screens:**
Contain the application's user interface, including the map, landmark list, activity history, landmark details, and add landmark form.

**Services:**
Handle API communication, GPS location retrieval, local persistence, offline queuing, and background synchronization.

**Widgets:**
Provide reusable UI components such as landmark cards.

**Background Processing:**
WorkManager schedules background synchronization tasks when network connectivity is available.

## 5.3 Application Navigation

The application uses a bottom navigation bar with four main sections:

1. Map
2. Landmarks
3. Activity
4. Add Landmark

An IndexedStack is used to preserve screen state when navigating between tabs.

---

# 6. CHALLENGES FACED

## 6.1 REST API Integration
Understanding the provided API endpoints, request methods, request formats, and asynchronous job processing was challenging.

**Solution:** Implemented a centralized API service to handle HTTP requests, JSON responses, landmark operations, and visit job status checking.

## 6.2 GPS Accuracy
The emulator initially returned an incorrect default GPS location, resulting in unusually large visit distances.

**Solution:** Corrected the emulator location configuration and verified GPS coordinates against a nearby landmark. The corrected location produced an approximately 0.16-meter distance in a test visit.

## 6.3 Asynchronous Visit Processing
Visit requests do not return the final distance immediately. They return a job ID that must be checked later.

**Solution:** Implemented job ID handling and job status checking to retrieve the completed visit result.

## 6.4 Offline Visit Management
Handling visit requests without an internet connection required a persistent queue.

**Solution:** Implemented local pending visit storage and WorkManager-based background synchronization. Offline visits were tested, including multiple queued visits and subsequent synchronization.

## 6.5 Persistent Deleted Landmarks
The Recently Deleted section initially lost its state when switching between application tabs.

**Solution:** Used IndexedStack to preserve screen state and SharedPreferences to persist deleted landmark records locally.

## 6.6 Dynamic Map Markers
Displaying landmarks with valid coordinates while handling invalid or out-of-range API coordinates required additional validation.

**Solution:** Added coordinate validation before creating map markers while retaining API records in the landmark list.

## 6.7 Image Loading and Selection
Loading remote landmark images and allowing users to upload images from their devices required separate handling.

**Solution:** Used CachedNetworkImage for remote images and image_picker for gallery selection and image preview.

---

# 7. TESTING AND VERIFICATION

The following features were manually tested during development:

- Application launch and bottom navigation.
- Landmark retrieval and image display.
- Map marker display and marker interaction.
- Add Landmark form and GPS coordinate filling.
- Landmark creation and appearance in the list and map.
- Landmark deletion and restoration.
- Recently Deleted persistence implementation.
- GPS-based visit submission.
- Visit history updates.
- Offline visit queuing.
- Multiple offline visits and subsequent synchronization.
- Unique job IDs for separate intentional visits.

Flutter static analysis and widget testing were also performed. The latest analysis completed without errors, although informational notices remained.

---

# 8. TECHNOLOGIES AND PACKAGES

- Flutter
- Dart
- REST API
- HTTP
- Geolocator
- Flutter Map
- LatLong2
- OpenStreetMap
- SharedPreferences
- WorkManager
- CachedNetworkImage
- Image Picker

---

# 9. CONCLUSION

Smart Geo-Tagged Landmarks provides an interactive location-based landmark management and exploration experience.

The project combines REST API integration, GPS-based visit tracking, interactive mapping, local persistence, and background synchronization.

Developing this application provided practical experience in Flutter application development, asynchronous API communication, location services, background processing, and offline-first application design.

The application was developed and tested as part of the CSE489 Android App Development course.

============================================================
END OF README
============================================================