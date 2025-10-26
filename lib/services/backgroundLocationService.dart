import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gps_tracking_app/models/sessionModel.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BackgroundLocationService {
  // Initialize the background service
  static Future<void> initializeService() async {
    final service = FlutterBackgroundService();

    // Create notification channel for Android
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'location_tracking_channel',
      'Location Tracking',
      description: 'This channel is used for location tracking notifications',
      importance: Importance.low,
    );

    final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
        FlutterLocalNotificationsPlugin();

    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(channel);

    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onStart,

        autoStart: false,
        isForegroundMode: true,
        notificationChannelId: 'location_tracking_channel',
        initialNotificationTitle: 'Location Tracker',
        initialNotificationContent: 'Initializing tracking...',
        foregroundServiceNotificationId: 888,
        foregroundServiceTypes: [AndroidForegroundType.location],
      ),
      iosConfiguration: IosConfiguration(
        autoStart: false,
        onForeground: onStart,
        onBackground: onIosBackground,
      ),
    );
  }

  // Start background tracking
  static Future<void> startTracking(String sessionId) async {
    final prefs = await SharedPreferences.getInstance();

    final service = FlutterBackgroundService();
    try {
      final sessionJson = '{"sessionId":"$sessionId","isTracking":true}';
      await prefs.setString("session", sessionJson);

      var isRunning = await service.isRunning();

      if (!isRunning) {
        await service.startService();
      }
    } on Exception catch (e) {
      log(e.toString());
    }

    service.invoke('startTracking', {'sessionId': sessionId.toString()});
  }

  // Stop background tracking
  static Future<void> stopTracking() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove("session");

    final service = FlutterBackgroundService();
    service.invoke('stopTracking');
  }

  // Check if tracking is active
  static Future<bool> isTracking() async {
    final prefs = await SharedPreferences.getInstance();
    String modelVal = prefs.getString("session") ?? "{}";
    SessionModel sessionModel = SessionModel();
    if (modelVal != "{}") {
      final Map<String, dynamic> sessionMap = jsonDecode(modelVal);
      sessionModel = SessionModel.fromJson(sessionMap);
    }
    return sessionModel.isTracking;
  }

  // Get current session ID
  static Future<String?> getCurrentSessionId() async {
    final prefs = await SharedPreferences.getInstance();
    String modelVal = prefs.getString("session") ?? "{}";
    SessionModel sessionModel = SessionModel();
    if (modelVal != "{}") {
      final Map<String, dynamic> sessionMap = jsonDecode(modelVal);
      sessionModel = SessionModel.fromJson(sessionMap);
    }
    return sessionModel.sessionId;
  }

  @pragma('vm:entry-point')
  static Future<bool> onIosBackground(ServiceInstance service) async {
    WidgetsFlutterBinding.ensureInitialized();
    DartPluginRegistrant.ensureInitialized();
    return true;
  }

  @pragma('vm:entry-point')
  static void onStart(ServiceInstance service) async {
    DartPluginRegistrant.ensureInitialized();

    final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
        FlutterLocalNotificationsPlugin();

    String? sessionId;
    bool isTrackingVal = false;
    StreamSubscription<Position>? positionStreamSubscription;
    Timer? updateTimer;
    sessionId = await getCurrentSessionId() ?? "";
    isTrackingVal = await isTracking();
    if (isTrackingVal && sessionId.isNotEmpty) {
      _startLocationTracking(
        sessionId,
        service,
        flutterLocalNotificationsPlugin,
        (subscription) => positionStreamSubscription = subscription,
      );
    }
    service.on('startTracking').listen((event) async {
      sessionId = event?['sessionId'] as String?;
      if (sessionId != null) {
        isTrackingVal = true;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
          "session",
          '{"sessionId":"$sessionId","isTracking":true}',
        );
        _startLocationTracking(
          sessionId!,
          service,
          flutterLocalNotificationsPlugin,
          (subscription) => positionStreamSubscription = subscription,
        );
      }
    });

    service.on('stopTracking').listen((event) async {
      isTrackingVal = false;
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove("session");
      // await prefs.setBool(_isTrackingKey, false);
      await positionStreamSubscription?.cancel();
      updateTimer?.cancel();

      if (service is AndroidServiceInstance) {
        service.setForegroundNotificationInfo(
          title: "Location Tracker",
          content: "Tracking stopped",
        );
      }

      service.stopSelf();
    });
    updateTimer = Timer.periodic(const Duration(seconds: 10), (timer) async {
      if (isTrackingVal && service is AndroidServiceInstance) {
        final now = DateTime.now();
        service.setForegroundNotificationInfo(
          title: "Location Tracker Active",
          content:
              "Tracking in progress... ${now.hour}:${now.minute.toString().padLeft(2, '0')}",
        );
      }
    });
  }

  static void _startLocationTracking(
    String sessionId,
    ServiceInstance service,
    FlutterLocalNotificationsPlugin notificationsPlugin,
    Function(StreamSubscription<Position>) onSubscription,
  ) async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return;
      }

      const LocationSettings locationSettings = LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 1,
      );

      final subscription =
          Geolocator.getPositionStream(
            locationSettings: locationSettings,
          ).listen(
            (Position position) async {
              try {
                await FirebaseFirestore.instance
                    .collection('tracking_sessions')
                    .doc(sessionId)
                    .collection('locations')
                    .add({
                      'latitude': position.latitude,
                      'longitude': position.longitude,
                      'timestamp': Timestamp.fromDate(DateTime.now()),
                    });

                // Update notification
                if (service is AndroidServiceInstance) {
                  service.setForegroundNotificationInfo(
                    title: "Location Tracker Active",
                    content:
                        "Latest: ${position.latitude.toStringAsFixed(6)}, ${position.longitude.toStringAsFixed(6)}",
                  );
                }

                log(
                  'Location saved: ${position.latitude}, ${position.longitude}',
                );
              } catch (e) {
                log('Error saving location: $e');
              }
            },
            onError: (error) {
              log('Location stream error: $error');
            },
          );

      onSubscription(subscription);

      if (service is AndroidServiceInstance) {
        service.setForegroundNotificationInfo(
          title: "Location Tracker Active",
          content: "Tracking your location in background...",
        );
      }
    } catch (e) {
      log('Error starting location tracking: $e');
    }
  }
}
