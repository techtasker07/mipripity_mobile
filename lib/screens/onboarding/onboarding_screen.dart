import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../config/theme.dart';
import 'user_preference_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<OnboardingPage> _pages = [
    OnboardingPage(
      title: 'Welcome to Mipripity',
      description:
          'Your trusted platform for property discovery, voting, and investment opportunities',
      imagePath: 'assets/icons/logo512.png',
      color: AppTheme.primaryColor,
      isLogo: true,
    ),
    OnboardingPage(
      title: 'Discover Properties',
      description:
          'Browse verified properties, vote on your favorites, and help the community make informed decisions',
      imagePath: 'assets/icons/discover.png',
      color: AppTheme.secondaryColor,
      isLogo: false,
    ),
    OnboardingPage(
      title: 'Invest & Crowdfund',
      description:
          'Join investment opportunities and crowdfunding campaigns for promising real estate projects',
      imagePath: 'assets/icons/crowdfund.png',
      color: AppTheme.primaryColor,
      isLogo: false,
    ),
    OnboardingPage(
      title: 'Marketplace & Consultations',
      description:
          'Buy, sell properties and get expert consultations from verified professionals',
      imagePath: 'assets/icons/marketplace.png',
      color: AppTheme.secondaryColor,
      isLogo: false,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_complete', true);
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const UserPreferenceScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.topRight,
              child: TextButton(
                onPressed: _completeOnboarding,
                child: const Text(
                  'Skip',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 16,
                  ),
                ),
              ),
            ),

            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() => _currentPage = index);
                },
                itemCount: _pages.length,
                itemBuilder: (context, index) {
                  return _buildPage(_pages[index]);
                },
              ),
            ),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _pages.length,
                (index) => _buildDot(index),
              ),
            ),

            const SizedBox(height: 32),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: () {
                    if (_currentPage == _pages.length - 1) {
                      _completeOnboarding();
                    } else {
                      _pageController.nextPage(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    _currentPage == _pages.length - 1
                        ? 'Get Started'
                        : 'Next',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildPage(OnboardingPage page) {
    return Stack(
      children: [
        Positioned(
          top: 50,
          left: 20,
          child: _buildDoodle(Icons.home_outlined, page.color, 40, 0.15),
        ),
        Positioned(
          top: 100,
          right: 30,
          child: _buildDoodle(Icons.location_city_outlined, page.color, 35, 0.1),
        ),
        Positioned(
          bottom: 200,
          left: 40,
          child: _buildDoodle(Icons.trending_up, page.color, 30, 0.12),
        ),
        Positioned(
          bottom: 150,
          right: 20,
          child: _buildDoodle(Icons.store_outlined, page.color, 38, 0.08),
        ),
        Positioned(
          top: 200,
          left: 60,
          child: _buildDoodle(Icons.verified_outlined, page.color, 25, 0.1),
        ),
        Positioned(
          bottom: 300,
          right: 50,
          child: _buildDoodle(Icons.handshake_outlined, page.color, 32, 0.09),
        ),

        // Main content
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: page.isLogo ? 160 : 180,
                height: page.isLogo ? 160 : 180,
                padding: EdgeInsets.all(page.isLogo ? 30 : 40),
                child: Image.asset(
                  page.imagePath,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 48),
              Text(
                page.title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                page.description,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppTheme.textSecondary,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDoodle(IconData icon, Color color, double size, double opacity) {
    return Transform.rotate(
      angle: 0.2,
      child: Icon(
        icon,
        size: size,
        color: color.withValues(alpha: opacity),
      ),
    );
  }

  Widget _buildDot(int index) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(horizontal: 4),
      width: _currentPage == index ? 24 : 8,
      height: 8,
      decoration: BoxDecoration(
        color: _currentPage == index
            ? AppTheme.primaryColor
            : AppTheme.primaryColor.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }
}

class OnboardingPage {
  final String title;
  final String description;
  final String imagePath;
  final Color color;
  final bool isLogo;

  OnboardingPage({
    required this.title,
    required this.description,
    required this.imagePath,
    required this.color,
    required this.isLogo,
  });
}
