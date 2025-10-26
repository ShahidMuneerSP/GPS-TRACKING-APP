
class SessionModel {
  String sessionId;
  bool isTracking;

  SessionModel({this.sessionId = "", this.isTracking = false});

  factory SessionModel.fromJson(Map<String, dynamic> json) {
    return SessionModel(
      sessionId: json['sessionId'] ?? "",
      isTracking: json['isTracking'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {'sessionId': sessionId, 'isTracking': isTracking};
  }
}
