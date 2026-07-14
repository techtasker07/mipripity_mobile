import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

class AssetValuation {
  final double low;
  final double midpoint;
  final double high;
  final String confidence;
  final String summary;
  final List<String> reasons;
  final Map<String, dynamic> inputs;
  final List<Map<String, dynamic>> sources;

  const AssetValuation({
    required this.low,
    required this.midpoint,
    required this.high,
    required this.confidence,
    required this.summary,
    required this.reasons,
    required this.inputs,
    required this.sources,
  });
}

class AssetValuationService {
  final SupabaseClient _supabase;

  AssetValuationService(this._supabase);

  Future<AssetValuation> estimate({
    required String category,
    required String assetType,
    required double purchaseAmount,
    required int purchaseYear,
    required String state,
    required String city,
    required String condition,
    required String titleStatus,
  }) async {
    if (category != 'Real Assets') {
      return _lifecycleEstimate(
        category: category,
        assetType: assetType,
        purchaseAmount: purchaseAmount,
        purchaseYear: purchaseYear,
        condition: condition,
      );
    }

    try {
      final baselineRows = List<Map<String, dynamic>>.from(await _supabase
          .from('asset_valuation_market_baselines')
          .select()
          .eq('state', state)
          .eq('asset_type', assetType)
          .eq('transaction_type', 'sale')
          .eq('is_active', true));
      final factorRows = List<Map<String, dynamic>>.from(await _supabase
          .from('asset_valuation_location_factors')
          .select()
          .eq('state', state)
          .eq('is_active', true));

      final area = _matchedArea(city, factorRows, state);
      final exactBaseline = baselineRows.where(
        (row) => _normalise(row['area']) == _normalise(area),
      );
      final baseline = exactBaseline.isNotEmpty
          ? exactBaseline.first
          : baselineRows
              .where((row) => row['area'] == '$state average')
              .firstOrNull;
      final factor = factorRows
          .where(
            (row) => _normalise(row['area']) == _normalise(area),
          )
          .firstOrNull;

      if (baseline == null) {
        return _fallbackRealEstimate(
          purchaseAmount: purchaseAmount,
          purchaseYear: purchaseYear,
          state: state,
          location: city,
          reason:
              'There is no current approved $assetType baseline for this area yet.',
        );
      }

      final usesAreaBaseline = exactBaseline.isNotEmpty;
      final conditionMultiplier = _conditionMultiplier(condition);
      final titleMultiplier = _titleMultiplier(titleStatus);
      final locationMultiplier = usesAreaBaseline
          ? 1.0
          : _number(factor?['location_multiplier'], fallback: 1.0);
      final midpoint = _number(baseline['baseline_value']) *
          conditionMultiplier *
          titleMultiplier *
          locationMultiplier;
      final sourceConfidence = (baseline['confidence'] ?? 'low').toString();
      final confidence = _confidence(
        sourceConfidence: sourceConfidence,
        hasExactArea: usesAreaBaseline,
        titleStatus: titleStatus,
      );
      final band = switch (confidence) {
        'high' => 0.16,
        'medium' => 0.25,
        _ => 0.35,
      };
      final floodRisk = _number(factor?['flood_risk_score']);
      final widerBand = floodRisk >= 4 ? band + 0.05 : band;
      final reasons = <String>[
        usesAreaBaseline
            ? 'Uses an approved $area $assetType market baseline.'
            : 'Uses a $state benchmark adjusted for $area because an exact market baseline is not yet available.',
        '${_titleLabel(titleStatus)} changes buyer confidence and resale certainty.',
        '${_conditionLabel(condition)} condition has been included in the range.',
        if (floodRisk >= 4)
          'Local drainage or flood exposure widens the estimate range.',
      ];
      final source = <String, dynamic>{
        'name': baseline['source_name'],
        'url': baseline['source_url'],
        'observed_at': baseline['source_observed_at'],
        'valid_until': baseline['valid_until'],
        'area': baseline['area'],
        'trend_route': baseline['trend_route'],
      };
      final summary = _realSummary(
        area: area,
        state: state,
        assetType: assetType,
        confidence: confidence,
        usesAreaBaseline: usesAreaBaseline,
        titleStatus: titleStatus,
      );
      return AssetValuation(
        low: midpoint * (1 - widerBand),
        midpoint: midpoint,
        high: midpoint * (1 + widerBand),
        confidence: confidence,
        summary: summary,
        reasons: reasons,
        inputs: {
          'state': state,
          'city': city,
          'area': area,
          'asset_type': assetType,
          'condition': condition,
          'title_status': titleStatus,
          'condition_multiplier': conditionMultiplier,
          'title_multiplier': titleMultiplier,
          'location_multiplier': locationMultiplier,
        },
        sources: [source],
      );
    } catch (_) {
      return _fallbackRealEstimate(
        purchaseAmount: purchaseAmount,
        purchaseYear: purchaseYear,
        state: state,
        location: city,
        reason:
            'Current market inputs are unavailable, so this is a conservative purchase-history estimate.',
      );
    }
  }

  AssetValuation _lifecycleEstimate({
    required String category,
    required String assetType,
    required double purchaseAmount,
    required int purchaseYear,
    required String condition,
  }) {
    final age = max(0, DateTime.now().year - purchaseYear);
    final annualRate = category == 'Business Assets' ? -0.12 : -0.18;
    final conditionMultiplier = _conditionMultiplier(condition);
    final midpoint = max(
      0,
      purchaseAmount * pow(1 + annualRate, age) * conditionMultiplier,
    ).toDouble();
    final band = age >= 5 ? 0.30 : 0.22;
    return AssetValuation(
      low: midpoint * (1 - band),
      midpoint: midpoint,
      high: midpoint * (1 + band),
      confidence: 'medium',
      summary:
          '$assetType uses a lifecycle estimate based on age and stated condition. A market appraisal is more reliable for high-value items.',
      reasons: [
        'Applies a ${(-annualRate * 100).round()}% annual lifecycle rate for $category.',
        '${_conditionLabel(condition)} condition adjusts the midpoint.',
      ],
      inputs: {
        'asset_type': assetType,
        'purchase_year': purchaseYear,
        'condition': condition,
        'annual_rate': annualRate,
      },
      sources: const [],
    );
  }

  AssetValuation _fallbackRealEstimate({
    required double purchaseAmount,
    required int purchaseYear,
    required String state,
    required String location,
    required String reason,
  }) {
    final age = max(0, DateTime.now().year - purchaseYear);
    final midpoint = purchaseAmount * pow(1.055, age);
    return AssetValuation(
      low: midpoint * 0.60,
      midpoint: midpoint.toDouble(),
      high: midpoint * 1.40,
      confidence: 'low',
      summary:
          '$reason ${location.trim().isEmpty ? 'Add a State, City, condition and title status to improve it.' : 'A local valuer should review this before public pricing.'}',
      reasons: [
        reason,
        'The range is deliberately broad because comparable data is incomplete.'
      ],
      inputs: {'state': state, 'city': location, 'purchase_year': purchaseYear},
      sources: const [],
    );
  }

  String _matchedArea(
      String location, List<Map<String, dynamic>> factors, String state) {
    final normalisedLocation = _normalise(location);
    final matched = factors
        .map((factor) => (factor['area'] ?? '').toString())
        .where((area) => normalisedLocation.contains(_normalise(area)))
        .toList();
    return matched.isEmpty ? '$state average' : matched.first;
  }

  String _confidence({
    required String sourceConfidence,
    required bool hasExactArea,
    required String titleStatus,
  }) {
    if (!hasExactArea || titleStatus == 'Unclear') return 'low';
    if (sourceConfidence == 'high' && titleStatus != 'Registered Deed') {
      return 'high';
    }
    return 'medium';
  }

  double _conditionMultiplier(String value) => switch (value) {
        'Excellent' => 1.10,
        'Fair' => 0.90,
        'Poor' => 0.75,
        _ => 1.0,
      };

  double _titleMultiplier(String value) => switch (value) {
        'C of O' => 1.05,
        "Governor's Consent" => 1.03,
        'Registered Deed' => 0.98,
        _ => 0.84,
      };

  String _realSummary({
    required String area,
    required String state,
    required String assetType,
    required String confidence,
    required bool usesAreaBaseline,
    required String titleStatus,
  }) {
    final certainty = confidence == 'high'
        ? 'The comparable data is strong, but the result remains indicative.'
        : 'The range is deliberately broad because the comparable evidence is limited.';
    final titleNote = titleStatus == 'Unclear'
        ? ' Clarify the title before listing publicly.'
        : '';
    return '${usesAreaBaseline ? 'Based on current $area comparables' : 'Using a $state benchmark for $area'}, this $assetType has an indicative market range. $certainty$titleNote';
  }

  String _titleLabel(String value) =>
      value == 'Unclear' ? 'Unclear title' : value;
  String _conditionLabel(String value) => value.isEmpty ? 'Good' : value;
  String _normalise(dynamic value) =>
      value.toString().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  double _number(dynamic value, {double fallback = 0}) =>
      value is num ? value.toDouble() : double.tryParse('$value') ?? fallback;
}
