import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart';
import 'safespot_screen.dart';
import 'spot_share_screen.dart';
import 'settings_screen.dart';
import 'splash_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final Completer<GoogleMapController> _controller = Completer();
  GoogleMapController? _mapController;
  final Set<Marker> _markers = {};
  int _selectedIndex = 2; // 홈이 기본 선택

  static const CameraPosition _initialCameraPosition = CameraPosition(
    target: LatLng(37.739, 127.081),
    zoom: 15.0,
  );

  LatLng? _currentPosition;
  bool _isLocationLoading = true;

  @override
  void initState() {
    super.initState();
    _determinePosition();
  }

  Future<void> _determinePosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() {
        _currentPosition = _initialCameraPosition.target;
        _addMarker();
        _isLocationLoading = false;
      });
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        setState(() {
          _currentPosition = _initialCameraPosition.target;
          _addMarker();
          _isLocationLoading = false;
        });
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      setState(() {
        _currentPosition = _initialCameraPosition.target;
        _addMarker();
        _isLocationLoading = false;
      });
      return;
    }

    try {
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      setState(() {
        _currentPosition = LatLng(position.latitude, position.longitude);
        _addMarker();
        _isLocationLoading = false;
      });
      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(_currentPosition!, 15.0),
      );
    } catch (e) {
      setState(() {
        _currentPosition = _initialCameraPosition.target;
        _addMarker();
        _isLocationLoading = false;
      });
    }
  }

  void _addMarker() {
    _markers.clear();
    if (_currentPosition != null) {
      setState(() {
        _markers.add(
          Marker(
            markerId: const MarkerId('blueDot'),
            position: _currentPosition!,
            infoWindow: const InfoWindow(title: '현재 위치'),
            icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueBlue,
            ),
          ),
        );
      });
    }
  }

  void _onItemTapped(int index) {
    if (index == _selectedIndex) return;

    switch (index) {
      case 0: // 설정
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const SettingsScreen()),
        );
        break;
      case 1: // 안전시설
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const SafeSpotScreen()),
        );
        break;
      case 2: // 홈
        setState(() => _selectedIndex = 2);
        break;
      case 3: // 위치 공유
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const SpotShareScreen()),
        );
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF2567E8),
        elevation: 0,
        title: const Text(
          'SafeMap',
          style: TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () {
              Navigator.pushReplacementNamed(context, '/splash');
            },
          ),
        ],
      ),
      body: Container(
        width: MediaQuery.of(context).size.width,
        height: MediaQuery.of(context).size.height,
        decoration: const BoxDecoration(color: Colors.white),
        child: Stack(
          children: [
            // 지도
            Positioned(
              left: 0,
              top: 0,
              right: 0,
              bottom: 90,
              child: Stack(
                children: [
                  GoogleMap(
                    mapType: MapType.normal,
                    initialCameraPosition: _initialCameraPosition,
                    onMapCreated: (GoogleMapController controller) {
                      if (!_controller.isCompleted) {
                        _controller.complete(controller);
                      }
                      _mapController = controller;
                    },
                    markers: _markers,
                    myLocationButtonEnabled: false,
                    zoomControlsEnabled: true,
                  ),
                  if (_isLocationLoading)
                    const Center(
                      child: CircularProgressIndicator(),
                    ),
                ],
              ),
            ),
            // 하단 네비게이션 바
            Positioned(
              left: 0,
              bottom: 0,
              child: Container(
                width: MediaQuery.of(context).size.width,
                height: 90,
                decoration: const BoxDecoration(color: Color(0xFF2567E8)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    GestureDetector(
                      onTap: () => _onItemTapped(0),
                      child: const Icon(Icons.settings_outlined, color: Colors.white, size: 28),
                    ),
                    GestureDetector(
                      onTap: () => _onItemTapped(1),
                      child: const Icon(Icons.local_police_outlined, color: Colors.white, size: 28),
                    ),
                    GestureDetector(
                      onTap: () => _onItemTapped(2),
                      child: const Icon(Icons.home, color: Colors.white, size: 28),
                    ),
                    GestureDetector(
                      onTap: () => _onItemTapped(3),
                      child: const Icon(Icons.share_outlined, color: Colors.white, size: 28),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
