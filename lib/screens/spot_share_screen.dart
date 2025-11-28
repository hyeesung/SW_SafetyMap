import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'safespot_screen.dart';
import 'settings_screen.dart';

class SpotShareScreen extends StatefulWidget {
  const SpotShareScreen({super.key});

  @override
  State<SpotShareScreen> createState() => _SpotShareScreenState();
}

class _SpotShareScreenState extends State<SpotShareScreen> {
  int _selectedIndex = 3;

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
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const HomeScreen()),
        );
        break;
      case 3: // 위치 공유
        setState(() => _selectedIndex = 3);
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
            // 하단 파란색 배경
            Positioned(
              left: 0,
              top: screenHeight * 0.35,
              child: Container(
                width: screenWidth,
                height: screenHeight * 0.65,
                decoration: const BoxDecoration(
                  color: Color(0xFF2567E8),
                ),
              ),
            ),

            // 위치 사진 영역
            Positioned(
              left: (screenWidth - 342) / 2,
              top: screenHeight * 0.18,
              child: Container(
                width: 342,
                height: 318,
                decoration: ShapeDecoration(
                  image: const DecorationImage(
                    image: NetworkImage("https://placehold.co/342x318?text=Location"),
                    fit: BoxFit.fill,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
              ),
            ),

            // 사용자 이름 (흰색 텍스트)
            Positioned(
              left: (screenWidth - 308) / 2,
              top: screenHeight * 0.08,
              child: SizedBox(
                width: 308,
                height: 56,
                child: Text(
                  '000님의 위치',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 50,
                    fontWeight: FontWeight.w700,
                    height: 1.10,
                    letterSpacing: -0.24,
                  ),
                ),
              ),
            ),

            // 주소 정보
            Positioned(
              left: (screenWidth - 304) / 2,
              top: screenHeight * 0.58,
              child: SizedBox(
                width: 304,
                child: Text(
                  '경기 의정부시 호암로 95\n기도관 2층 2000호',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                    height: 1.83,
                    letterSpacing: -0.24,
                  ),
                ),
              ),
            ),

            // 위치 공유 중지 버튼
            Positioned(
              left: 0,
              bottom: 90,
              child: Container(
                width: screenWidth,
                padding: const EdgeInsets.all(16),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('위치 공유가 중지되었습니다.'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                  child: const Text(
                    '위치 공유 중지',
                    style: TextStyle(
                      color: Color(0xFF2567E8),
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),

            // 하단 네비게이션 바
            Positioned(
              left: 0,
              bottom: 0,
              child: Container(
                width: screenWidth,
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
                      child: const Icon(Icons.home_outlined, color: Colors.white, size: 28),
                    ),
                    GestureDetector(
                      onTap: () => _onItemTapped(3),
                      child: const Icon(Icons.share, color: Colors.white, size: 28),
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
