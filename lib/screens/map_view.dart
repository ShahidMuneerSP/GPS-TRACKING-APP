import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:gps_tracking_app/models/locationModel.dart';
import 'package:gps_tracking_app/providers/trackingProvider.dart';
import 'package:provider/provider.dart';


class MapScreen extends StatefulWidget {
  final String sessionId;

  const MapScreen({super.key, required this.sessionId});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  GoogleMapController? _mapController;
  List<LocationPoint> _locations = [];
  bool _isLoading = true;
  final Set<Polyline> _polylines = {};
  final Set<Marker> _markers = {};

  @override
  void initState() {
    super.initState();
    _loadLocationData();
  }

  Future<void> _loadLocationData() async {
    try {
      final provider = Provider.of<TrackingProvider>(context, listen: false);
      final locations = await provider.getSessionLocations(widget.sessionId);

      if (locations.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No location data found for this session'),
            ),
          );
        }
        setState(() {
          _isLoading = false;
        });
        return;
      }

      setState(() {
        _locations = locations;
        _createPolylines();
        _createMarkers();
        _isLoading = false;
      });

      if (_mapController != null && _locations.isNotEmpty) {
        _fitMapToRoute();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error loading route: $e')));
      }
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _createPolylines() {
    final List<LatLng> polylineCoordinates = _locations
        .map((location) => LatLng(location.latitude, location.longitude))
        .toList();

    _polylines.add(
      Polyline(
        polylineId: const PolylineId('route'),
        points: polylineCoordinates,
        color: Colors.blue,
        width: 5,
        startCap: Cap.roundCap,
        endCap: Cap.roundCap,
        jointType: JointType.round,
      ),
    );
  }

  void _createMarkers() {
    if (_locations.isEmpty) return;

    for (int i = 0; i < _locations.length; i++) {
      BitmapDescriptor markerIcon;
      String markerId;

      if (i == 0) {
        markerIcon = BitmapDescriptor.defaultMarkerWithHue(
          BitmapDescriptor.hueGreen,
        );
        markerId = 'start';
      } else if (i == _locations.length - 1) {
        markerIcon = BitmapDescriptor.defaultMarkerWithHue(
          BitmapDescriptor.hueRed,
        );
        markerId = 'end';
      } else {
        markerIcon = BitmapDescriptor.defaultMarkerWithHue(
          BitmapDescriptor.hueBlue,
        );
        markerId = 'point_$i';
      }

      _markers.add(
        Marker(
          markerId: MarkerId(markerId),
          position: LatLng(_locations[i].latitude, _locations[i].longitude),
          icon: markerIcon,
          alpha: i == 0 || i == _locations.length - 1 ? 1.0 : 0.7,
          infoWindow: InfoWindow(
            title: i == 0
                ? 'Start'
                : i == _locations.length - 1
                ? 'End'
                : 'Point ${i + 1}',
            snippet: _locations[i].timestamp.toString().substring(11, 16),
          ),
        ),
      );
    }
  }

  void _fitMapToRoute() {
    if (_locations.isEmpty || _mapController == null) return;

    double minLat = _locations.first.latitude;
    double maxLat = _locations.first.latitude;
    double minLng = _locations.first.longitude;
    double maxLng = _locations.first.longitude;

    for (var location in _locations) {
      if (location.latitude < minLat) minLat = location.latitude;
      if (location.latitude > maxLat) maxLat = location.latitude;
      if (location.longitude < minLng) minLng = location.longitude;
      if (location.longitude > maxLng) maxLng = location.longitude;
    }

    final bounds = LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );

    _mapController!.animateCamera(CameraUpdate.newLatLngBounds(bounds, 50));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back),
                        onPressed: () {
                          Navigator.of(context).pop();
                        },
                      ),
                    ],
                  ),
                  // Map
                  Expanded(
                    child: _locations.isEmpty
                        ? const Center(
                            child: Text(
                              'No location data available',
                              style: TextStyle(fontSize: 16),
                            ),
                          )
                        : GoogleMap(
                            initialCameraPosition: CameraPosition(
                              target: LatLng(
                                _locations.first.latitude,
                                _locations.first.longitude,
                              ),
                              zoom: 14,
                            ),
                            polylines: _polylines,
                            markers: _markers,
                            onMapCreated: (controller) {
                              _mapController = controller;
                              _fitMapToRoute();
                            },
                            myLocationButtonEnabled: true,
                            myLocationEnabled: true,
                            mapType: MapType.normal,
                            zoomControlsEnabled: true,
                            compassEnabled: true,
                            mapToolbarEnabled: true,
                          ),
                  ),
                ],
              ),
            ),
      floatingActionButton: _locations.isNotEmpty
          ? FloatingActionButton(
              onPressed: _fitMapToRoute,
              child: const Icon(Icons.center_focus_strong),
            )
          : null,
    );
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }
}
