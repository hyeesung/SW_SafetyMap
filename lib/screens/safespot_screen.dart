import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'home_screen.dart';
import 'spot_share_screen.dart';
import 'settings_screen.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';


class SafeSpotScreen extends StatefulWidget {
  const SafeSpotScreen({Key? key}) : super(key: key);

  @override
  State<SafeSpotScreen> createState() => _SafeSpotScreenState();
}

class _SafeSpotScreenState extends State<SafeSpotScreen> {
  final Completer<GoogleMapController> _controller = Completer();
  GoogleMapController? _mapController;
  final Set<Marker> _markers = {};
  int _selectedIndex = 1;
  bool _isSearching = false;

  static const CameraPosition _initialCameraPosition = CameraPosition(
    target: LatLng(37.5665, 126.9780),
    zoom: 15.0,
  );

  LatLng? _currentPosition;
  bool _isLocationLoading = true;

  @override
  void initState() {
    super.initState();
    _requestLocationPermission();
  }

  Future<void> _requestLocationPermission() async {
    final status = await Permission.location.request();

    if (status.isDenied) {
      print("위치 권한이 거부되었습니다");
      setState(() {
        _currentPosition = _initialCameraPosition.target;
        _addCurrentMarker();
        _isLocationLoading = false;
      });
    } else if (status.isGranted) {
      print("위치 권한이 승인되었습니다");
      _determinePosition();
    } else if (status.isPermanentlyDenied) {
      print("위치 권한이 영구적으로 거부되었습니다. 설정을 열어주세요.");
      await openAppSettings();
      setState(() {
        _currentPosition = _initialCameraPosition.target;
        _addCurrentMarker();
        _isLocationLoading = false;
      });
    }
  }

  Future<void> _determinePosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() {
        _currentPosition = _initialCameraPosition.target;
        _addCurrentMarker();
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
          _addCurrentMarker();
          _isLocationLoading = false;
        });
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      setState(() {
        _currentPosition = _initialCameraPosition.target;
        _addCurrentMarker();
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
        _addCurrentMarker();
        _isLocationLoading = false;
      });
      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(_currentPosition!, 15.0),
      );
    } catch (e) {
      print("Error getting location: $e");
      setState(() {
        _currentPosition = _initialCameraPosition.target;
        _addCurrentMarker();
        _isLocationLoading = false;
      });
    }
  }

  // 현재 위치 마커만 표시
  void _addCurrentMarker() {
    if (_currentPosition != null) {
      _markers.clear();
      _markers.add(
        Marker(
          markerId: const MarkerId('currentLocation'),
          position: _currentPosition!,
          infoWindow: const InfoWindow(title: '현재 위치'),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueBlue,
          ),
        ),
      );
    }
  }

  // 시설 검색 및 마커 추가
  Future<void> _searchNearbyFacility(String facilityType) async {
    if (_currentPosition == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('현재 위치를 가져올 수 없습니다.')),
      );
      return;
    }

    setState(() {
      _isSearching = true;
    });

    try {
      final lat = _currentPosition!.latitude;
      final lng = _currentPosition!.longitude;
      final radius = 2000; // 2km 범위 내 검색

      // Google Places API를 사용하여 검색
      // 주의: API 키가 필요합니다
      final url = Uri.parse(
        'https://maps.googleapis.com/maps/api/place/nearbysearch/json'
            '?location=$lat,$lng'
            '&radius=$radius'
            '&keyword=$facilityType'
            '&key=${_getApiKey()}',
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final results = json['results'] as List<dynamic>;

        if (results.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('근처에 $facilityType가 없습니다.')),
          );
          setState(() => _isSearching = false);
          return;
        }

        // 검색된 시설에 마커 추가
        setState(() {
          // 현재 위치 마커는 유지
          _addCurrentMarker();

          // 검색된 시설 마커 추가
          for (int i = 0; i < results.length && i < 5; i++) {
            final result = results[i];
            final lat = result['geometry']['location']['lat'];
            final lng = result['geometry']['location']['lng'];
            final name = result['name'];
            final address = result['vicinity'];

            _markers.add(
              Marker(
                markerId: MarkerId('facility_$i'),
                position: LatLng(lat, lng),
                infoWindow: InfoWindow(
                  title: name,
                  snippet: address,
                ),
                icon: BitmapDescriptor.defaultMarkerWithHue(
                  _getMarkerColor(facilityType),
                ),
              ),
            );
          }
          _isSearching = false;
        });

        // 첫 번째 검색 결과로 카메라 이동
        if (results.isNotEmpty) {
          final firstResult = results[0];
          final lat = firstResult['geometry']['location']['lat'];
          final lng = firstResult['geometry']['location']['lng'];
          _mapController?.animateCamera(
            CameraUpdate.newLatLngZoom(LatLng(lat, lng), 14.0),
          );
        }
      } else {
        print('API Error: ${response.statusCode}');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('검색 중 오류가 발생했습니다.')),
        );
        setState(() => _isSearching = false);
      }
    } catch (e) {
      print('Error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('검색 실패: $e')),
      );
      setState(() => _isSearching = false);
    }
  }

  // 시설 타입에 따른 마커 색상
  double _getMarkerColor(String facilityType) {
    switch (facilityType) {
      case '파출소':
        return BitmapDescriptor.hueBlue;
      case '경찰서':
        return BitmapDescriptor.hueRed;
      case '해바라기센터':
        return BitmapDescriptor.hueYellow;
      default:
        return BitmapDescriptor.hueOrange;
    }
  }

  String _getApiKey() {
    final apiKey = dotenv.env['GOOGLE_MAPS_API_KEY'];

    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('API 키가 .env 파일에 없습니다. .env 파일을 확인하세요.');
    }

    return apiKey;
  }

  void _showEmergencyOptions() {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                '긴급 연락처',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: const Icon(Icons.phone, color: Colors.red),
                title: const Text('긴급 신고 (112)'),
                onTap: () {
                  launchUrl(Uri.parse('tel:112'));
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.phone, color: Colors.red),
                title: const Text('긴급 상담 (109)'),
                onTap: () {
                  launchUrl(Uri.parse('tel:109'));
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.location_on, color: Colors.orange),
                title: const Text('현재 위치 공유'),
                onTap: () {
                  if (_currentPosition != null) {
                    final mapsUrl =
                        'https://maps.google.com/?q=${_currentPosition!.latitude},${_currentPosition!.longitude}';
                    _copyToClipboard(mapsUrl);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('위치 링크가 복사되었습니다.')),
                    );
                  }
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _copyToClipboard(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('복사됨: $text')),
    );
  }

  void _onItemTapped(int index) {
    if (index == _selectedIndex) return;

    switch (index) {
      case 0:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const SettingsScreen()),
        );
        break;
      case 1:
        setState(() => _selectedIndex = 1);
        break;
      case 2:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const HomeScreen()),
        );
        break;
      case 3:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const SpotShareScreen()),
        );
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      body: Container(
        width: screenWidth,
        height: screenHeight,
        decoration: const BoxDecoration(color: Colors.white),
        child: Stack(
          children: [
            // 1. AppBar 영역
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 60,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                color: const Color(0xFF2567E8),
                child: const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '안전 시설',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),

            // 2. 지도
            Positioned(
              top: 60,
              left: 0,
              right: 0,
              bottom: screenHeight * 0.25,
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
                  if (_isLocationLoading || _isSearching)
                    const Center(
                      child: CircularProgressIndicator(),
                    ),
                ],
              ),
            ),

            // 3. 안전 시설 버튼 영역
            Positioned(
              left: 0,
              bottom: screenHeight * 0.12,
              right: 0,
              height: screenHeight * 0.08,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                color: Colors.white,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildLargeFacilityButton(
                      '파출소',
                          () => _searchNearbyFacility('파출소'),
                    ),
                    _buildLargeFacilityButton(
                      '경찰서',
                          () => _searchNearbyFacility('경찰서'),
                    ),
                    _buildLargeFacilityButton(
                      '해바라기',
                          () => _searchNearbyFacility('해바라기센터'),
                    ),
                    _buildLargeFacilityButton(
                      '비상벨',
                      _showEmergencyOptions,
                    ),
                  ],
                ),
              ),
            ),

            // 4. 하단 네비게이션 바
            Positioned(
              left: 0,
              bottom: 0,
              right: 0,
              height: screenHeight * 0.12,
              child: Container(
                width: screenWidth,
                decoration: const BoxDecoration(color: Color(0xFF2567E8)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    GestureDetector(
                      onTap: () => _onItemTapped(0),
                      child: const Icon(Icons.settings_outlined, color: Colors.white, size: 32),
                    ),
                    GestureDetector(
                      onTap: () => _onItemTapped(1),
                      child: const Icon(Icons.local_police, color: Colors.white, size: 32),
                    ),
                    GestureDetector(
                      onTap: () => _onItemTapped(2),
                      child: const Icon(Icons.home_outlined, color: Colors.white, size: 32),
                    ),
                    GestureDetector(
                      onTap: () => _onItemTapped(3),
                      child: const Icon(Icons.share_outlined, color: Colors.white, size: 32),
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

  Widget _buildLargeFacilityButton(
      String label,
      VoidCallback onTap,
      ) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: const Color(0xFF2567E8),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.15),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
