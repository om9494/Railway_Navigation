import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  late GoogleMapController mapController;
  final Set<Marker> _markers = {};
  final Map<String, Offset> _facilityPositions = {
    'Ticket Counter': const Offset(0.3, 0.4),
    'Waiting Room': const Offset(0.5, 0.3),
    'Restaurant': const Offset(0.7, 0.5),
    'ATM': const Offset(0.5, 0.5),
  };

  final LatLng _center = const LatLng(19.0760, 72.8777); // Mumbai coordinates

  void _onMapCreated(GoogleMapController controller) {
    mapController = controller;
    _addMarkers();
  }

  void _addMarkers() {
    setState(() {
      _markers.add(
        Marker(
          markerId: const MarkerId('station'),
          position: _center,
          infoWindow: const InfoWindow(title: 'Railway Station'),
        ),
      );

      _facilityPositions.forEach((facility, position) {
        final lat = _center.latitude + (position.dy * 0.01);
        final lng = _center.longitude + (position.dx * 0.01);
        _markers.add(
          Marker(
            markerId: MarkerId(facility),
            position: LatLng(lat, lng),
            infoWindow: InfoWindow(title: facility),
          ),
        );
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return GoogleMap(
      onMapCreated: _onMapCreated,
      initialCameraPosition: CameraPosition(
        target: _center,
        zoom: 15.0,
      ),
      markers: _markers,
      myLocationEnabled: true,
      myLocationButtonEnabled: true,
      zoomControlsEnabled: true,
      mapToolbarEnabled: true,
    );
  }
}
