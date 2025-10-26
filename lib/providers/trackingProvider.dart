// ignore_for_file: unused_local_variable, control_flow_in_finally

import 'package:flutter/material.dart';
import 'package:gps_tracking_app/Utils/toastMessage.dart';
import 'package:gps_tracking_app/models/locationModel.dart';
import 'package:gps_tracking_app/models/sessionModel.dart';
import 'package:gps_tracking_app/models/trackingSessionModel.dart';
import 'package:gps_tracking_app/services/firebaseService.dart';
import 'package:gps_tracking_app/services/locationService.dart';

class TrackingProvider extends ChangeNotifier {
  final LocationService _locationService = LocationService();
  final FirebaseService _firebaseService = FirebaseService();
  final List<TrackingSession> _sessions = [];
  bool _isLoading = false;
  List<TrackingSession> get sessions => _sessions;
  bool get isLoading => _isLoading;

  ////////////////////////////////////////////////////////
  //start location tracking
  Future<SessionModel> startTracking() async {
    _isLoading = true;
    SessionModel session = SessionModel();
    notifyListeners();

    try {
      final success = await _locationService.startTracking();

      if (success) {
        session = SessionModel(
          sessionId: _locationService.getCurrentSessionId() ?? '',
          isTracking: true,
        );
      } else {
        toastMessage(
          "Failed to start tracking. Please check permissions and location services.",
          Colors.red,
        );
      }
    } catch (e) {
      toastMessage(e.toString(), Colors.red);
    } finally {
      _isLoading = false;
      notifyListeners();
      return session;
    }
  }

  ////////////////////////////////////////////////////////////
  //stop location tracking
  Future<SessionModel> stopTracking() async {
    _isLoading = true;
    notifyListeners();

    try {
      await _locationService.stopTracking();

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      toastMessage(e.toString(), Colors.red);
    } finally {
      _isLoading = false;
      notifyListeners();
      return SessionModel();
    }
  }

  ///////////////////////////////////////////////////////////////
  /// get location points for a session from Firestore database
  Future<List<LocationPoint>> getSessionLocations(String sessionId) async {
    return await _firebaseService.getSessionLocations(sessionId);
  }


}
