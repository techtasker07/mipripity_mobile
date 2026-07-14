import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/investment_provider.dart';
import '../../config/theme.dart';
import '../../widgets/app_bottom_nav.dart';
import '../../widgets/brand_pattern.dart';
import 'investment_detail_screen.dart';
import 'vendor_verification_screen.dart';

class InvestmentScreen extends StatefulWidget {
  const InvestmentScreen({super.key});

  @override
  State<InvestmentScreen> createState() => _InvestmentScreenState();
}

class _InvestmentScreenState extends State<InvestmentScreen> {
  double? _minimumRate;
  int? _tenureYears;
  double? _maximumAmount;
  bool _filtersExpanded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<InvestmentProvider>(context, listen: false)
          .fetchInvestmentPlans();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      bottomNavigationBar: const AppBottomNav(currentIndex: -1),
      appBar: AppBar(
        title: const Text('Investment Plans'),
        titleTextStyle: const TextStyle(
          color: Colors.white,
          fontFamily: 'Poppins',
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        flexibleSpace: const BrandPatternBackground(),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: IconButton(
              onPressed: _openVendorFlow,
              icon: const Icon(Icons.add_circle_outline_rounded,
                  color: Colors.white, size: 26),
              tooltip: 'Add investment plan',
            ),
          ),
        ],
      ),
      body: Consumer<InvestmentProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFFD81B8A)),
            );
          }

          if (provider.error != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline,
                      size: 48, color: AppTheme.errorColor),
                  const SizedBox(height: 16),
                  Text('Error: ${provider.error}'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => provider.fetchInvestmentPlans(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          if (provider.plans.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.trending_up_rounded,
                      size: 64,
                      color: AppTheme.textSecondary.withValues(alpha: 0.5)),
                  const SizedBox(height: 16),
                  const Text(
                    'No investment plans available',
                    style:
                        TextStyle(color: AppTheme.textSecondary, fontSize: 16),
                  ),
                ],
              ),
            );
          }

          final filteredPlans = _filteredPlans(provider.plans);

          return RefreshIndicator(
            onRefresh: () => provider.fetchInvestmentPlans(),
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: _InvestmentFilterPanel(
                    isExpanded: _filtersExpanded,
                    planCount: filteredPlans.length,
                    selectedRate: _minimumRate,
                    selectedTenure: _tenureYears,
                    selectedAmount: _maximumAmount,
                    hasActiveFilters: _hasActiveFilters,
                    onToggle: () => setState(
                      () => _filtersExpanded = !_filtersExpanded,
                    ),
                    onRateChanged: (value) =>
                        setState(() => _minimumRate = value),
                    onTenureChanged: (value) =>
                        setState(() => _tenureYears = value),
                    onAmountChanged: (value) =>
                        setState(() => _maximumAmount = value),
                    onClear: () => setState(() {
                      _minimumRate = null;
                      _tenureYears = null;
                      _maximumAmount = null;
                    }),
                  ),
                ),
                if (filteredPlans.isEmpty)
                  SliverToBoxAdapter(
                    child: _NoInvestmentMatches(onClear: () {
                      setState(() {
                        _minimumRate = null;
                        _tenureYears = null;
                        _maximumAmount = null;
                        _filtersExpanded = true;
                      });
                    }),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
                    sliver: SliverList.separated(
                      itemCount: filteredPlans.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 14),
                      itemBuilder: (context, index) {
                        final plan = filteredPlans[index];
                        return _InvestmentPlanCard(plan: plan);
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  List<dynamic> _filteredPlans(List<dynamic> plans) {
    return plans.where((plan) {
      final rate = (plan.vendorRateMargin * 100).toDouble();
      final minInvestment = (plan.minUnitPrice * plan.minUnits).toDouble();
      final minTerm = plan.termYearsMin as int;
      final maxTerm = plan.termYearsMax as int;

      if (_minimumRate != null && rate < _minimumRate!) return false;
      if (_maximumAmount != null && minInvestment > _maximumAmount!) {
        return false;
      }
      if (_tenureYears != null &&
          (_tenureYears! < minTerm || _tenureYears! > maxTerm)) {
        return false;
      }
      return true;
    }).toList(growable: false);
  }

  bool get _hasActiveFilters =>
      _minimumRate != null || _tenureYears != null || _maximumAmount != null;

  Future<void> _openVendorFlow() async {
    final acknowledged = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Verified vendors only'),
        content: const Text(
          'This section is reserved for real estate vendors with verifiable business registration. For this presentation build, CAC verification is simulated in-app before publishing a plan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    if (acknowledged != true || !mounted) return;
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const VendorVerificationScreen()),
    );
    if (changed == true && mounted) {
      Provider.of<InvestmentProvider>(context, listen: false)
          .fetchInvestmentPlans();
    }
  }
}

class _InvestmentFilterPanel extends StatelessWidget {
  final bool isExpanded;
  final int planCount;
  final double? selectedRate;
  final int? selectedTenure;
  final double? selectedAmount;
  final bool hasActiveFilters;
  final VoidCallback onToggle;
  final ValueChanged<double?> onRateChanged;
  final ValueChanged<int?> onTenureChanged;
  final ValueChanged<double?> onAmountChanged;
  final VoidCallback onClear;

  const _InvestmentFilterPanel({
    required this.isExpanded,
    required this.planCount,
    required this.selectedRate,
    required this.selectedTenure,
    required this.selectedAmount,
    required this.hasActiveFilters,
    required this.onToggle,
    required this.onRateChanged,
    required this.onTenureChanged,
    required this.onAmountChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.borderColor),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryColor.withValues(alpha: 0.06),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD81B8A).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.tune_rounded,
                      color: Color(0xFFD81B8A), size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Filter investment plans',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$planCount matching ${planCount == 1 ? 'plan' : 'plans'}',
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                ),
                if (hasActiveFilters)
                  TextButton(
                    onPressed: onClear,
                    child: const Text('Reset', style: TextStyle(fontSize: 11)),
                  ),
                IconButton(
                  onPressed: onToggle,
                  icon: AnimatedRotation(
                    turns: isExpanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: const Icon(Icons.keyboard_arrow_down_rounded),
                  ),
                  color: AppTheme.primaryColor,
                  tooltip: isExpanded ? 'Collapse filters' : 'Expand filters',
                ),
              ],
            ),
            AnimatedCrossFade(
              firstChild: const SizedBox.shrink(),
              secondChild: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 14),
                  _FilterGroup<double>(
                    label: 'Interest rate',
                    value: selectedRate,
                    options: const [
                      _FilterOption(label: 'Any', value: null),
                      _FilterOption(label: '5%+', value: 5),
                      _FilterOption(label: '10%+', value: 10),
                      _FilterOption(label: '15%+', value: 15),
                    ],
                    onChanged: onRateChanged,
                  ),
                  const SizedBox(height: 12),
                  _FilterGroup<int>(
                    label: 'Tenure',
                    value: selectedTenure,
                    options: const [
                      _FilterOption(label: 'Any', value: null),
                      _FilterOption(label: '1 yr', value: 1),
                      _FilterOption(label: '2 yrs', value: 2),
                      _FilterOption(label: '3 yrs', value: 3),
                      _FilterOption(label: '5 yrs', value: 5),
                    ],
                    onChanged: onTenureChanged,
                  ),
                  const SizedBox(height: 12),
                  _FilterGroup<double>(
                    label: 'Entry amount',
                    value: selectedAmount,
                    options: const [
                      _FilterOption(label: 'Any', value: null),
                      _FilterOption(label: '< NGN 1M', value: 1000000),
                      _FilterOption(label: '< NGN 5M', value: 5000000),
                      _FilterOption(label: '< NGN 10M', value: 10000000),
                    ],
                    onChanged: onAmountChanged,
                  ),
                ],
              ),
              crossFadeState: isExpanded
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              duration: const Duration(milliseconds: 180),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoInvestmentMatches extends StatelessWidget {
  final VoidCallback onClear;

  const _NoInvestmentMatches({required this.onClear});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 110),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.borderColor),
        ),
        child: Column(
          children: [
            Icon(Icons.filter_alt_off_outlined,
                color: AppTheme.primaryColor.withValues(alpha: 0.72), size: 34),
            const SizedBox(height: 10),
            const Text(
              'No matching investment plans',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'Adjust the interest rate, tenure or amount filters to reveal more plans.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 11,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onClear,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Reset filters'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterOption<T> {
  final String label;
  final T? value;

  const _FilterOption({required this.label, required this.value});
}

class _FilterGroup<T> extends StatelessWidget {
  final String label;
  final T? value;
  final List<_FilterOption<T>> options;
  final ValueChanged<T?> onChanged;

  const _FilterGroup({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 10.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 7),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: options.map((option) {
              final selected = option.value == value;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  selected: selected,
                  label: Text(option.label),
                  onSelected: (_) => onChanged(option.value),
                  selectedColor: AppTheme.primaryColor,
                  backgroundColor: AppTheme.backgroundColor,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : AppTheme.textPrimary,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                  ),
                  side: BorderSide(
                    color:
                        selected ? AppTheme.primaryColor : AppTheme.borderColor,
                  ),
                  visualDensity: VisualDensity.compact,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _InvestmentPlanCard extends StatelessWidget {
  final dynamic plan;

  const _InvestmentPlanCard({required this.plan});

  @override
  Widget build(BuildContext context) {
    final returnRate = (plan.vendorRateMargin * 100).toStringAsFixed(1);
    final minInvestment = plan.minUnitPrice * plan.minUnits;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.07),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => InvestmentDetailScreen(plan: plan),
              ),
            );
          },
          borderRadius: BorderRadius.circular(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (plan.images.isNotEmpty)
                ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(16)),
                  child: Stack(
                    children: [
                      Image.network(
                        plan.images.first,
                        height: 160,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _placeholderImage(),
                      ),
                      Positioned(
                        right: 12,
                        top: 12,
                        child: _RateBadge(text: '$returnRate% APR'),
                      ),
                    ],
                  ),
                )
              else
                _placeholderImage(),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            plan.name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ),
                        if (plan.images.isEmpty)
                          _RateBadge(text: '$returnRate% APR'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      plan.description,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 14,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(Icons.business_outlined,
                            size: 16, color: AppTheme.textSecondary),
                        const SizedBox(width: 6),
                        Text(
                          plan.vendorName,
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _InfoChip(
                            icon: Icons.account_balance_wallet_outlined,
                            label: 'Min. Investment',
                            value: '₦${_formatNumber(minInvestment)}',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _InfoChip(
                            icon: Icons.calendar_today_outlined,
                            label: 'Term',
                            value:
                                '${plan.termYearsMin}-${plan.termYearsMax} yrs',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _placeholderImage() {
    return Container(
      height: 160,
      decoration: const BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: const Center(
        child: Icon(Icons.trending_up_rounded,
            size: 64, color: AppTheme.textSecondary),
      ),
    );
  }

  String _formatNumber(double number) {
    return _compactAmount(number);
  }
}

class _RateBadge extends StatelessWidget {
  final String text;

  const _RateBadge({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFD81B8A),
        borderRadius: BorderRadius.circular(99),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFD81B8A).withValues(alpha: 0.26),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}

String _compactAmount(double number) {
  if (number >= 1000000000) {
    return '${(number / 1000000000).toStringAsFixed(1)}B';
  } else if (number >= 1000000) {
    return '${(number / 1000000).toStringAsFixed(1)}M';
  } else if (number >= 1000) {
    return '${(number / 1000).toStringAsFixed(0)}K';
  }
  return number.toStringAsFixed(0);
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoChip({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: const Color(0xFFD81B8A)),
              const SizedBox(width: 4),
              Text(
                label,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
