// ignore_for_file: deprecated_member_use

import 'dart:convert';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:gps_tracking_app/Utils/appColors.dart';
import 'package:gps_tracking_app/models/sessionModel.dart';
import 'package:gps_tracking_app/providers/trackingProvider.dart';
import 'package:gps_tracking_app/screens/map_view.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // bool isTracking = false;
  // String? currentSessionId;
  SessionModel sessionModel = SessionModel(sessionId: '', isTracking: false);
  @override
  void initState() {
    super.initState();
    getData();
  }

  Future<void> getData() async {
    final prefs = await SharedPreferences.getInstance();

    setState(() {
      String parsedSession = prefs.getString('session') ?? '{}';
      sessionModel = SessionModel.fromJson(jsonDecode(parsedSession));
      log(
        'isTracking value from SharedPreferences: ${sessionModel.isTracking}',
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;
    return Scaffold(
      body: Consumer<TrackingProvider>(
        builder: (context, provider, child) {
          return Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: Appcolors.blueGradient),
            ),

            child: SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 100,
                              height: 100,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 20,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: Icon(
                                sessionModel.isTracking
                                    ? Icons.location_on
                                    : Icons.location_off,
                                size: 40,
                                color: sessionModel.isTracking
                                    ? Colors.green
                                    : Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 40),

                            Text(
                              sessionModel.isTracking
                                  ? 'Tracking Active'
                                  : 'Tracking Inactive',
                              style: const TextStyle(
                                fontSize: 25,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              sessionModel.isTracking
                                  ? 'Your location is being tracked'
                                  : 'Press Start to begin tracking',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.white.withOpacity(0.8),
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 50),

                            SizedBox(
                              width: size.width / 2,
                              height: 60,
                              child: ElevatedButton(
                                onPressed: provider.isLoading
                                    ? null
                                    : () async {
                                        if (sessionModel.isTracking) {
                                          final sessionId =
                                              sessionModel.sessionId;

                                          SessionModel sessionModelVal =
                                              await provider.stopTracking();

                                          setState(() {
                                            sessionModel = sessionModelVal;
                                          });

                                          if (sessionId.isNotEmpty &&
                                              context.mounted) {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (context) => MapScreen(
                                                  sessionId: sessionId,
                                                ),
                                              ),
                                            );
                                          } else {
                                            log(
                                              'Session ID is null or context is not mounted',
                                            );
                                          }
                                        } else {
                                          SessionModel sessionModelVal =
                                              await provider.startTracking();
                                          setState(() {
                                            sessionModel = sessionModelVal;
                                          });
                                        }
                                      },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: sessionModel.isTracking
                                      ? Colors.red
                                      : Colors.green,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                  elevation: 5,
                                ),
                                child: provider.isLoading
                                    ? SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CupertinoActivityIndicator(
                                          color: Colors.white,
                                        ),
                                      )
                                    : Text(
                                        sessionModel.isTracking
                                            ? 'Stop Tracking'
                                            : 'Start Tracking',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
