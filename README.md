GPS Tracking App
----------------
Flutter SDK (3.0.0+)
Flutter Version 3.32.8
minSdk = 26 (Android 8.0+)


*Real-time location tracking with Start/Stop controls
*Google Maps integration with route visualization
*Background tracking
*Persistent foreground notification
*Firebase Firestore data storage
*All tracking points displayed as markers


Usage Instructions
-------------------
1.Launch App - Open the Location Tracker app

2.Grant Permissions - Allow the following when prompted:
Location access → Select "Allow all the time" (critical for terminated tracking)
Notification permission → Allow

3.Start Tracking - Tap the green "Start Tracking" button

4.Notification Appears - You'll see "Location Tracker Active" in status bar

5.Move Around - GPS will track your movement

6.Tap "STOP TRACKING" - Red button
View Route - Automatically navigates to map screen

7.Map Features
Green Marker - Starting point
Blue Markers - All tracking points
Red Marker - Ending point
Blue Line - Complete route path

Data Flow
---------
GPS → LocationService → TrackingProvider → UI
  ↓
Firebase Firestore → /tracking_sessions/{sessioId}/locations/{point_id}
  ↓
Map Screen → Retrieves & displays route

Firebase Data Structure
-----------------------
Firestore
└── tracking_sessions (collection)
    └── {session_id} (document)
        ├── id: string
        ├── startTime: timestamp
        ├── endTime: timestamp
        ├── isActive: boolean
        └── locations (subcollection)
            └── {location_id} (document)
                ├── latitude: number
                ├── longitude: number
                └── timestamp: timestamp
                
Known Issues
------------
 1.Emulator GPS Limitations
Issue: Android emulator provides simulated GPS, not realistic movement 

2.Google Maps API Costs
Issue: Google Maps has usage limits and costs after free tier






