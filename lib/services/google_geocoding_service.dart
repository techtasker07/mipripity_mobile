import 'dart:convert';

import 'package:http/http.dart' as http;

class GoogleGeocodingResult {
  final double latitude;
  final double longitude;
  final String formattedAddress;

  const GoogleGeocodingResult({
    required this.latitude,
    required this.longitude,
    required this.formattedAddress,
  });

  String get coordinates =>
      '${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}';
}

class GoogleGeocodingService {
  static const _apiKey = String.fromEnvironment('GOOGLE_MAPS_API_KEY');

  static Future<GoogleGeocodingResult?> geocodeAddress(String address) async {
    final query = address.trim();
    if (query.isEmpty) return null;
    if (_apiKey.isEmpty) {
      throw Exception('Google geocoding is not configured for this build.');
    }

    final uri = Uri.https('maps.googleapis.com', '/maps/api/geocode/json', {
      'address': query,
      'key': _apiKey,
    });

    final response = await http.get(uri);
    if (response.statusCode != 200) {
      throw Exception('Google geocoding failed (${response.statusCode}).');
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (body['status'] != 'OK') return null;

    final results = body['results'] as List<dynamic>? ?? [];
    if (results.isEmpty) return null;

    final first = Map<String, dynamic>.from(results.first as Map);
    final geometry = Map<String, dynamic>.from(first['geometry'] as Map);
    final location = Map<String, dynamic>.from(geometry['location'] as Map);

    return GoogleGeocodingResult(
      latitude: (location['lat'] as num).toDouble(),
      longitude: (location['lng'] as num).toDouble(),
      formattedAddress: first['formatted_address']?.toString() ?? query,
    );
  }
}
