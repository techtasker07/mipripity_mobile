import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../../config/theme.dart';
import '../../models/marketplace_listing.dart';

class VirtualTourScreen extends StatefulWidget {
  final List<MarketplaceImage> images;
  final String listingTitle;

  const VirtualTourScreen({
    super.key,
    required this.images,
    required this.listingTitle,
  });

  @override
  State<VirtualTourScreen> createState() => _VirtualTourScreenState();
}

class _VirtualTourScreenState extends State<VirtualTourScreen>
    with TickerProviderStateMixin {
  late AnimationController _transitionController;
  late AnimationController _ambientController;
  late Animation<double> _transitionAnim;

  int _currentIndex = 0;
  int _targetIndex = 0;
  bool _showControls = true;
  bool _isDragging = false;

  double _dragOffset = 0.0;
  double _dragVelocity = 0.0;
  static const double _dragThreshold = 80.0;

  late Animation<double> _ambientAnim;

  @override
  void initState() {
    super.initState();

    _transitionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _transitionAnim = CurvedAnimation(
      parent: _transitionController,
      curve: Curves.easeInOutCubic,
    );

    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat(reverse: true);
    _ambientAnim = Tween<double>(begin: -6.0, end: 6.0).animate(
      CurvedAnimation(parent: _ambientController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _transitionController.dispose();
    _ambientController.dispose();
    super.dispose();
  }

  void _navigateTo(int index) {
    if (index < 0 || index >= widget.images.length) return;
    if (_transitionController.isAnimating) return;

    setState(() => _targetIndex = index);
    _transitionController.forward(from: 0.0).then((_) {
      setState(() => _currentIndex = _targetIndex);
      _transitionController.reset();
    });
  }

  void _onDragUpdate(DragUpdateDetails details) {
    setState(() {
      _dragOffset += details.delta.dx;
      _isDragging = true;
    });
  }

  void _onDragEnd(DragEndDetails details) {
    _dragVelocity = details.velocity.pixelsPerSecond.dx;
    final bool shouldGoNext =
        _dragOffset < -_dragThreshold || _dragVelocity < -400;
    final bool shouldGoPrev =
        _dragOffset > _dragThreshold || _dragVelocity > 400;

    setState(() {
      _dragOffset = 0.0;
      _isDragging = false;
    });

    if (shouldGoNext && _currentIndex < widget.images.length - 1) {
      _navigateTo(_currentIndex + 1);
    } else if (shouldGoPrev && _currentIndex > 0) {
      _navigateTo(_currentIndex - 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: () => setState(() => _showControls = !_showControls),
        onHorizontalDragUpdate: _onDragUpdate,
        onHorizontalDragEnd: _onDragEnd,
        child: Stack(
          children: [
            AnimatedBuilder(
              animation: _ambientAnim,
              builder: (_, __) => Container(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(
                        (_ambientAnim.value / size.width).clamp(-1.0, 1.0),
                        -0.3),
                    radius: 1.4,
                    colors: [
                      const Color(0xFF1A0030).withValues(alpha: 0.9),
                      Colors.black,
                    ],
                  ),
                ),
              ),
            ),

            AnimatedBuilder(
              animation: _transitionAnim,
              builder: (context, _) {
                return Stack(
                  children: [
                    if (!_transitionController.isAnimating ||
                        _transitionAnim.value < 1.0)
                      _build3DImagePane(
                        index: _currentIndex,
                        size: size,
                        depthFactor: _isDragging
                            ? _dragOffset / size.width
                            : _transitionController.isAnimating
                                ? _transitionAnim.value
                                : 0.0,
                        isOutgoing: true,
                      ),

                    if (_transitionController.isAnimating)
                      _build3DImagePane(
                        index: _targetIndex,
                        size: size,
                        depthFactor: _transitionAnim.value,
                        isOutgoing: false,
                      ),

                    if (_isDragging && _dragOffset.abs() > 10)
                      _buildDragGhost(size),
                  ],
                );
              },
            ),

            IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.black.withValues(alpha: 0.5),
                      Colors.transparent,
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.5),
                    ],
                    stops: const [0.0, 0.12, 0.88, 1.0],
                  ),
                ),
              ),
            ),

            AnimatedOpacity(
              opacity: _showControls ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 300),
              child: _buildTopHUD(),
            ),

            AnimatedOpacity(
              opacity: _showControls ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 300),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: _buildBottomHUD(size),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _build3DImagePane({
    required int index,
    required Size size,
    required double depthFactor,
    required bool isOutgoing,
  }) {
    final double rotationY = isOutgoing
        ? -depthFactor * math.pi / 3.5 // outgoing rotates away
        : (1.0 - depthFactor) * math.pi / 3.5; // incoming rotates in

    final double translateX = isOutgoing
        ? -depthFactor * size.width * 0.35
        : (1.0 - depthFactor) * size.width * 0.35;

    final double scaleVal = isOutgoing
        ? 1.0 - (depthFactor * 0.08)
        : 0.92 + (depthFactor * 0.08);

    final double opacityVal = isOutgoing
        ? (1.0 - depthFactor * 1.2).clamp(0.0, 1.0)
        : depthFactor.clamp(0.0, 1.0);

    return Positioned.fill(
      child: Opacity(
        opacity: opacityVal,
        child: Transform(
          alignment: isOutgoing ? Alignment.centerLeft : Alignment.centerRight,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0008)
            ..rotateY(rotationY)
            ..translateByDouble(translateX, 0, 0, 1)
            ..scaleByDouble(scaleVal, scaleVal, 1, 1),
          child: _buildImageWidget(index, size),
        ),
      ),
    );
  }

  Widget _buildImageWidget(int index, Size size) {
    return AnimatedBuilder(
      animation: _ambientAnim,
      builder: (_, __) => Stack(
        fit: StackFit.expand,
        children: [
          Transform.translate(
            offset: Offset(_ambientAnim.value * 0.5, 0),
            child: Image.network(
              widget.images[index].imageUrl,
              fit: BoxFit.cover,
              width: size.width,
              height: size.height,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return _buildLoader(loadingProgress);
              },
              errorBuilder: (_, __, ___) => const Center(
                child: Icon(Icons.broken_image_outlined,
                    size: 80, color: Colors.white24),
              ),
            ),
          ),

          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 1.0,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.35),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDragGhost(Size size) {
    final bool goingNext = _dragOffset < 0;
    final int ghostIndex =
        goingNext ? _currentIndex + 1 : _currentIndex - 1;
    if (ghostIndex < 0 || ghostIndex >= widget.images.length) {
      return const SizedBox.shrink();
    }

    final double progress = (_dragOffset.abs() / size.width).clamp(0.0, 1.0);
    final double edgeX = goingNext
        ? size.width - (_dragOffset.abs().clamp(0, size.width))
        : -size.width + _dragOffset.abs().clamp(0, size.width);

    return Positioned(
      left: goingNext ? edgeX : null,
      right: goingNext ? null : edgeX.abs(),
      top: 0,
      bottom: 0,
      width: size.width,
      child: Opacity(
        opacity: progress * 0.85,
        child: Transform(
          alignment:
              goingNext ? Alignment.centerLeft : Alignment.centerRight,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0008)
            ..rotateY(goingNext
                ? (1.0 - progress) * math.pi / 4
                : -(1.0 - progress) * math.pi / 4),
          child: Image.network(
            widget.images[ghostIndex].imageUrl,
            fit: BoxFit.cover,
            width: size.width,
            height: size.height,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }

  Widget _buildLoader(ImageChunkEvent loadingProgress) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 48,
            height: 48,
            child: CircularProgressIndicator(
              value: loadingProgress.expectedTotalBytes != null
                  ? loadingProgress.cumulativeBytesLoaded /
                      loadingProgress.expectedTotalBytes!
                  : null,
              color: const Color(0xFFD81B8A),
              strokeWidth: 2,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            loadingProgress.expectedTotalBytes != null
                ? '${((loadingProgress.cumulativeBytesLoaded /
                            loadingProgress.expectedTotalBytes!) *
                        100)
                    .toInt()}%'
                : 'Loading...',
            style: const TextStyle(color: Colors.white54, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildTopHUD() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withValues(alpha: 0.75),
              Colors.transparent,
            ],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Row(
              children: [
                _glassButton(
                  child: const Icon(Icons.close,
                      color: Colors.white, size: 20),
                  onTap: () => Navigator.pop(context),
                ),
                const SizedBox(width: 14),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFD81B8A), Color(0xFF7B1FA2)],
                    ),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.view_in_ar_rounded, color: Colors.white, size: 14),
                      SizedBox(width: 4),
                      Text('Virtual Tour',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.listingTitle,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Room ${_currentIndex + 1} of ${widget.images.length}',
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomHUD(Size size) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            Colors.black.withValues(alpha: 0.85),
            Colors.transparent,
          ],
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.images.length > 1)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.swipe,
                          color: Colors.white.withValues(alpha: 0.4), size: 14),
                      const SizedBox(width: 6),
                      Text('Drag to explore',
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.4),
                              fontSize: 11)),
                    ],
                  ),
                ),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(widget.images.length, (i) {
                  final bool active = i == _currentIndex;
                  return GestureDetector(
                    onTap: () => _navigateTo(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOut,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: active ? 28 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        gradient: active
                            ? const LinearGradient(
                                colors: [
                                  Color(0xFFD81B8A),
                                  Color(0xFFFF69B4),
                                ],
                              )
                            : null,
                        color: active
                            ? null
                            : Colors.white.withValues(alpha: 0.3),
                      ),
                    ),
                  );
                }),
              ),

              const SizedBox(height: 16),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _navButton(
                    label: 'Previous',
                    icon: Icons.arrow_back_ios_new_rounded,
                    enabled: _currentIndex > 0,
                    isNext: false,
                    onTap: () => _navigateTo(_currentIndex - 1),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.15)),
                    ),
                    child: Text(
                      '${_currentIndex + 1} / ${widget.images.length}',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w500),
                    ),
                  ),
                  _navButton(
                    label: 'Next',
                    icon: Icons.arrow_forward_ios_rounded,
                    enabled: _currentIndex < widget.images.length - 1,
                    isNext: true,
                    onTap: () => _navigateTo(_currentIndex + 1),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _glassButton(
      {required Widget child, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          shape: BoxShape.circle,
          border:
              Border.all(color: Colors.white.withValues(alpha: 0.25), width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 8,
            )
          ],
        ),
        child: Center(child: child),
      ),
    );
  }

  Widget _navButton({
    required String label,
    required IconData icon,
    required bool enabled,
    required bool isNext,
    required VoidCallback onTap,
  }) {
    final gradient = isNext
        ? const LinearGradient(
            colors: [Color(0xFFD81B8A), Color(0xFFFF69B4)])
        : const LinearGradient(
            colors: [AppTheme.primaryColor, Color(0xFF0000A0)]);

    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding:
            const EdgeInsets.symmetric(horizontal: 22, vertical: 11),
        decoration: BoxDecoration(
          gradient: enabled ? gradient : null,
          color: enabled ? null : Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: (isNext
                            ? const Color(0xFFD81B8A)
                            : AppTheme.primaryColor)
                        .withValues(alpha: 0.4),
                    blurRadius: 12,
                    spreadRadius: 0,
                  )
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: isNext
              ? [
                  Text(label,
                      style: TextStyle(
                          color:
                              enabled ? Colors.white : Colors.white38,
                          fontSize: 13,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(width: 6),
                  Icon(icon,
                      color: enabled ? Colors.white : Colors.white38,
                      size: 14),
                ]
              : [
                  Icon(icon,
                      color: enabled ? Colors.white : Colors.white38,
                      size: 14),
                  const SizedBox(width: 6),
                  Text(label,
                      style: TextStyle(
                          color:
                              enabled ? Colors.white : Colors.white38,
                          fontSize: 13,
                          fontWeight: FontWeight.bold)),
                ],
        ),
      ),
    );
  }
}
