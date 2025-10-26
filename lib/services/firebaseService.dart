// ignore_for_file: file_names

import 'dart:developer';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gps_tracking_app/models/locationModel.dart';
import 'package:gps_tracking_app/models/trackingSessionModel.dart';

class FirebaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  ////////////////////////////////////////////////
  /// Create a new tracking session in Firestore
  Future<String> createSession() async {
    final sessionRef = _firestore.collection('tracking_sessions').doc();
    final session = TrackingSession(
      id: sessionRef.id,
      startTime: DateTime.now(),
      isActive: true,
    );

    await sessionRef.set(session.toMap());
    return sessionRef.id;
  }

  ////////////////////////////////////////////////
  /// Save a location points to a specific session
  Future<void> saveLocationPoint(
    String sessionId,
    LocationPoint location,
  ) async {
    try {
      await _firestore
          .collection('tracking_sessions')
          .doc(sessionId)
          .collection('locations')
          .add(location.toMap());
    } catch (e) {
      log('Error saving location: $e');
    }
  }

  ///////////////////////////////////////////////////////
  ///  End a tracking session
  Future<void> endSession(String sessionId) async {
    await _firestore.collection('tracking_sessions').doc(sessionId).update({
      'endTime': Timestamp.fromDate(DateTime.now()),
      'isActive': false,
    });
  }

  ///////////////////////////////////////////////////////////////
  ///  Retrieve all location points for a specific session
  Future<List<LocationPoint>> getSessionLocations(String sessionId) async {
    final snapshot = await _firestore
        .collection('tracking_sessions')
        .doc(sessionId)
        .collection('locations')
        .orderBy('timestamp')
        .get();

    return snapshot.docs
        .map((doc) => LocationPoint.fromMap(doc.data()))
        .toList();
  }
}
