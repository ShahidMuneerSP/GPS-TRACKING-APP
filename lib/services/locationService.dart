import 'dart:async';
import 'dart:developer';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:gps_tracking_app/models/locationModel.dart';
import 'package:gps_tracking_app/services/backgroundLocationService.dart';
import 'package:gps_tracking_app/services/firebaseService.dart';
import 'package:permission_handler/permission_handler.dart';

class LocationService {
  final FirebaseService _firebaseService = FirebaseService();
  StreamSubscription<Position>? _positionStreamSubscription;
  String? _currentSessionId;
  /////////////////////////////////////////
  /// Check and request location permissions
  Future<bool> checkPermissions() async {
    var status = await Permission.location.status;

    if (status.isDenied) {
      status = await Permission.location.request();
    }

    if (status.isPermanentlyDenied) {
      await openAppSettings();
      return false;
    }

    if (status.isGranted) {
      var backgroundStatus = await Permission.locationAlways.status;
      if (backgroundStatus.isDenied) {
        backgroundStatus = await Permission.locationAlways.request();
      }

      var notificationStatus = await Permission.notification.status;
      if (notificationStatus.isDenied) {
        await Permission.notification.request();
      }
    }

    return status.isGranted;
  }

  /////////////////////////////////////////////
  /// Check if location services are enabled
  Future<bool> isLocationServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  ///////////////////////////////////////////////
  /// Start location tracking
  Future<bool> startTracking() async {
    try {
      final hasPermission = await checkPermissions();
      if (!hasPermission) {
        return false;
      }

      final isEnabled = await isLocationServiceEnabled();
      if (!isEnabled) {
        return false;
      }

      _currentSessionId = await _firebaseService.createSession();

      await BackgroundLocationService.startTracking(_currentSessionId!);

      LocationSettings locationSettings;

      if (defaultTargetPlatform == TargetPlatform.android) {
        locationSettings = AndroidSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 1,
          forceLocationManager: false,
          intervalDuration: const Duration(seconds: 3),
          foregroundNotificationConfig: const ForegroundNotificationConfig(
            notificationText: "Location tracking is active",
            notificationTitle: "Location Tracker",
            enableWakeLock: true,
          ),
        );
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        locationSettings = AppleSettings(
          accuracy: LocationAccuracy.high,
          activityType: ActivityType.fitness,
          distanceFilter: 1,
          pauseLocationUpdatesAutomatically: false,
          showBackgroundLocationIndicator: true,
        );
      } else {
        locationSettings = const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 1,
        );
      }

      _positionStreamSubscription =
          Geolocator.getPositionStream(
            locationSettings: locationSettings,
          ).listen(
            (Position position) {
              _savePosition(position);
              log(position.toString());
            },
            onError: (error) {
              log('Location stream error: $error');
            },
          );

      return true;
    } catch (e) {
      log('Error starting tracking: $e');
      return false;
    }
  }

  ////////////////////////////////////////////////////////
  /// Save position to Firebase
  Future<void> _savePosition(Position position) async {
    if (_currentSessionId == null) return;

    final locationPoint = LocationPoint(
      latitude: position.latitude,
      longitude: position.longitude,
      timestamp: DateTime.now(),
    );

    await _firebaseService.saveLocationPoint(_currentSessionId!, locationPoint);
  }

  /////////////////////////////////////////////////////////
  /// Stop location tracking
  Future<void> stopTracking() async {
    await _positionStreamSubscription?.cancel();
    _positionStreamSubscription = null;

    await BackgroundLocationService.stopTracking();

    if (_currentSessionId != null) {
      await _firebaseService.endSession(_currentSessionId!);
      _currentSessionId = null;
    }
  }

  //////////////////////////////////////////////////////////
  /// Get current session ID
  String? getCurrentSessionId() {
    return _currentSessionId;
  }


  


}
