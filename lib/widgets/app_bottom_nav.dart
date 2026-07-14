import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/theme.dart';
import '../screens/home/main_screen.dart';
import '../screens/prospects/capture_prospect_screen.dart';

class AppBottomNav extends StatelessWidget {
  final int currentIndex;

  const AppBottomNav({
    super.key,
    this.currentIndex = -1, // -1 means no item is active (for detail screens)
  });

  void _navigateToMain(BuildContext context, int index) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => MainScreen(initialIndex: index),
      ),
      (route) => false,
    );
  }

  void _openCapture(BuildContext context) {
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
            // Notched bar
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
                      // Left items
                      Expanded(
                        child: _NavItem(
                          icon: Icons.home_outlined,
                          activeIcon: Icons.home_rounded,
                          label: 'Home',
                          isActive: currentIndex == 0,
                          onTap: () => _navigateToMain(context, 0),
                        ),
                      ),
                      Expanded(
                        child: _NavItem(
                          icon: Icons.how_to_vote_outlined,
                          activeIcon: Icons.how_to_vote_rounded,
                          label: 'Poll',
                          isActive: currentIndex == 1,
                          onTap: () => _navigateToMain(context, 1),
                        ),
                      ),
                      // Center gap for FAB
                      const SizedBox(width: fabSize + 16),
                      // Right items
                      Expanded(
                        child: _NavItem(
                          icon: Icons.store_outlined,
                          activeIcon: Icons.store_rounded,
                          label: 'Market',
                          isActive: currentIndex == 2,
                          onTap: () => _navigateToMain(context, 2),
                        ),
                      ),
                      Expanded(
                        child: _NavItem(
                          icon: Icons.person_outline_rounded,
                          activeIcon: Icons.person_rounded,
                          label: 'Profile',
                          isActive: currentIndex == 3,
                          onTap: () => _navigateToMain(context, 3),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Elevated FAB sitting in the notch
            Positioned(
              bottom: barHeight - fabSize * 0.65,
              child: _CaptureFab(onTap: () => _openCapture(context)),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Notched Bar Painter ────────────────────────────────────────────────────────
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

    // Shadow
    canvas.drawShadow(path, shadowColor, 8, false);

    // Bar fill
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_NotchedBarPainter old) =>
      old.notchRadius != notchRadius || old.color != color;
}

// ── Center Capture FAB ─────────────────────────────────────────────────────────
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

// ── Nav Item ───────────────────────────────────────────────────────────────────
class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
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
              isActive ? activeIcon : icon,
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
                        label,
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
