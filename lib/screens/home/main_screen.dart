import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../config/theme.dart';
import 'home_screen.dart';
import '../properties/properties_screen.dart';
import '../marketplace/marketplace_screen.dart';
import '../profile/profile_screen.dart';
import '../prospects/capture_prospect_screen.dart';

class MainScreen extends StatefulWidget {
  final int initialIndex;

  const MainScreen({super.key, this.initialIndex = 0});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  final List<Widget> _screens = [
    const HomeScreen(),
    const PropertiesScreen(),
    const MarketplaceScreen(),
    const ProfileScreen(),
  ];

  void _openCapture() {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (_) => const CaptureProspectScreen(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        body: IndexedStack(index: _currentIndex, children: _screens),
        bottomNavigationBar: _BottomNav(
          currentIndex: _currentIndex,
          onTap: (i) => setState(() => _currentIndex = i),
          onCapture: _openCapture,
        ),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback onCapture;

  const _BottomNav({
    required this.currentIndex,
    required this.onTap,
    required this.onCapture,
  });

  static const _leftItems = [
    _NavData(
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
        label: 'Home',
        index: 0),
    _NavData(
        icon: Icons.how_to_vote_outlined,
        activeIcon: Icons.how_to_vote_rounded,
        label: 'Poll',
        index: 1),
  ];

  static const _rightItems = [
    _NavData(
        icon: Icons.store_outlined,
        activeIcon: Icons.store_rounded,
        label: 'Market',
        index: 2),
    _NavData(
        icon: Icons.person_outline_rounded,
        activeIcon: Icons.person_rounded,
        label: 'Profile',
        index: 3),
  ];

  @override
  Widget build(BuildContext context) {
    const double fabSize = 46;
    const double notchRadius = 26;
    const double barHeight = 60;

    return SafeArea(
      top: false,
      child: SizedBox(
        height: barHeight + notchRadius * 0.5,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: CustomPaint(
                painter: _NotchedBarPainter(
                  notchRadius: notchRadius,
                  color: Colors.white,
                  shadowColor: Colors.black.withValues(alpha: 0.10),
                ),
                child: SizedBox(
                  height: barHeight,
                  child: Row(
                    children: [
                      ..._leftItems.map((d) => Expanded(
                            child: _NavItem(
                                data: d,
                                currentIndex: currentIndex,
                                onTap: onTap),
                          )),
                      const SizedBox(width: fabSize + 16),
                      ..._rightItems.map((d) => Expanded(
                            child: _NavItem(
                                data: d,
                                currentIndex: currentIndex,
                                onTap: onTap),
                          )),
                    ],
                  ),
                ),
              ),
            ),

            Positioned(
              bottom: barHeight - fabSize * 0.65,
              child: _CaptureFab(onTap: onCapture),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotchedBarPainter extends CustomPainter {
  final double notchRadius;
  final Color color;
  final Color shadowColor;

  const _NotchedBarPainter({
    required this.notchRadius,
    required this.color,
    required this.shadowColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    const margin = 7.0;
    final r = notchRadius + margin;

    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(cx - r - 8, 0)
      ..quadraticBezierTo(cx - r, 0, cx - r, r * 0.4)
      ..arcToPoint(
        Offset(cx + r, r * 0.4),
        radius: Radius.circular(r),
        clockwise: false,
      )
      ..quadraticBezierTo(cx + r, 0, cx + r + 8, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawShadow(path, shadowColor, 8, false);

    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_NotchedBarPainter old) =>
      old.notchRadius != notchRadius || old.color != color;
}

class _CaptureFab extends StatelessWidget {
  final VoidCallback onTap;
  const _CaptureFab({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(
            color: AppTheme.primaryColor,
            width: 3,
          ),
          boxShadow: const [
            BoxShadow(
              color: Colors.black,
              blurRadius: 8,
              spreadRadius: 1,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(2.0),
          child: ClipOval(
            child: Image.asset(
              'assets/icons/logo512.png',
              fit: BoxFit.cover,
            ),
          ),
        ),
      ),
    );
  }
}

class _NavData {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int index;
  const _NavData({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.index,
  });
}

class _NavItem extends StatelessWidget {
  final _NavData data;
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _NavItem({
    required this.data,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isActive = data.index == currentIndex;

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap(data.index);
      },
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        padding: EdgeInsets.symmetric(
          horizontal: isActive ? 12 : 8,
          vertical: 5,
        ),
        decoration: isActive
            ? BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.primaryColor, AppTheme.primaryDark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryColor.withValues(alpha: 0.30),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              )
            : null,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isActive ? data.activeIcon : data.icon,
              color: isActive ? Colors.white : AppTheme.textSecondary,
              size: 18,
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut,
              child: isActive
                  ? Padding(
                      padding: const EdgeInsets.only(left: 5),
                      child: Text(
                        data.label,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
