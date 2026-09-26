import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

class FindClinicPage extends StatefulWidget {
  const FindClinicPage({super.key});

  @override
  State<FindClinicPage> createState() => _FindClinicPageState();
}

class _FindClinicPageState extends State<FindClinicPage> {
  GoogleMapController? _mapController;
  Position? _currentPosition;
  final Set<Marker> _markers = {};
  
  // Mock clinics data - In a real app, you would fetch this from an API
  final List<Map<String, dynamic>> _clinicsList = [
    {
      'id': '1',
      'name': 'City Health Center',
      'lat': 28.6139,
      'lng': 77.2090,
      'phone': '+911234567890',
      'address': 'Main Market, New Delhi',
    },
    {
      'id': '2',
      'name': 'Rural Wellness Clinic',
      'lat': 28.6200,
      'lng': 77.2150,
      'phone': '+919876543210',
      'address': 'Sector 12, Rampur',
    },
    {
      'id': '3',
      'name': 'AI Integrated Clinic',
      'lat': 28.6050,
      'lng': 77.1950,
      'phone': '+918888877777',
      'address': 'Near Metro Station, Dwarka',
    },
  ];

  @override
  void initState() {
    super.initState();
    _determinePosition();
    _loadMarkers();
  }

  Future<void> _determinePosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return;
    }

    if (permission == LocationPermission.deniedForever) return;

    Position position = await Geolocator.getCurrentPosition();
    setState(() {
      _currentPosition = position;
    });

    _mapController?.animateCamera(
      CameraUpdate.newLatLng(LatLng(position.latitude, position.longitude)),
    );
  }

  void _loadMarkers() {
    for (var clinic in _clinicsList) {
      _markers.add(
        Marker(
          markerId: MarkerId(clinic['id']),
          position: LatLng(clinic['lat'], clinic['lng']),
          infoWindow: InfoWindow(
            title: clinic['name'],
            snippet: clinic['address'],
            onTap: () => _showClinicDetails(clinic),
          ),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
        ),
      );
    }
  }

  void _showClinicDetails(Map<String, dynamic> clinic) {
    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(25),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                clinic['name'],
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF005696)),
              ),
              const SizedBox(height: 8),
              Text(clinic['address'], style: TextStyle(color: Colors.grey.shade600)),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => launchUrl(Uri.parse('tel:${clinic['phone']}')),
                      icon: const Icon(Icons.call),
                      label: const Text("Call Now"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF38A899),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _launchNavigation(clinic['lat'], clinic['lng']),
                      icon: const Icon(Icons.directions),
                      label: const Text("Fastest Route"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF005696),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _launchNavigation(double lat, double lng) async {
    final url = 'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving';
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Find Nearby Clinics", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF005696),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location),
            onPressed: _determinePosition,
          ),
        ],
      ),
      body: GoogleMap(
        initialCameraPosition: CameraPosition(
          target: LatLng(_currentPosition?.latitude ?? 28.6139, _currentPosition?.longitude ?? 77.2090),
          zoom: 13,
        ),
        onMapCreated: (controller) => _mapController = controller,
        markers: _markers,
        myLocationEnabled: true,
        myLocationButtonEnabled: false,
        zoomControlsEnabled: false,
        mapToolbarEnabled: false,
      ),
    );
  }
}
