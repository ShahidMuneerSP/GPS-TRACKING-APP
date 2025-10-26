import 'package:cloud_firestore/cloud_firestore.dart';

class TrackingSession {
  final String id;
  final DateTime startTime;
  final DateTime? endTime;
  final bool isActive;

  TrackingSession({
    required this.id,
    required this.startTime,
    this.endTime,
    required this.isActive,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': endTime != null ? Timestamp.fromDate(endTime!) : null,
      'isActive': isActive,
    };
  }

  factory TrackingSession.fromMap(Map<String, dynamic> map) {
    return TrackingSession(
      id: map['id'] as String,
      startTime: (map['startTime'] as Timestamp).toDate(),
      endTime: map['endTime'] != null 
          ? (map['endTime'] as Timestamp).toDate() 
          : null,
      isActive: map['isActive'] as bool,
    );
  }
}