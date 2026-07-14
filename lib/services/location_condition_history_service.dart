import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

class LocationConditionReport {
  final String title;
  final String url;
  final String source;
  final String snippet;
  final DateTime? publishedAt;
  final String seasonSignal;

  const LocationConditionReport({
    required this.title,
    required this.url,
    required this.source,
    required this.snippet,
    required this.publishedAt,
    required this.seasonSignal,
  });

  factory LocationConditionReport.fromJson(Map<String, dynamic> json) {
    return LocationConditionReport(
      title: (json['title'] ?? '').toString(),
      url: (json['url'] ?? '').toString(),
      source: (json['source'] ?? json['domain'] ?? 'Web report').toString(),
      snippet: (json['snippet'] ?? json['summary'] ?? '').toString(),
      publishedAt: _parseDate(json['published_at'] ?? json['publishedAt']),
      seasonSignal: (json['season_signal'] ?? json['seasonSignal'] ?? 'General')
          .toString(),
    );
  }
}

class LocationConditionHistory {
  final String query;
  final String summary;
  final bool fromCache;
  final List<LocationConditionReport> reports;

  const LocationConditionHistory({
    required this.query,
    required this.summary,
    required this.fromCache,
    required this.reports,
  });

  factory LocationConditionHistory.fromJson(Map<String, dynamic> json) {
    final rawReports = json['reports'] as List? ?? const [];
    return LocationConditionHistory(
      query: (json['query'] ?? '').toString(),
      summary: (json['summary'] ?? '').toString(),
      fromCache: json['from_cache'] == true || json['fromCache'] == true,
      reports: rawReports
          .map((item) => LocationConditionReport.fromJson(
                Map<String, dynamic>.from(item as Map),
              ))
          .toList(),
    );
  }
}

class LocationConditionHistoryService {
  final SupabaseClient _supabase;
  final http.Client _http;

  LocationConditionHistoryService({
    SupabaseClient? supabase,
    http.Client? httpClient,
  })  : _supabase = supabase ?? Supabase.instance.client,
        _http = httpClient ?? http.Client();

  Future<LocationConditionHistory> fetch({
    required String listingId,
    required String title,
    required String location,
    String? city,
    String? state,
  }) async {
    final payload = {
      'listing_id': listingId,
      'title': title,
      'location': location,
      'city': city,
      'state': state,
    };

    try {
      final response = await _supabase.functions.invoke(
        'gdelt-location-condition-history',
        body: payload,
      );
      final data = response.data;
      if (data is Map) {
        final map = Map<String, dynamic>.from(data);
        if (map['error'] != null) {
          throw Exception('${map['error']} ${map['details'] ?? ''}'.trim());
        }
        return LocationConditionHistory.fromJson(
          map,
        );
      }
      if (data is String && data.trim().isNotEmpty) {
        final decoded = jsonDecode(data);
        if (decoded is Map) {
          final map = Map<String, dynamic>.from(decoded);
          if (map['error'] != null) {
            throw Exception('${map['error']} ${map['details'] ?? ''}'.trim());
          }
          return LocationConditionHistory.fromJson(map);
        }
      }
      throw Exception('Unexpected function response: ${data.runtimeType}');
    } catch (error) {
      debugPrint('Location condition edge function failed: $error');
    }

    try {
      return await _fetchDirectFromGdelt(
        title: title,
        location: location,
        city: city,
        state: state,
      );
    } catch (error) {
      debugPrint('Location condition direct GDELT fallback failed: $error');
      rethrow;
    }
  }

  Future<LocationConditionHistory> _fetchDirectFromGdelt({
    required String title,
    required String location,
    String? city,
    String? state,
  }) async {
    final queries = _buildQueries(location: location, city: city, state: state);
    final articles = <LocationConditionReport>[];
    var usedQuery = queries.first;

    for (final query in queries) {
      final response = await _http.get(_gdeltUri(query));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        continue;
      }
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final batch = (decoded['articles'] as List? ?? const [])
          .whereType<Map>()
          .map((item) => _reportFromGdelt(Map<String, dynamic>.from(item)))
          .where((report) =>
              report.title.trim().isNotEmpty && report.url.isNotEmpty)
          .toList();
      if (batch.isNotEmpty) {
        usedQuery = query;
        articles
          ..clear()
          ..addAll(batch);
        break;
      }
    }

    articles.sort((a, b) {
      final ad = a.publishedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bd = b.publishedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bd.compareTo(ad);
    });

    return LocationConditionHistory(
      query: usedQuery,
      summary: _summaryFor(articles, location),
      fromCache: false,
      reports: articles,
    );
  }

  Uri _gdeltUri(String query) {
    return Uri.https('api.gdeltproject.org', '/api/v2/doc/doc', {
      'query': query,
      'mode': 'artlist',
      'format': 'json',
      'maxrecords': '12',
      'sort': 'datedesc',
    });
  }

  List<String> _buildQueries({
    required String location,
    String? city,
    String? state,
  }) {
    final cleanLocation = _normalizePlace(location);
    final cleanCity = _normalizePlace(city ?? '');
    final cleanState = _normalizePlace(state ?? '');
    final place = [cleanLocation, cleanCity, cleanState, 'Nigeria']
        .where((item) => item.trim().isNotEmpty)
        .join(' ');
    final cityState = [cleanCity, cleanState, 'Nigeria']
        .where((item) => item.trim().isNotEmpty)
        .join(' ');
    final stateOnly = [cleanState, 'Nigeria']
        .where((item) => item.trim().isNotEmpty)
        .join(' ');
    const signals =
        '(flood OR flooding OR rain OR rainy OR drainage OR erosion OR waterlogged OR "dry season" OR "rainy season" OR road)';
    return {
      if (place.trim().isNotEmpty) '"$place" $signals',
      if (cityState.trim().isNotEmpty && cityState != place)
        '"$cityState" $signals',
      if (cleanLocation.trim().isNotEmpty) '"$cleanLocation" Nigeria $signals',
      if (stateOnly.trim().isNotEmpty) '"$stateOnly" $signals',
    }.toList();
  }

  String _normalizePlace(String value) {
    return value
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(
            RegExp(r'\b(close|street|estate|road|avenue)\b',
                caseSensitive: false),
            '')
        .trim();
  }

  LocationConditionReport _reportFromGdelt(Map<String, dynamic> item) {
    final title = (item['title'] ?? '').toString();
    final url = (item['url'] ?? '').toString();
    final source =
        (item['domain'] ?? item['sourceCollection'] ?? 'Web report').toString();
    final publishedAt = _parseDate(item['seendate']);
    final snippet = (item['snippet'] ?? item['seendate'] ?? '').toString();
    return LocationConditionReport(
      title: title,
      url: url,
      source: source,
      snippet: snippet,
      publishedAt: publishedAt,
      seasonSignal: _seasonSignal('$title $snippet'),
    );
  }

  String _summaryFor(List<LocationConditionReport> reports, String location) {
    if (reports.isEmpty) {
      return 'No recent public weather-condition reports were found for $location. This does not prove the area is risk-free; inspect drainage, access roads and nearby resident feedback before committing.';
    }
    final rainy = reports
        .where((report) => report.seasonSignal.toLowerCase().contains('rain'))
        .length;
    final dry = reports
        .where((report) => report.seasonSignal.toLowerCase().contains('dry'))
        .length;
    return 'Found ${reports.length} public report${reports.length == 1 ? '' : 's'} connected to the location search. $rainy mention rainy/flood/drainage signals and $dry mention dry-season/access signals.';
  }

  String _seasonSignal(String text) {
    final lower = text.toLowerCase();
    if (lower.contains('flood') ||
        lower.contains('rain') ||
        lower.contains('drainage') ||
        lower.contains('waterlogged')) {
      return 'Rainy season signal';
    }
    if (lower.contains('dry season') ||
        lower.contains('dust') ||
        lower.contains('erosion')) {
      return 'Dry season signal';
    }
    return 'General location signal';
  }
}

DateTime? _parseDate(dynamic value) {
  if (value is DateTime) return value;
  final raw = value?.toString();
  if (raw == null || raw.trim().isEmpty) return null;
  final normalized = raw.contains('T') ? raw : raw.replaceFirst(' ', 'T');
  return DateTime.tryParse(normalized);
}
