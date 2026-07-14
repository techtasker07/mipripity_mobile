import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/theme.dart';

class PropertyBoundaryPoint {
  final double latitude;
  final double longitude;

  const PropertyBoundaryPoint({
    required this.latitude,
    required this.longitude,
  });

  Map<String, double> toJson() =>
      {'latitude': latitude, 'longitude': longitude};
}

class BoundaryAreaCalculator {
  static double? areaSqm(List<PropertyBoundaryPoint> points) {
    if (points.length != 4) return null;

    const earthRadius = 6378137.0;
    final meanLatitude = points
            .map((point) => point.latitude * math.pi / 180)
            .reduce((a, b) => a + b) /
        points.length;
    final projected = points
        .map((point) => (
              earthRadius *
                  point.longitude *
                  math.pi /
                  180 *
                  math.cos(meanLatitude),
              earthRadius * point.latitude * math.pi / 180,
            ))
        .toList();

    var twiceArea = 0.0;
    for (var index = 0; index < projected.length; index++) {
      final next = (index + 1) % projected.length;
      twiceArea += projected[index].$1 * projected[next].$2;
      twiceArea -= projected[next].$1 * projected[index].$2;
    }
    return twiceArea.abs() / 2;
  }

  static double? areaSqft(List<PropertyBoundaryPoint> points) {
    final sqm = areaSqm(points);
    return sqm == null ? null : sqm * 10.7639104167;
  }

  static List<double>? sideLengthsMeters(List<PropertyBoundaryPoint> points) {
    if (points.length != 4) return null;
    return List.generate(points.length, (index) {
      final next = (index + 1) % points.length;
      return Geolocator.distanceBetween(
        points[index].latitude,
        points[index].longitude,
        points[next].latitude,
        points[next].longitude,
      );
    });
  }
}

class BoundaryCoordinatePickerScreen extends StatefulWidget {
  const BoundaryCoordinatePickerScreen({super.key});

  @override
  State<BoundaryCoordinatePickerScreen> createState() =>
      _BoundaryCoordinatePickerScreenState();
}

class _BoundaryCoordinatePickerScreenState
    extends State<BoundaryCoordinatePickerScreen> {
  final List<PropertyBoundaryPoint> _corners = [];
  bool _capturing = false;
  String? _message;

  @override
  Widget build(BuildContext context) {
    final area = BoundaryAreaCalculator.areaSqm(_corners);
    final hasValidBoundary = area != null && area > 0;
    final sideLengths = BoundaryAreaCalculator.sideLengthsMeters(_corners);
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Capture Property Corners'),
        actions: [
          TextButton(
            onPressed: _corners.isEmpty
                ? null
                : () => setState(() {
                      _corners.clear();
                      _message = null;
                    }),
            child: const Text('Clear'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.location_searching_rounded,
                    color: Color(0xFFD81B8A), size: 30),
                SizedBox(height: 12),
                Text(
                  'Capture all four corners',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w600),
                ),
                SizedBox(height: 6),
                Text(
                  'Stand at each property boundary corner, then capture your current device location. Four captures calculate the property area automatically.',
                  style: TextStyle(
                      color: Colors.white70, fontSize: 12, height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Each capture is stored as returned by the device. The boundary area is calculated from the four raw coordinates, without a minimum-distance gate.',
            style: TextStyle(
                color: AppTheme.textSecondary, fontSize: 11, height: 1.35),
          ),
          const SizedBox(height: 16),
          _BoundarySketch(points: _corners),
          const SizedBox(height: 14),
          ...List.generate(4, (index) => _cornerTile(index)),
          if (_message != null) ...[
            const SizedBox(height: 10),
            Text(_message!,
                style: const TextStyle(
                    color: AppTheme.textSecondary, fontSize: 11, height: 1.35)),
          ],
          if (area != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFD81B8A).withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: const Color(0xFFD81B8A).withValues(alpha: 0.20)),
              ),
              child: Text(
                hasValidBoundary
                    ? 'Calculated boundary area: ${area.toStringAsFixed(2)} sqm\n${BoundaryAreaCalculator.areaSqft(_corners)!.toStringAsFixed(2)} sqft'
                    : 'The captured points currently resolve to the same line or location, so no enclosed area can be calculated yet.',
                style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.5),
              ),
            ),
            if (hasValidBoundary && sideLengths != null) ...[
              const SizedBox(height: 7),
              Text(
                'Measured sides: ${sideLengths.map((length) => '${length.toStringAsFixed(2)} m').join('  •  ')}',
                style: const TextStyle(
                    color: AppTheme.textSecondary, fontSize: 10, height: 1.35),
              ),
            ],
          ],
          const SizedBox(height: 22),
          SizedBox(
            height: 50,
            child: ElevatedButton.icon(
              onPressed: _corners.length == 4 && hasValidBoundary
                  ? () => Navigator.pop(
                        context,
                        List.of(_corners),
                      )
                  : null,
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('Use four captured corners'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cornerTile(int index) {
    final point = index < _corners.length ? _corners[index] : null;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: point == null
                  ? AppTheme.backgroundColor
                  : const Color(0xFFD81B8A).withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text('${index + 1}',
                style: const TextStyle(
                    color: AppTheme.primaryColor, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              point == null
                  ? 'Move to corner ${index + 1} and capture location'
                  : '${point.latitude.toStringAsFixed(8)}, ${point.longitude.toStringAsFixed(8)}',
              style: TextStyle(
                  color: point == null
                      ? AppTheme.textSecondary
                      : AppTheme.textPrimary,
                  fontSize: 12,
                  fontWeight:
                      point == null ? FontWeight.w400 : FontWeight.w600),
            ),
          ),
          IconButton(
            tooltip: point == null ? 'Capture corner' : 'Replace corner',
            onPressed: _capturing || (point == null && index != _corners.length)
                ? null
                : () => _captureCorner(index),
            icon: _capturing && index == _corners.length
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(point == null ? Icons.my_location : Icons.refresh),
            color: const Color(0xFFD81B8A),
          ),
          if (point != null)
            IconButton(
              tooltip: 'View coordinate in Google Maps',
              onPressed: () => _openGoogleMaps(point),
              icon: const Icon(Icons.open_in_new_rounded, size: 19),
              color: AppTheme.primaryColor,
            ),
        ],
      ),
    );
  }

  Future<void> _openGoogleMaps(PropertyBoundaryPoint point) async {
    final uri = Uri.parse(
      'https://maps.google.com/?q=${point.latitude},${point.longitude}',
    );
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        mounted) {
      setState(
          () => _message = 'Could not open Google Maps for this coordinate.');
    }
  }

  Future<void> _captureCorner(int index) async {
    setState(() {
      _capturing = true;
      _message = null;
    });
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        throw Exception('Turn on device location services, then try again.');
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception(
            'Location permission is required to capture property corners.');
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 60),
        ),
      ).timeout(
        const Duration(seconds: 60),
        onTimeout: () => throw TimeoutException(
          'The device location request exceeded 60 seconds.',
        ),
      );
      final point = PropertyBoundaryPoint(
        latitude: position.latitude,
        longitude: position.longitude,
      );
      if (!mounted) return;
      setState(() {
        if (index < _corners.length) {
          _corners[index] = point;
        } else {
          _corners.add(point);
        }
        _message =
            'Corner ${index + 1} captured with ${position.accuracy.toStringAsFixed(1)} m reported device accuracy. Area uses the raw coordinates shown above.';
      });
    } on TimeoutException {
      if (mounted) {
        setState(
          () => _message =
              'The device did not return a location within 60 seconds. Move outdoors, turn on precise location, then capture again.',
        );
      }
    } catch (error) {
      if (mounted) setState(() => _message = error.toString());
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }
}

class _BoundarySketch extends StatelessWidget {
  final List<PropertyBoundaryPoint> points;

  const _BoundarySketch({required this.points});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 156,
      decoration: BoxDecoration(
        color: AppTheme.primaryColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD81B8A), width: 1.1),
      ),
      child: Stack(
        children: [
          Positioned.fill(
              child: CustomPaint(painter: _BoundarySketchPainter(points))),
          Positioned(
            left: 14,
            top: 12,
            child: Row(
              children: [
                const Icon(Icons.route_outlined,
                    color: Color(0xFFD81B8A), size: 18),
                const SizedBox(width: 6),
                Text(
                  points.isEmpty
                      ? 'Device boundary view'
                      : '${points.length}/4 corner pattern',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const Positioned(
            left: 14,
            bottom: 11,
            right: 14,
            child: Text(
              'Capture each location with your device. Use the external icon beside a point to inspect it in Google Maps.',
              style:
                  TextStyle(color: Colors.white70, fontSize: 10, height: 1.3),
            ),
          ),
        ],
      ),
    );
  }
}

class _BoundarySketchPainter extends CustomPainter {
  final List<PropertyBoundaryPoint> points;

  const _BoundarySketchPainter(this.points);

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..strokeWidth = 1;
    for (var x = 18.0; x < size.width; x += 24) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (var y = 14.0; y < size.height; y += 24) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    if (points.isEmpty) return;

    final minLat = points.map((point) => point.latitude).reduce(math.min);
    final maxLat = points.map((point) => point.latitude).reduce(math.max);
    final minLng = points.map((point) => point.longitude).reduce(math.min);
    final maxLng = points.map((point) => point.longitude).reduce(math.max);
    final latRange =
        (maxLat - minLat).abs() < 0.00001 ? 0.00001 : maxLat - minLat;
    final lngRange =
        (maxLng - minLng).abs() < 0.00001 ? 0.00001 : maxLng - minLng;
    final graph = Rect.fromLTWH(42, 38, size.width - 84, size.height - 76);
    final offsets = points
        .map((point) => Offset(
              graph.left +
                  ((point.longitude - minLng) / lngRange) * graph.width,
              graph.bottom -
                  ((point.latitude - minLat) / latRange) * graph.height,
            ))
        .toList();
    final line = Paint()
      ..color = const Color(0xFFD81B8A)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    if (offsets.length > 1) {
      final path = Path()..moveTo(offsets.first.dx, offsets.first.dy);
      for (final offset in offsets.skip(1)) {
        path.lineTo(offset.dx, offset.dy);
      }
      if (offsets.length == 4) path.close();
      canvas.drawPath(path, line);
    }
    for (var index = 0; index < offsets.length; index++) {
      canvas.drawCircle(offsets[index], 6, Paint()..color = Colors.white);
      canvas.drawCircle(
          offsets[index], 3, Paint()..color = const Color(0xFFD81B8A));
      final textPainter = TextPainter(
        text: TextSpan(
          text: '${index + 1}',
          style: const TextStyle(color: Colors.white, fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      textPainter.paint(canvas, offsets[index] + const Offset(8, -15));
    }
  }

  @override
  bool shouldRepaint(covariant _BoundarySketchPainter oldDelegate) =>
      oldDelegate.points != points;
}
