import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/theme.dart';
import '../../services/asset_valuation_service.dart';
import '../../widgets/app_bottom_nav.dart';
import '../consultation/consultation_screen.dart';
import 'market_trends_screen.dart';

class AssetsRegistryScreen extends StatefulWidget {
  const AssetsRegistryScreen({super.key});

  @override
  State<AssetsRegistryScreen> createState() => _AssetsRegistryScreenState();
}

class _AssetsRegistryScreenState extends State<AssetsRegistryScreen> {
  static const _brandPink = Color(0xFFD81B8A);
  static const _green = Color(0xFF16A34A);
  static final _money = NumberFormat.decimalPattern();
  final _supabase = Supabase.instance.client;
  final _categories = const ['Real Assets', 'Home Assets', 'Business Assets'];
  static const _assetTypes = <String, List<String>>{
    'Real Assets': ['Land', 'House', 'Apartment'],
    'Home Assets': [
      'Sofas',
      'Cabinet',
      'Solar System',
      'Generator',
      'Beds and Mattresses',
      'Wardrobes',
      'Curtain',
      'Refrigerator',
      'Television',
      'Air Conditioner',
      'Washing Machine',
      'Microwave',
    ],
    'Business Assets': [
      'Physical Structure',
      'Machines',
      'Equipments',
      'Furniture',
      'Fittings',
      'Inventory',
    ],
  };
  int _selectedIndex = 0;
  bool _loading = true;
  String? _loadError;
  List<Map<String, dynamic>> _assets = [];
  StreamSubscription<AuthState>? _authSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchAssets());
    _authSubscription = _supabase.auth.onAuthStateChange.listen((_) {
      _fetchAssets();
    });
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentCategory = _categories[_selectedIndex];
    final visible =
        _assets.where((item) => item['category'] == currentCategory).toList();
    final purchaseTotal = _assets.fold<double>(
        0, (sum, item) => sum + _number(item['purchase_amount']));
    final currentTotal = _assets.fold<double>(
        0, (sum, item) => sum + _number(item['estimated_current_value']));

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _brandPink,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Asset'),
        onPressed: () => _showAssetForm(currentCategory),
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: -1),
      body: RefreshIndicator(
        color: AppTheme.primaryColor,
        onRefresh: _fetchAssets,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              expandedHeight: 88,
              backgroundColor: AppTheme.backgroundColor,
              foregroundColor: AppTheme.textPrimary,
              title: const Text('Assets Registry'),
              actions: [
                _topAction(
                  assetPath: 'assets/icons/market_trends.png',
                  caption: 'Trends',
                  tooltip: 'Market trends',
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const MarketTrendsScreen()),
                  ),
                ),
                _topAction(
                  assetPath: 'assets/icons/contact_valuer.png',
                  caption: 'Valuer',
                  tooltip: 'Contact a Valuer',
                  onPressed: _openValuer,
                ),
                const SizedBox(width: 4),
              ],
            ),
            SliverToBoxAdapter(
              child: Padding(    
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _hero(purchaseTotal, currentTotal),
                    const SizedBox(height: 14),
                    _categoryTabs(),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            currentCategory,
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w300,
                            ),
                          ),
                        ),
                        Text(
                          '${visible.length} saved',
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w200,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (_loading)
                      const Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(
                          child: CircularProgressIndicator(
                              color: AppTheme.primaryColor),
                        ),
                      )
                    else if (_loadError != null)
                      _loadFailure()
                    else if (visible.isEmpty)
                      _emptyState(currentCategory)
                    else
                      ...visible.map(_assetCard),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hero(double purchaseTotal, double currentTotal) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.auto_graph_rounded,
                    color: Colors.white, size: 25),
              ),
              const Spacer(),
              _heroPill('${_assets.length} registered', _brandPink),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Decide the right time to sell.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w300,
              height: 1.12,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Track real, home and business assets with Smart valuation guidance before listing anything publicly.',
            style: TextStyle(color: Colors.white70, fontSize: 11, height: 1.4),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                  child: _heroMetric('Assets', _assets.length.toString(),
                      Icons.inventory_2_outlined)),
              const SizedBox(width: 10),
              Expanded(
                  child: _heroMetric('Bought', _formatMoney(purchaseTotal),
                      Icons.payments_outlined)),
              const SizedBox(width: 10),
              Expanded(
                  child: _heroMetric('Current', _formatMoney(currentTotal),
                      Icons.trending_up_rounded)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroMetric(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: _brandPink, size: 16),
          const SizedBox(height: 7),
          Text(label,
              style: const TextStyle(color: Colors.white70, fontSize: 10)),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                color: Colors.white, fontSize: 14, fontWeight: FontWeight.w300),
          ),
        ],
      ),
    );
  }

  Widget _heroPill(String label, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(label,
            style: TextStyle(
                color: color, fontSize: 10, fontWeight: FontWeight.w600)),
      );

  Widget _categoryTabs() {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: List.generate(_categories.length, (index) {
          final selected = _selectedIndex == index;
          final icon = switch (_categories[index]) {
            'Real Assets' => Icons.location_city_outlined,
            'Business Assets' => Icons.business_center_outlined,
            _ => Icons.weekend_outlined,
          };
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _selectedIndex = index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: selected ? AppTheme.primaryColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Column(
                  children: [
                    Icon(icon,
                        color: selected ? Colors.white : _brandPink, size: 18),
                    const SizedBox(height: 5),
                    Text(
                      _categories[index].replaceAll(' Assets', ''),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: selected ? Colors.white : AppTheme.textSecondary,
                        fontSize: 10,
                        fontWeight: FontWeight.w300,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _assetCard(Map<String, dynamic> item) {
    final purchase = _number(item['purchase_amount']);
    final current = _number(item['estimated_current_value']);
    final delta = current - purchase;
    final positive = delta >= 0;
    final year = item['purchase_year']?.toString() ?? '--';
    final trendRoute = _trendRoute(item);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04), blurRadius: 18),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: positive ? AppTheme.primaryColor : _brandPink,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  positive
                      ? Icons.trending_up_rounded
                      : Icons.trending_down_rounded,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (item['asset_type'] ?? 'Asset').toString(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w300,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text('Acquired $year',
                        style: const TextStyle(
                            color: AppTheme.textSecondary, fontSize: 10)),
                  ],
                ),
              ),
              _pill(positive ? 'Appreciated' : 'Depreciated',
                  positive ? _green : AppTheme.errorColor),
            ],
          ),
          if (_number(item['valuation_low']) > 0 &&
              _number(item['valuation_high']) > 0) ...[
            const SizedBox(height: 8),
            Text(
              'Indicative range ${_formatMoney(_number(item['valuation_low']))} - ${_formatMoney(_number(item['valuation_high']))}  •  ${(item['valuation_confidence'] ?? 'low').toString()} confidence',
              style: const TextStyle(
                  color: AppTheme.textSecondary, fontSize: 10, height: 1.35),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            (item['description'] ?? '').toString(),
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 11,
              height: 1.45,
            ),
          ),
          if ((item['city'] ?? item['location'] ?? '')
              .toString()
              .isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.location_city_outlined,
                    color: _brandPink, size: 15),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${item['city'] ?? item['location']}, ${item['state'] ?? 'Lagos'}',
                    style: const TextStyle(
                        color: AppTheme.textSecondary, fontSize: 10),
                  ),
                ),
              ],
            ),
          ],
          if ((item['coordinates'] ?? '').toString().isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.my_location_outlined,
                    color: _brandPink, size: 15),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    (item['coordinates'] ?? '').toString(),
                    style: const TextStyle(
                        color: AppTheme.textSecondary, fontSize: 10),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              _valueBlock('Bought', _formatMoney(purchase)),
              const SizedBox(width: 10),
              _valueBlock('Smart value', _formatMoney(current)),
              const SizedBox(width: 10),
              _valueBlock('Movement', _formatMoney(delta)),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.psychology_alt_outlined,
                    color: AppTheme.primaryColor, size: 19),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    _advice(item),
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 11,
                      fontWeight: FontWeight.w300,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _openValuer,
                  icon: const Icon(Icons.support_agent_rounded),
                  label: const Text('Contact a Valuer',
                      style: TextStyle(fontSize: 11)),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _brandPink.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: IconButton(
                  tooltip: trendRoute == null
                      ? 'Market trend unavailable'
                      : 'Open market trend',
                  onPressed: trendRoute == null
                      ? null
                      : () => Navigator.of(context).pushNamed(trendRoute),
                  icon: const Icon(Icons.insights_rounded,
                      color: _brandPink, size: 20),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _valueBlock(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppTheme.backgroundColor,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: AppTheme.textSecondary, fontSize: 9)),
            const SizedBox(height: 4),
            Text(value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: AppTheme.primaryColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w300)),
          ],
        ),
      ),
    );
  }

  Widget _emptyState(String category) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: _brandPink.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(Icons.inventory_2_outlined, color: _brandPink),
          ),
          const SizedBox(height: 12),
          Text(
            'No $category yet',
            style: const TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w300,
                fontSize: 16),
          ),
          const SizedBox(height: 6),
          const Text(
            'Add an asset to estimate whether it is better to sell, retain, or request a professional valuation.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppTheme.textSecondary, height: 1.45),
          ),
        ],
      ),
    );
  }

  Widget _loadFailure() => Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.borderColor),
        ),
        child: Column(
          children: [
            const Icon(Icons.cloud_off_outlined,
                color: AppTheme.textSecondary, size: 32),
            const SizedBox(height: 10),
            Text(_loadError!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: AppTheme.textSecondary, fontSize: 11, height: 1.4)),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _fetchAssets,
              icon: const Icon(Icons.refresh_rounded, size: 17),
              label: const Text('Retry', style: TextStyle(fontSize: 11)),
            ),
          ],
        ),
      );

  Widget _pill(String label, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(label,
            style: TextStyle(
                color: color, fontSize: 10, fontWeight: FontWeight.w300)),
      );

  Widget _topAction({
    required String assetPath,
    required String caption,
    required String tooltip,
    required VoidCallback onPressed,
  }) =>
      Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: 54,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(assetPath,
                    width: 29, height: 29, fit: BoxFit.contain),
                const SizedBox(height: 1),
                Text(caption,
                    style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      );

  Future<void> _fetchAssets() async {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadError =
              'Your web session is still being restored. Sign in with the same account, then tap Retry.';
        });
      }
      return;
    }

    try {
      final rows = await _supabase
          .from('asset_registry')
          .select()
          .eq('user_id', user.id)
          .order('created_at', ascending: false);
      if (mounted) {
        setState(() {
          _assets = List<Map<String, dynamic>>.from(rows as List);
          _loading = false;
          _loadError = null;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadError =
              'We could not load your assets from Mipripity. Check your connection and Supabase access, then retry.';
        });
      }
    }
  }

  Future<Map<String, List<String>>> _loadMarketCoverage() async {
    const fallback = <String, List<String>>{
      'Lagos': [
        'Ajah',
        'Alimosho',
        'Epe',
        'Ibeju Lekki',
        'Ikeja',
        'Ikoyi',
        'Ikotun',
        'Ipaja',
        'Lekki',
        'Magodo',
        'Maryland',
        'Shomolu',
        'Surulere',
        'Victoria Island (VI)',
        'Yaba',
      ],
    };
    try {
      final rows = await _supabase
          .from('market_trend_snapshots')
          .select('state, area')
          .eq('is_published', true);
      final coverage = <String, Set<String>>{};
      for (final row in List<Map<String, dynamic>>.from(rows as List)) {
        final state = (row['state'] ?? '').toString().trim();
        final city = (row['area'] ?? '').toString().trim();
        if (state.isNotEmpty && city.isNotEmpty && city != 'Lagos average') {
          coverage.putIfAbsent(state, () => {}).add(city);
        }
      }
      if (coverage.isEmpty) return fallback;
      return coverage.map((state, cities) {
        final values = cities.toList()..sort();
        return MapEntry(state, values);
      });
    } catch (_) {
      return fallback;
    }
  }

  Future<void> _showAssetForm(String category) async {
    final coverage = await _loadMarketCoverage();
    if (!mounted) return;
    final formKey = GlobalKey<FormState>();
    final typeCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final yearCtrl =
        TextEditingController(text: DateTime.now().year.toString());
    final media = <XFile>[];
    var selectedState =
        coverage.containsKey('Lagos') ? 'Lagos' : coverage.keys.first;
    var selectedCity = coverage[selectedState]!.first;
    var assetCondition = 'Good';
    var titleStatus = 'Unclear';

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final amount =
                double.tryParse(amountCtrl.text.replaceAll(',', '')) ?? 0;
            final year = int.tryParse(yearCtrl.text) ?? DateTime.now().year;
            final estimate = _estimateValue(category, amount, year);
            return DraggableScrollableSheet(
              initialChildSize: 0.86,
              minChildSize: 0.55,
              maxChildSize: 0.94,
              builder: (_, controller) => Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                child: Form(
                  key: formKey,
                  child: ListView(
                    controller: controller,
                    padding: EdgeInsets.fromLTRB(
                      16,
                      12,
                      16,
                      MediaQuery.of(context).viewInsets.bottom + 16,
                    ),
                    children: [
                      Center(
                        child: Container(
                          width: 42,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppTheme.borderColor,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: _brandPink,
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: const Icon(Icons.add_home_work_outlined,
                                color: Colors.white),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Add $category',
                                    style: const TextStyle(
                                        fontSize: 19,
                                        fontWeight: FontWeight.w300)),
                                const SizedBox(height: 3),
                                const Text(
                                  'Capture the asset and preview its Smart valuation.',
                                  style: TextStyle(
                                      color: AppTheme.textSecondary,
                                      fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _valuationPreview(
                        amount,
                        estimate,
                        year,
                        category: category,
                        state: selectedState,
                        city: selectedCity,
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: null,
                        decoration: const InputDecoration(
                          labelText: 'Type of asset',
                          prefixIcon: Icon(Icons.category),
                          filled: true,
                          fillColor: AppTheme.backgroundColor,
                        ),
                        items: (_assetTypes[category] ?? const [])
                            .map((type) => DropdownMenuItem(
                                  value: type,
                                  child: Text(type),
                                ))
                            .toList(),
                        onChanged: (value) =>
                            setSheetState(() => typeCtrl.text = value ?? ''),
                        validator: (value) => value == null ? 'Required' : null,
                      ),
                      const SizedBox(height: 10),
                      _sheetField(descCtrl, 'Description of asset',
                          Icons.notes_outlined,
                          maxLines: 3, onChanged: (_) => setSheetState(() {})),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: assetCondition,
                        decoration: const InputDecoration(
                          labelText: 'Asset condition',
                          prefixIcon: Icon(Icons.auto_awesome_outlined),
                          filled: true,
                          fillColor: AppTheme.backgroundColor,
                        ),
                        items: const ['Excellent', 'Good', 'Fair', 'Poor']
                            .map((value) => DropdownMenuItem(
                                value: value, child: Text(value)))
                            .toList(),
                        onChanged: (value) => setSheetState(
                            () => assetCondition = value ?? 'Good'),
                      ),
                      if (category == 'Real Assets') ...[
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: titleStatus,
                          decoration: const InputDecoration(
                            labelText: 'Title status',
                            prefixIcon: Icon(Icons.verified_user_outlined),
                            filled: true,
                            fillColor: AppTheme.backgroundColor,
                          ),
                          items: const [
                            'Unclear',
                            'Registered Deed',
                            "Governor's Consent",
                            'C of O',
                          ]
                              .map((value) => DropdownMenuItem(
                                  value: value, child: Text(value)))
                              .toList(),
                          onChanged: (value) => setSheetState(
                              () => titleStatus = value ?? 'Unclear'),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _sheetField(amountCtrl, 'Amount gotten for',
                                Icons.payments_outlined,
                                keyboardType: TextInputType.number,
                                onChanged: (_) => setSheetState(() {})),
                          ),
                          const SizedBox(width: 10),
                          SizedBox(
                            width: 118,
                            child: _sheetField(
                                yearCtrl, 'Year', Icons.calendar_today_outlined,
                                keyboardType: TextInputType.number,
                                onChanged: (_) => setSheetState(() {})),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        key: ValueKey(selectedState),
                        initialValue: selectedState,
                        decoration: const InputDecoration(
                          labelText: 'State',
                          prefixIcon: Icon(Icons.map_outlined),
                          filled: true,
                          fillColor: AppTheme.backgroundColor,
                        ),
                        items: coverage.keys
                            .map((state) => DropdownMenuItem(
                                value: state, child: Text(state)))
                            .toList(),
                        onChanged: (value) => setSheetState(() {
                          selectedState = value ?? selectedState;
                          selectedCity = coverage[selectedState]!.first;
                        }),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        key: ValueKey('$selectedState-$selectedCity'),
                        initialValue: selectedCity,
                        decoration: const InputDecoration(
                          labelText: 'City / market area',
                          prefixIcon: Icon(Icons.location_city_outlined),
                          filled: true,
                          fillColor: AppTheme.backgroundColor,
                        ),
                        items: coverage[selectedState]!
                            .map((city) => DropdownMenuItem(
                                value: city, child: Text(city)))
                            .toList(),
                        onChanged: (value) => setSheetState(
                            () => selectedCity = value ?? selectedCity),
                      ),
                      const SizedBox(height: 12),
                      _mediaPicker(media, setSheetState),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () async {
                          if (!formKey.currentState!.validate()) return;
                          await _saveAsset(
                            category: category,
                            type: typeCtrl.text.trim(),
                            description: descCtrl.text.trim(),
                            purchaseAmount: amount,
                            year: year,
                            state: selectedState,
                            city: selectedCity,
                            mediaPaths: media.map((item) => item.path).toList(),
                            condition: assetCondition,
                            titleStatus: titleStatus,
                          );
                          if (sheetContext.mounted) Navigator.pop(sheetContext);
                        },
                        icon: const Icon(Icons.save_outlined),
                        label: const Text('Save Asset'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _brandPink,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    typeCtrl.dispose();
    descCtrl.dispose();
    amountCtrl.dispose();
    yearCtrl.dispose();
  }

  Widget _valuationPreview(double amount, double estimate, int year,
      {required String category, required String state, required String city}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(18),
        border:
            Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          const Icon(Icons.psychology_alt_outlined,
              color: AppTheme.primaryColor),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Smart valuation preview',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(
                  category == 'Real Assets'
                      ? 'Final value will compare this asset with approved $city, $state market data, then apply its condition and title risk.'
                      : '${_formatMoney(amount)} acquired in $year has a lifecycle estimate of ${_formatMoney(estimate)} before market review.',
                  style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 11,
                      height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _mediaPicker(
      List<XFile> media, void Function(void Function()) setSheetState) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Photos & videos',
                    style: TextStyle(fontWeight: FontWeight.w300)),
              ),
              TextButton.icon(
                onPressed: () async {
                  final picker = ImagePicker();
                  final picked = await picker.pickMultipleMedia();
                  setSheetState(() => media.addAll(picked));
                },
                icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
                label: Text(media.isEmpty ? 'Add' : 'Add more'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (media.isEmpty)
            const Text(
              'Attach supporting media for future sale or valuation review.',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: media
                  .map(
                    (item) => Chip(
                      avatar: const Icon(Icons.perm_media_outlined, size: 16),
                      label: Text(
                        item.name,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
            ),
        ],
      ),
    );
  }

  Widget _sheetField(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType? keyboardType,
    int maxLines = 1,
    ValueChanged<String>? onChanged,
    FormFieldValidator<String>? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      onChanged: onChanged,
      validator: validator ??
          (value) => value == null || value.trim().isEmpty ? 'Required' : null,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: AppTheme.backgroundColor,
      ),
    );
  }

  Future<void> _saveAsset({
    required String category,
    required String type,
    required String description,
    required double purchaseAmount,
    required int year,
    required String state,
    required String city,
    required List<String> mediaPaths,
    required String condition,
    required String titleStatus,
  }) async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;
    final valuation = await AssetValuationService(_supabase).estimate(
      category: category,
      assetType: type,
      purchaseAmount: purchaseAmount,
      purchaseYear: year,
      state: state,
      city: city,
      condition: condition,
      titleStatus: titleStatus,
    );
    final valuationExpiry =
        DateTime.now().toUtc().add(const Duration(days: 31));

    try {
      final inserted = await _supabase
          .from('asset_registry')
          .insert({
            'user_id': user.id,
            'category': category,
            'asset_type': type,
            'description': description,
            'media_paths': mediaPaths,
            'purchase_amount': purchaseAmount,
            'purchase_year': year,
            'estimated_current_value': valuation.midpoint,
            'valuation_low': valuation.low,
            'valuation_high': valuation.high,
            'valuation_confidence': valuation.confidence,
            'valuation_summary': valuation.summary,
            'valuation_reasons': valuation.reasons,
            'valuation_inputs': valuation.inputs,
            'valuation_source_snapshot': valuation.sources,
            'valuation_engine_version': 'lagos-market-v1',
            'valuation_as_of': DateTime.now().toUtc().toIso8601String(),
            'valuation_expires_at': valuationExpiry.toIso8601String(),
            'valuation_method': 'Lagos market baseline + condition/title model',
            'asset_condition': condition,
            'title_status': category == 'Real Assets' ? titleStatus : null,
            'state': state,
            'city': city,
            'location': '$city, $state',
            'property_metadata': {
              'state': state,
              'city': city,
              'valuation_context': 'approved_market_coverage',
            },
          })
          .select('id')
          .single();
      await _supabase.from('asset_valuation_runs').insert({
        'asset_id': inserted['id'],
        'user_id': user.id,
        'engine_version': 'lagos-market-v1',
        'estimate_low': valuation.low,
        'estimate_mid': valuation.midpoint,
        'estimate_high': valuation.high,
        'confidence': valuation.confidence,
        'inputs': valuation.inputs,
        'reasons': valuation.reasons,
        'summary_note': valuation.summary,
        'source_snapshot': valuation.sources,
        'expires_at': valuationExpiry.toIso8601String(),
      });
      await _fetchAssets();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('Could not save asset. Ensure asset_registry exists.'),
          ),
        );
      }
    }
  }

  double _estimateValue(String category, double amount, int purchaseYear) {
    final age = max(0, DateTime.now().year - purchaseYear);
    final annualRate = switch (category) {
      'Real Assets' => 0.055,
      'Business Assets' => -0.12,
      _ => -0.18,
    };
    return max(0, amount * pow(1 + annualRate, age));
  }

  String _advice(Map<String, dynamic> item) {
    final storedSummary = (item['valuation_summary'] ?? '').toString().trim();
    if (storedSummary.isNotEmpty) return storedSummary;
    final purchase = _number(item['purchase_amount']);
    final current = _number(item['estimated_current_value']);
    final ratio = purchase <= 0 ? 1 : current / purchase;
    if (ratio >= 1.15) {
      return 'Smart advice: value has appreciated strongly. Consider selling only if the timing fits your need.';
    }
    if (ratio <= 0.65) {
      return 'Smart advice: value has dropped materially. Retain it if useful, or contact a valuer before selling.';
    }
    return 'Smart advice: value is moderate. Review demand and your cash need before listing it.';
  }

  void _openValuer() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ConsultationScreen()),
    );
  }

  String _formatMoney(double value) {
    final sign = value < 0 ? '-' : '';
    return '${sign}NGN ${_money.format(value.abs().round())}';
  }

  double _number(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  String? _trendRoute(Map<String, dynamic> item) {
    final snapshots = item['valuation_source_snapshot'];
    if (snapshots is! List || snapshots.isEmpty) {
      return _fallbackTrendRoute(item);
    }
    final first = snapshots.first;
    if (first is! Map) return _fallbackTrendRoute(item);
    final route = first['trend_route']?.toString();
    return route == null || route.isEmpty ? _fallbackTrendRoute(item) : route;
  }

  String _fallbackTrendRoute(Map<String, dynamic> item) {
    final location = (item['location'] ?? '').toString().trim();
    return location.isEmpty
        ? '/market-trends'
        : '/market-trends?state=Lagos&area=${Uri.encodeQueryComponent(location)}';
  }
}
