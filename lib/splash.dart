import 'package:flutter/material.dart';
import 'dart:async';
import 'login.dart'; // تأكد من استيراد ملف الـ Login

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  String _displayText1 = '';
  String _displayText2 = '';
  final String _fullText1 = 'AI Chat Bot';
  final String _fullText2 = 'Your Intelligent Assistant';

  int _currentIndex1 = 0;
  int _currentIndex2 = 0;

  late Timer _timer;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      duration: const Duration(seconds: 7),
      vsync: this,
    );

    // بدء تأثير الكتابة بعد تأخير بسيط
    Future.delayed(const Duration(milliseconds: 500), () {
      _startTypewriterEffect();
    });
  }

  void _startTypewriterEffect() {
    _timer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      setState(() {
        if (_currentIndex1 < _fullText1.length) {
          _displayText1 += _fullText1[_currentIndex1];
          _currentIndex1++;
        } else if (_currentIndex2 < _fullText2.length) {
          _displayText2 += _fullText2[_currentIndex2];
          _currentIndex2++;
        } else {
          timer.cancel(); // إيقاف المؤقت عند اكتمال النص
        }
      });
    });
  }

  void _navigateToLogin() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => const LoginScreen(), // تغيير هنا من Chat إلى LoginScreen
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background Image
          Container(
            decoration: const BoxDecoration(
              image: DecorationImage(
                  image: AssetImage("assets/images/robot_image.jpg"),
                fit: BoxFit.cover,
              ),
            ),
          ),

          // Dark Overlay
          Container(
            color: Colors.black.withOpacity(0.45),
          ),

          // Main content
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              children: [
                const Expanded(flex: 2, child: SizedBox()),
                Expanded(
                  flex: 3,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // العنوان الرئيسي
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        child: Text(
                          _displayText1,
                          style: const TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            fontFamily: 'Roboto',
                            shadows: [
                              Shadow(
                                blurRadius: 10.0,
                                color: Colors.black87,
                                offset: Offset(2.0, 2.0),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      // العنوان الفرعي
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        child: Text(
                          _displayText2,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w400,
                            color: Color(0xFFE3F2FD), // لون أزرق فاتح متناسق
                            fontStyle: FontStyle.italic,
                            fontFamily: 'Roboto',
                            shadows: [
                              Shadow(
                                blurRadius: 8.0,
                                color: Colors.black87,
                                offset: Offset(1.5, 1.5),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // مؤشر الكتابة (Cursor)
                      if (_currentIndex2 < _fullText2.length || _currentIndex1 < _fullText1.length)
                        Container(
                          margin: const EdgeInsets.only(top: 8),
                          width: 10,
                          height: 3,
                          color: Colors.blue[300],
                        ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 1,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      // زر Get Started مع تأثير fade in
                      AnimatedOpacity(
                        duration: const Duration(seconds: 1),
                        opacity: (_currentIndex1 == _fullText1.length &&
                            _currentIndex2 == _fullText2.length) ? 1.0 : 0.0,
                        child: SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _navigateToLogin, // تغيير هنا
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1976D2), // لون أزرق متناسق
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                              elevation: 8,
                              shadowColor: Colors.blue[900]!.withOpacity(0.5),
                            ),
                            child: const Text(
                              'Get Started',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}