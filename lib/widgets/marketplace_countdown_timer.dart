import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../config/theme.dart';

enum MarketplaceCountdownVariant { expanded, inline, pill, detail }

class MarketplaceCountdownTimer extends StatefulWidget {
  final DateTime endAt;
  final String? label;
  final bool compact;
  final bool dark;
  final MarketplaceCountdownVariant variant;

  const MarketplaceCountdownTimer({
    super.key,
    required this.endAt,
    this.label,
    this.compact = false,
    this.dark = false,
    this.variant = MarketplaceCountdownVariant.expanded,
  });

  @override
  State<MarketplaceCountdownTimer> createState() =>
      _MarketplaceCountdownTimerState();
}

class _MarketplaceCountdownTimerState extends State<MarketplaceCountdownTimer>
    with SingleTickerProviderStateMixin {
  static const _brandPink = Color(0xFFD81B8A);
  Timer? _timer;
  late Duration _remaining;
  late final AnimationController _neonController;

  @override
  void initState() {
    super.initState();
    _neonController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat();
    _remaining = _calculateRemaining();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _remaining = _calculateRemaining());
    });
  }

  @override
  void didUpdateWidget(covariant MarketplaceCountdownTimer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.endAt != widget.endAt) {
      _remaining = _calculateRemaining();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _neonController.dispose();
    super.dispose();
  }

  Duration _calculateRemaining() {
    final difference = widget.endAt.difference(DateTime.now());
    return difference.isNegative ? Duration.zero : difference;
  }

  @override
  Widget build(BuildContext context) {
    if (_remaining == Duration.zero) return const SizedBox.shrink();

    if (widget.variant == MarketplaceCountdownVariant.inline) {
      return _buildInline();
    }
    if (widget.variant == MarketplaceCountdownVariant.pill) {
      return _buildRotatingNeonFrame(_buildPill());
    }
    if (widget.variant == MarketplaceCountdownVariant.detail) {
      return _buildDetail();
    }

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeInOut,
      builder: (context, pulse, child) {
        final glow = 0.18 + (pulse * 0.16);
        return Container(
          padding: EdgeInsets.all(widget.compact ? 1 : 1.3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.compact ? 10 : 16),
            gradient: const LinearGradient(
              colors: [
                AppTheme.primaryColor,
                _brandPink,
                AppTheme.primaryColor
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: _brandPink.withValues(alpha: glow),
                blurRadius: widget.compact ? 12 : 24,
                spreadRadius: widget.compact ? 1 : 2,
              ),
            ],
          ),
          child: child,
        );
      },
      child: switch (widget.variant) {
        MarketplaceCountdownVariant.inline => _buildInline(),
        MarketplaceCountdownVariant.pill => _buildPill(),
        MarketplaceCountdownVariant.detail => _buildDetail(),
        MarketplaceCountdownVariant.expanded =>
          widget.compact ? _buildCompact() : _buildExpanded(),
      },
    );
  }

  Widget _buildRotatingNeonFrame(Widget child) {
    return AnimatedBuilder(
      animation: _neonController,
      builder: (context, _) {
        return Container(
          padding: const EdgeInsets.all(1.4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: _brandPink.withValues(alpha: 0.45),
                blurRadius: 16,
                spreadRadius: 1,
              ),
              BoxShadow(
                color: AppTheme.primaryColor.withValues(alpha: 0.42),
                blurRadius: 18,
                spreadRadius: 1,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(25),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: Transform.rotate(
                    angle: _neonController.value * math.pi * 2,
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: SweepGradient(
                          colors: [
                            AppTheme.primaryColor,
                            Color(0xFFD81B8A),
                            Color(0xFF20E3FF),
                            AppTheme.primaryColor,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(1.2),
                  child: child,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCompact() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.76),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.bolt_rounded, color: _brandPink, size: 12),
          const SizedBox(width: 3),
          Expanded(
            child: FittedBox(
              alignment: Alignment.centerLeft,
              fit: BoxFit.scaleDown,
              child: Text(
                _compactTime,
                maxLines: 1,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInline() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.timer_rounded, color: _brandPink, size: 11),
        const SizedBox(width: 2),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _inlineTime,
              maxLines: 1,
              style: const TextStyle(
                color: AppTheme.primaryColor,
                fontSize: 10,
                fontWeight: FontWeight.w900,
                letterSpacing: 0,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPill() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFF07071A).withValues(alpha: 0.90),
        borderRadius: BorderRadius.circular(25),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: _brandPink.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.bolt_rounded, color: _brandPink, size: 13),
          ),
          const SizedBox(width: 7),
          Text(
            _inlineTime,
            maxLines: 1,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetail() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF05053B), AppTheme.primaryColor],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.22),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _brandPink.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _brandPink.withValues(alpha: 0.32)),
            ),
            child: AnimatedBuilder(
              animation: _neonController,
              builder: (context, _) {
                final sway =
                    math.sin(_neonController.value * math.pi * 2) * 0.22;
                return Transform.rotate(
                  angle: sway,
                  child: const Icon(
                    Icons.hourglass_top_rounded,
                    color: _brandPink,
                    size: 20,
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (widget.label?.trim().isNotEmpty ?? false)
                      ? widget.label!.trim()
                      : 'Available window closes in',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 8,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  alignment: Alignment.centerLeft,
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _detailTime,
                    maxLines: 1,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: _brandPink,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: _brandPink.withValues(alpha: 0.75),
                      blurRadius: 10,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'LIVE',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.72),
                  fontSize: 8,
                  fontWeight: FontWeight.w400,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildExpanded() {
    final label = (widget.label?.trim().isNotEmpty ?? false)
        ? widget.label!.trim()
        : 'Urgency window';
    final surface = widget.dark ? Colors.black : Colors.white;
    final primaryText = widget.dark ? Colors.white : AppTheme.textPrimary;
    final secondaryText = widget.dark
        ? Colors.white.withValues(alpha: 0.72)
        : AppTheme.textSecondary;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: surface.withValues(alpha: widget.dark ? 0.82 : 0.96),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: Colors.white.withValues(alpha: widget.dark ? 0.18 : 0.7),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.primaryColor, _brandPink],
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.hourglass_bottom_rounded,
                  color: Colors.white,
                  size: 14,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: primaryText,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: _brandPink,
                  borderRadius: BorderRadius.circular(99),
                  boxShadow: [
                    BoxShadow(
                      color: _brandPink.withValues(alpha: 0.7),
                      blurRadius: 8,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _TimeCell(value: _days, label: 'Days', textColor: primaryText),
              const SizedBox(width: 6),
              _TimeCell(value: _hours, label: 'Hrs', textColor: primaryText),
              const SizedBox(width: 6),
              _TimeCell(value: _minutes, label: 'Min', textColor: primaryText),
              const SizedBox(width: 6),
              _TimeCell(value: _seconds, label: 'Sec', textColor: primaryText),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: _pulseProgress,
              minHeight: 3,
              backgroundColor: secondaryText.withValues(alpha: 0.14),
              valueColor: const AlwaysStoppedAnimation(_brandPink),
            ),
          ),
        ],
      ),
    );
  }

  String get _compactTime {
    if (_remaining.inDays > 0) {
      return '${_days}D ${_hours}H ${_minutes}M ${_seconds}S';
    }
    return '$_hours:$_minutes:$_seconds';
  }

  String get _inlineTime {
    if (_remaining.inDays > 0) return '${_days}D $_hours:$_minutes:$_seconds';
    return '$_hours:$_minutes:$_seconds';
  }

  String get _detailTime {
    if (_remaining.inDays > 0) {
      return '$_days days  $_hours:$_minutes:$_seconds';
    }
    return '$_hours:$_minutes:$_seconds';
  }

  String get _days => _remaining.inDays.toString().padLeft(2, '0');

  String get _hours => (_remaining.inHours % 24).toString().padLeft(2, '0');

  String get _minutes => (_remaining.inMinutes % 60).toString().padLeft(2, '0');

  String get _seconds => (_remaining.inSeconds % 60).toString().padLeft(2, '0');

  double get _pulseProgress {
    final seconds = _remaining.inSeconds % 60;
    return seconds == 0 ? 1 : seconds / 60;
  }
}

class _TimeCell extends StatelessWidget {
  final String value;
  final String label;
  final Color textColor;

  const _TimeCell({
    required this.value,
    required this.label,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppTheme.primaryColor.withValues(alpha: 0.10),
              const Color(0xFFD81B8A).withValues(alpha: 0.10),
            ],
          ),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: const Color(0xFFD81B8A).withValues(alpha: 0.18),
          ),
        ),
        child: Column(
          children: [
            Text(
              value,
              maxLines: 1,
              style: TextStyle(
                color: textColor,
                fontSize: 15,
                fontWeight: FontWeight.w900,
                letterSpacing: 0,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              style: TextStyle(
                color: textColor.withValues(alpha: 0.58),
                fontSize: 8,
                fontWeight: FontWeight.w700,
                letterSpacing: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
