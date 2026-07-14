import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/theme.dart';
import '../../widgets/app_bottom_nav.dart';

class MarketTrendsScreen extends StatefulWidget {
  final String? initialState;
  final String? initialArea;

  const MarketTrendsScreen({
    super.key,
    this.initialState,
    this.initialArea,
  });

  @override
  State<MarketTrendsScreen> createState() => _MarketTrendsScreenState();
}

class _MarketTrendsScreenState extends State<MarketTrendsScreen> {
  static const _pink = Color(0xFFD81B8A);
  final _supabase = Supabase.instance.client;
  final _money = NumberFormat.compactCurrency(symbol: 'NGN ', decimalDigits: 1);
  final _areaSearchController = TextEditingController();
  bool _loading = true;
  String? _error;
  String? _selectedArea;
  String _selectedLetter = 'A';
  String _areaQuery = '';
  List<Map<String, dynamic>> _baselines = [];
  List<Map<String, dynamic>> _factors = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _areaSearchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final values = await Future.wait([
        _supabase
            .from('market_trend_snapshots')
            .select()
            .eq('transaction_type', 'sale')
            .eq('is_published', true)
            .order('observed_at'),
        _supabase
            .from('asset_valuation_location_factors')
            .select()
            .eq('state', 'Lagos')
            .eq('is_active', true)
            .order('area'),
      ]);
      final baselines = List<Map<String, dynamic>>.from(values[0] as List)
          .map((snapshot) => {
                ...snapshot,
                'baseline_value': snapshot['median_value'],
                'source_observed_at': snapshot['observed_at'],
              })
          .toList();
      final factors = List<Map<String, dynamic>>.from(values[1] as List);
      final areas = _areasFrom(baselines);
      if (!mounted) return;
      setState(() {
        _baselines = baselines;
        _factors = factors;
        _selectedArea = areas.contains(widget.initialArea)
            ? widget.initialArea
            : areas.contains(_selectedArea)
                ? _selectedArea
                : (areas.contains('Lekki') ? 'Lekki' : areas.firstOrNull);
        _selectedLetter = (_selectedArea ?? 'A').characters.first.toUpperCase();
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error =
              'Market intelligence is not available yet. Run the valuation and trend snapshot database setup, then refresh.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      bottomNavigationBar: const AppBottomNav(currentIndex: -1),
      body: RefreshIndicator(
        color: AppTheme.primaryColor,
        onRefresh: _load,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              backgroundColor: AppTheme.backgroundColor,
              foregroundColor: AppTheme.textPrimary,
              title: const Text('Market Trends'),
              actions: [
                IconButton(
                  tooltip: 'Refresh market trends',
                  onPressed: _load,
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                child: _loading
                    ? const Padding(
                        padding: EdgeInsets.only(top: 120),
                        child: Center(
                            child: CircularProgressIndicator(
                                color: AppTheme.primaryColor)),
                      )
                    : _error != null
                        ? _errorState()
                        : _content(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content() {
    final areas = _areasFrom(_baselines);
    final selectedRows = _baselines
        .where((row) => row['area'] == _selectedArea)
        .toList()
      ..sort((a, b) =>
          '${a['source_observed_at']}'.compareTo('${b['source_observed_at']}'));
    final current = selectedRows.isEmpty ? null : selectedRows.last;
    final currentValue = _number(current?['baseline_value']);
    final allApartmentValues = _baselines
        .where((row) => row['asset_type'] == 'Apartment')
        .map((row) => _number(row['baseline_value']))
        .where((value) => value > 0)
        .toList();
    final average = allApartmentValues.isEmpty
        ? 0.0
        : allApartmentValues.reduce((a, b) => a + b) /
            allApartmentValues.length;
    final factor =
        _factors.where((row) => row['area'] == _selectedArea).firstOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _pulseHero(areas.length, current),
        const SizedBox(height: 16),
        _metricStrip(average, areas.length, _latestDate()),
        const SizedBox(height: 22),
        const Text('Lagos sale intelligence',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w300)),
        const SizedBox(height: 4),
        const Text(
          'Browse the market alphabetically or search directly for an area.',
          style: TextStyle(
              color: AppTheme.textSecondary, fontSize: 11.5, height: 1.35),
        ),
        const SizedBox(height: 12),
        _areaBrowser(areas),
        const SizedBox(height: 14),
        _marketInsightPanel(
          rows: selectedRows,
          currentValue: currentValue,
          current: current,
          factor: factor,
          average: average,
        ),
        const SizedBox(height: 14),
        _marketPositionPanel(currentValue),
        const SizedBox(height: 10),
        const Text(
          'Mipripity market intelligence gives an indicative view from approved snapshots. It is not a professional valuation or a public listing price guarantee.',
          style: TextStyle(
              color: AppTheme.textSecondary, fontSize: 10.5, height: 1.35),
        ),
      ],
    );
  }

  Widget _areaBrowser(List<String> areas) {
    final letters =
        List.generate(26, (index) => String.fromCharCode(65 + index));
    final available =
        areas.map((area) => area.characters.first.toUpperCase()).toSet();
    final query = _areaQuery.trim().toLowerCase();
    final visibleAreas = (query.isEmpty
            ? areas
                .where((area) => area.toUpperCase().startsWith(_selectedLetter))
            : areas.where((area) => area.toLowerCase().contains(query)))
        .toList()
      ..sort();

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _areaSearchController,
            onChanged: (value) => setState(() => _areaQuery = value),
            style: const TextStyle(fontSize: 12),
            decoration: InputDecoration(
              isDense: true,
              hintText: 'Search market area',
              hintStyle: const TextStyle(fontSize: 12),
              prefixIcon: const Icon(Icons.search_rounded, size: 19),
              suffixIcon: _areaQuery.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear area search',
                      onPressed: () => setState(() {
                        _areaSearchController.clear();
                        _areaQuery = '';
                      }),
                      icon: const Icon(Icons.close_rounded, size: 17),
                    ),
              filled: true,
              fillColor: AppTheme.backgroundColor,
              border: OutlineInputBorder(
                borderSide: BorderSide.none,
                borderRadius: BorderRadius.circular(11),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text('Browse by letter',
              style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 10,
                  fontWeight: FontWeight.w300)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 5,
            runSpacing: 6,
            children: letters.map((letter) {
              final enabled = available.contains(letter);
              final selected = query.isEmpty && _selectedLetter == letter;
              return InkWell(
                borderRadius: BorderRadius.circular(7),
                onTap: enabled
                    ? () => setState(() {
                          _areaSearchController.clear();
                          _areaQuery = '';
                          _selectedLetter = letter;
                        })
                    : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 25,
                  height: 25,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected
                        ? AppTheme.primaryColor
                        : enabled
                            ? _pink.withValues(alpha: 0.08)
                            : AppTheme.backgroundColor,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(letter,
                      style: TextStyle(
                          color: selected
                              ? Colors.white
                              : enabled
                                  ? AppTheme.textPrimary
                                  : AppTheme.textSecondary
                                      .withValues(alpha: 0.45),
                          fontSize: 10,
                          fontWeight: FontWeight.w300)),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Icon(
                  query.isEmpty
                      ? Icons.sort_by_alpha_rounded
                      : Icons.search_rounded,
                  size: 17,
                  color: _pink),
              const SizedBox(width: 7),
              Text(
                query.isEmpty
                    ? 'Areas beginning with $_selectedLetter'
                    : 'Search results',
                style:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w300),
              ),
              const Spacer(),
              Text('${visibleAreas.length}',
                  style: const TextStyle(
                      color: AppTheme.textSecondary, fontSize: 11)),
            ],
          ),
          const SizedBox(height: 9),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: visibleAreas.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 5),
                    child: Text('No approved areas match this search.',
                        style: TextStyle(
                            color: AppTheme.textSecondary, fontSize: 11)),
                  )
                : Wrap(
                    key: ValueKey('$query$_selectedLetter'),
                    spacing: 7,
                    runSpacing: 7,
                    children: visibleAreas.map((area) {
                      final selected = area == _selectedArea;
                      return ChoiceChip(
                        label: Text(area),
                        selected: selected,
                        onSelected: (_) => setState(() {
                          _selectedArea = area;
                          _selectedLetter = area.characters.first.toUpperCase();
                        }),
                        selectedColor: AppTheme.primaryColor,
                        labelStyle: TextStyle(
                            color:
                                selected ? Colors.white : AppTheme.textPrimary,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w300),
                        side: BorderSide(
                            color: selected
                                ? AppTheme.primaryColor
                                : AppTheme.borderColor),
                      );
                    }).toList(),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _pulseHero(int areaCount, Map<String, dynamic>? current) {
    final date = current?['source_observed_at']?.toString() ?? 'No snapshots';
    return Container(
      width: double.infinity,
      height: 180,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Stack(
        children: [
          const Positioned.fill(child: CustomPaint(painter: _PulseBackdrop())),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(11)),
                child: const Icon(Icons.insights_rounded, color: Colors.white),
              ),
              const Spacer(),
              const Text('Mipripity Market Intelligence',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w300)),
              const SizedBox(height: 5),
              Text(
                '$areaCount Lagos areas tracked  •  Latest snapshot $date',
                style: const TextStyle(color: Colors.white70, fontSize: 11.5),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metricStrip(double average, int areas, String date) {
    return Row(
      children: [
        _metric('Apartment average', _money.format(average),
            Icons.home_work_outlined),
        const SizedBox(width: 9),
        _metric('Areas tracked', '$areas', Icons.location_city_outlined),
        const SizedBox(width: 9),
        _metric('As at', date, Icons.schedule_outlined),
      ],
    );
  }

  Widget _metric(String label, String value, IconData icon) => Expanded(
        child: Container(
          height: 86,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 17, color: _pink),
              const Spacer(),
              Text(value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: AppTheme.primaryColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w300)),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: AppTheme.textSecondary, fontSize: 9.5)),
            ],
          ),
        ),
      );

  Widget _marketInsightPanel({
    required List<Map<String, dynamic>> rows,
    required double currentValue,
    required Map<String, dynamic>? current,
    required Map<String, dynamic>? factor,
    required double average,
  }) {
    final values = rows.map((row) => _number(row['baseline_value'])).toList();
    final confidence = (current?['confidence'] ?? 'low').toString();
    final date = current?['source_observed_at']?.toString() ?? '--';
    final summary = factor?['human_summary']?.toString() ??
        'We need more local signals here. The estimate uses a Lagos-wide benchmark until more comparables are approved.';
    final difference =
        average <= 0 ? 0.0 : ((currentValue - average) / average);
    final marketTone = difference >= 0.15
        ? 'Premium market'
        : difference <= -0.15
            ? 'Value market'
            : 'Balanced market';

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Stack(
              children: [
                const Positioned.fill(
                  child: CustomPaint(
                    painter: _PulseBackdrop(),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.analytics_outlined,
                            color: Colors.white,
                            size: 19,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '$_selectedArea apartment signal',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '$marketTone • snapshot $date',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.74),
                                  fontSize: 10.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _confidencePill(confidence, onDark: true),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _money.format(currentValue),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                values.length < 2
                                    ? 'First approved snapshot. More refreshes will build a fuller trend.'
                                    : '${values.length} approved snapshots monitored.',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.72),
                                  fontSize: 10.5,
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 112,
                          height: 58,
                          child: CustomPaint(
                            painter: _TrendPainter(values, dark: true),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _insightTile(
                  'Lagos avg',
                  _money.format(average),
                  Icons.stacked_line_chart_rounded,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _insightTile(
                  'Position',
                  marketTone,
                  Icons.place_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _pink.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _pink.withValues(alpha: 0.18)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.auto_awesome_outlined, color: _pink, size: 18),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    summary,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 11,
                      height: 1.42,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _insightTile(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Row(
        children: [
          Icon(icon, color: _pink, size: 17),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        color: AppTheme.textSecondary, fontSize: 9.5)),
                const SizedBox(height: 2),
                Text(value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _marketPositionPanel(double currentValue) {
    final rows = _latestApartmentRows();
    if (rows.isEmpty || currentValue <= 0) return const SizedBox.shrink();
    final sorted = rows.toList()
      ..sort((a, b) =>
          _number(b['baseline_value']).compareTo(_number(a['baseline_value'])));
    final rank =
        sorted.indexWhere((row) => row['area']?.toString() == _selectedArea) +
            1;
    final highest = _number(sorted.first['baseline_value']);
    final topArea = sorted.first['area']?.toString() ?? 'Top area';
    final ratio = highest <= 0 ? 0.0 : (currentValue / highest).clamp(0.0, 1.0);
    final nearby = sorted
        .where((row) => row['area']?.toString() != _selectedArea)
        .take(3)
        .toList();

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 35,
                height: 35,
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(Icons.compare_arrows_rounded,
                    color: AppTheme.primaryColor, size: 18),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Market position',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
              Text(
                rank <= 0 ? '--' : '#$rank of ${sorted.length}',
                style: const TextStyle(
                  color: AppTheme.primaryColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              backgroundColor: AppTheme.backgroundColor,
              valueColor: const AlwaysStoppedAnimation<Color>(_pink),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Compared with $topArea, currently the strongest apartment baseline in this snapshot.',
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 10.5,
              height: 1.35,
            ),
          ),
          if (nearby.isNotEmpty) ...[
            const SizedBox(height: 13),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: nearby
                  .map(
                    (row) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppTheme.backgroundColor,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: AppTheme.borderColor),
                      ),
                      child: Text(
                        '${row['area']}: ${_money.format(_number(row['baseline_value']))}',
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _latestApartmentRows() {
    final latestByArea = <String, Map<String, dynamic>>{};
    for (final row
        in _baselines.where((row) => row['asset_type'] == 'Apartment')) {
      final area = row['area']?.toString() ?? '';
      if (area.isEmpty || area == 'Lagos average') continue;
      final prior = latestByArea[area];
      if (prior == null ||
          '${row['source_observed_at']}'
                  .compareTo('${prior['source_observed_at']}') >
              0) {
        latestByArea[area] = row;
      }
    }
    return latestByArea.values.toList();
  }

  Widget _confidencePill(String confidence, {bool onDark = false}) {
    final color = confidence == 'high'
        ? const Color(0xFF168A47)
        : confidence == 'medium'
            ? const Color(0xFFB26A00)
            : _pink;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
          color: onDark
              ? Colors.white.withValues(alpha: 0.14)
              : color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(8)),
      child: Text('$confidence confidence',
          style: TextStyle(
              color: onDark ? Colors.white : color,
              fontSize: 9.5,
              fontWeight: FontWeight.w300)),
    );
  }

  Widget _errorState() => Padding(
        padding: const EdgeInsets.only(top: 100),
        child: Center(
          child: Column(
            children: [
              const Icon(Icons.insights_outlined,
                  color: AppTheme.textSecondary, size: 42),
              const SizedBox(height: 12),
              Text(_error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                      height: 1.45)),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Try again'),
              ),
            ],
          ),
        ),
      );

  List<String> _areasFrom(List<Map<String, dynamic>> rows) => rows
      .map((row) => row['area']?.toString() ?? '')
      .where((area) => area.isNotEmpty && area != 'Lagos average')
      .toSet()
      .toList()
    ..sort();

  String _latestDate() {
    final dates = _baselines
        .map((row) => row['source_observed_at']?.toString() ?? '')
        .where((date) => date.isNotEmpty)
        .toList()
      ..sort();
    return dates.isEmpty ? '--' : dates.last;
  }

  double _number(dynamic value) =>
      value is num ? value.toDouble() : double.tryParse('$value') ?? 0;
}

class _TrendPainter extends CustomPainter {
  final List<double> values;
  final bool dark;
  const _TrendPainter(this.values, {this.dark = false});

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color =
          dark ? Colors.white.withValues(alpha: 0.16) : AppTheme.borderColor
      ..strokeWidth = 1;
    for (var i = 1; i < 4; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    if (values.isEmpty) return;
    final minValue = values.reduce(math.min);
    final maxValue = values.reduce(math.max);
    final spread = math.max(1, maxValue - minValue);
    final points = List.generate(values.length, (index) {
      final x = values.length == 1
          ? size.width * 0.5
          : size.width * index / (values.length - 1);
      final y = values.length == 1
          ? size.height * 0.5
          : size.height -
              ((values[index] - minValue) / spread * (size.height - 18)) -
              9;
      return Offset(x, y);
    });
    final line = Paint()
      ..color = dark ? Colors.white : const Color(0xFFD81B8A)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    if (points.length > 1) {
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (final point in points.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(path, line);
    }
    final dot = Paint()..color = dark ? Colors.white : const Color(0xFFD81B8A);
    for (final point in points) {
      canvas.drawCircle(point, 4.5, dot);
      canvas.drawCircle(point, 2,
          Paint()..color = dark ? const Color(0xFFD81B8A) : Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _TrendPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.dark != dark;
}

class _PulseBackdrop extends CustomPainter {
  const _PulseBackdrop();

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.07)
      ..strokeWidth = 1;
    for (var x = size.width * 0.52; x < size.width; x += 22) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
    }
    for (var y = 18.0; y < size.height; y += 22) {
      canvas.drawLine(
          Offset(size.width * 0.48, y), Offset(size.width, y), line);
    }
    final pulse = Paint()
      ..color = const Color(0xFFD81B8A)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..moveTo(size.width * 0.52, size.height * 0.62)
      ..lineTo(size.width * 0.64, size.height * 0.52)
      ..lineTo(size.width * 0.71, size.height * 0.68)
      ..lineTo(size.width * 0.83, size.height * 0.35)
      ..lineTo(size.width, size.height * 0.44);
    canvas.drawPath(path, pulse);
  }

  @override
  bool shouldRepaint(covariant _PulseBackdrop oldDelegate) => false;
}
