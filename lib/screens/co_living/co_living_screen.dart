import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../models/marketplace_listing.dart';
import '../../providers/co_living_provider.dart';
import '../../providers/marketplace_provider.dart';
import '../../widgets/app_bottom_nav.dart';
import '../marketplace/listing_detail_screen.dart';
import 'co_living_forum_screen.dart';
import 'co_living_inspection_screen.dart';
import 'co_living_request_screen.dart';

class CoLivingScreen extends StatefulWidget {
  const CoLivingScreen({super.key});

  @override
  State<CoLivingScreen> createState() => _CoLivingScreenState();
}

class _CoLivingScreenState extends State<CoLivingScreen> {
  static const _brandPink = Color(0xFFD81B8A);
  static final _amountFormat = NumberFormat.decimalPattern();
  String? _clientClassFilter;
  String? _clientCategoryFilter;
  String? _clientAgeRangeFilter;
  String? _clientReligionFilter;
  String? _clientEthnicityFilter;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<MarketplaceProvider>(context, listen: false);
      if (provider.listings.isEmpty) provider.fetchListings();
      final coLiving = Provider.of<CoLivingProvider>(context, listen: false);
      coLiving.fetchJoinedListings();
      coLiving.fetchRequestCounts();
    });
  }

  @override
  Widget build(BuildContext context) {
    final marketplace = Provider.of<MarketplaceProvider>(context);
    final coLiving = Provider.of<CoLivingProvider>(context);
    final coLivingListings =
        marketplace.listings.where(_isCoLivingListing).toList();
    final rentListings =
        coLivingListings.where(_matchesListerCriteria).toList();

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Co-Living'),
        backgroundColor: AppTheme.backgroundColor,
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: -1),
      body: RefreshIndicator(
        color: AppTheme.primaryColor,
        onRefresh: () async {
          await marketplace.fetchListings();
          await coLiving.fetchJoinedListings();
          await coLiving.fetchRequestCounts();
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
          children: [
            _hero(),
            const SizedBox(height: 16),
            Row(
              children: [
                _metric(
                  'Matching apartments',
                  '${rentListings.length}/${coLivingListings.length}',
                ),
                const SizedBox(width: 10),
                _metric('Mode', 'Pair + Save'),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Available rent listings',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: _showListerCriteriaFilters,
                  icon: Badge(
                    isLabelVisible: _activeFilterCount > 0,
                    label: Text(_activeFilterCount.toString()),
                    child: const Icon(Icons.tune_rounded, size: 18),
                  ),
                  label: const Text('Filter'),
                  style: TextButton.styleFrom(
                    foregroundColor: _brandPink,
                    textStyle: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (_activeFilterCount > 0) ...[
              _activeFiltersBanner(),
              const SizedBox(height: 10),
            ],
            if (marketplace.isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child:
                      CircularProgressIndicator(color: AppTheme.primaryColor),
                ),
              )
            else if (rentListings.isEmpty)
              _emptyState()
            else
              ...rentListings.map(_apartmentCard),
          ],
        ),
      ),
    );
  }

  Widget _hero() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.22),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.diversity_3_rounded, color: _brandPink, size: 34),
          SizedBox(height: 14),
          Text(
            'Find people. Pick a rent. Live & Save together.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              height: 1.15,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Connect with compatible occupants, select an apartment and use a property forum to coordinate rent savings.',
            style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.45),
          ),
        ],
      ),
    );
  }

  Widget _metric(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(
                    color: AppTheme.textSecondary, fontSize: 10)),
            const SizedBox(height: 4),
            Text(value,
                style: const TextStyle(
                    color: AppTheme.primaryColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _apartmentCard(MarketplaceListing listing) {
    final hasJoined =
        Provider.of<CoLivingProvider>(context).joinedListingIds.contains(
              listing.id,
            );

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
            child: GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ListingDetailScreen(listingId: listing.id),
                ),
              ),
              child: listing.primaryImage.isEmpty
                  ? Container(
                      height: 150,
                      color: AppTheme.borderColor,
                      child: const Center(child: Icon(Icons.apartment_rounded)),
                    )
                  : Image.network(
                      listing.primaryImage,
                      height: 150,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  listing.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 7),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined,
                        size: 15, color: AppTheme.textSecondary),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        listing.location,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: AppTheme.textSecondary, fontSize: 11),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _tag(
                      'Needs ${_occupantsRequired(listing)} occupants',
                      Icons.group_add_outlined,
                    ),
                    _tag(
                      '${Provider.of<CoLivingProvider>(context).requestCountsByListing[listing.id] ?? 0} applied',
                      Icons.how_to_reg_outlined,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _formatRent(listing),
                        style: const TextStyle(
                          color: AppTheme.primaryColor,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (hasJoined)
                      OutlinedButton(
                        onPressed: () => _openForum(listing),
                        child: const Text('Forum'),
                      )
                    else
                      OutlinedButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                CoLivingInspectionScreen(listing: listing),
                          ),
                        ),
                        child: const Text('Inspect'),
                      ),
                    const SizedBox(width: 8),
                    if (!hasJoined)
                      ElevatedButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                CoLivingRequestScreen(listing: listing),
                          ),
                        ).then((_) {
                          if (mounted) {
                            Provider.of<CoLivingProvider>(context,
                                    listen: false)
                                .fetchJoinedListings();
                          }
                        }),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _brandPink,
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                        ),
                        child: const Text('Join'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        _activeFilterCount == 0
            ? 'No active rent listings are available for co-living yet.'
            : 'No apartments match the lister criteria you selected. Adjust your filters to see more options.',
        style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
      ),
    );
  }

  int get _activeFilterCount => [
        _clientClassFilter,
        _clientCategoryFilter,
        _clientAgeRangeFilter,
        _clientReligionFilter,
        _clientEthnicityFilter,
      ].whereType<String>().length;

  bool _matchesListerCriteria(MarketplaceListing listing) {
    return _listerAccepts(listing.targetClientClass, _clientClassFilter) &&
        _listerAccepts(listing.targetClientCategory, _clientCategoryFilter) &&
        _listerAccepts(listing.targetClientAgeRange, _clientAgeRangeFilter) &&
        _listerAccepts(listing.targetClientReligion, _clientReligionFilter) &&
        _listerAccepts(listing.targetClientEthnicity, _clientEthnicityFilter);
  }

  bool _listerAccepts(String? listerPreference, String? filter) {
    if (filter == null || filter.isEmpty) return true;
    final preference = (listerPreference ?? '').trim().toLowerCase();
    return preference.isEmpty ||
        preference == 'any' ||
        preference == filter.toLowerCase();
  }

  Widget _activeFiltersBanner() {
    final filters = <String>[
      if (_clientClassFilter != null) 'Class: $_clientClassFilter',
      if (_clientCategoryFilter != null) 'Category: $_clientCategoryFilter',
      if (_clientAgeRangeFilter != null) 'Age: $_clientAgeRangeFilter',
      if (_clientReligionFilter != null) 'Religion: $_clientReligionFilter',
      if (_clientEthnicityFilter != null) 'Ethnicity: $_clientEthnicityFilter',
    ];
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _brandPink.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Wrap(
        spacing: 7,
        runSpacing: 7,
        children: filters
            .map((filter) => Chip(
                  label: Text(filter),
                  visualDensity: VisualDensity.compact,
                  backgroundColor: Colors.white,
                  side: BorderSide(color: _brandPink.withValues(alpha: 0.25)),
                ))
            .toList(),
      ),
    );
  }

  Future<void> _showListerCriteriaFilters() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, sheetSetState) => Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.82,
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: ListView(
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.borderColor,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Find Your Match',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Choose your profile details. We will show apartments whose listers welcome that match.',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 18),
              _filterChoices(
                  'Client class',
                  _clientClassFilter,
                  const [
                    'Students',
                    'Professionals',
                    'Entrepreneurs',
                    'NYSC Members',
                    'Remote Workers'
                  ],
                  (value) => _setFilter(
                      sheetSetState, () => _clientClassFilter = value)),
              _filterChoices(
                  'Client category',
                  _clientCategoryFilter,
                  const ['Male', 'Female', 'Mixed', 'Couple', 'Family'],
                  (value) => _setFilter(
                      sheetSetState, () => _clientCategoryFilter = value)),
              _filterChoices(
                  'Age range',
                  _clientAgeRangeFilter,
                  const ['18-24', '25-34', '35-44', '45+'],
                  (value) => _setFilter(
                      sheetSetState, () => _clientAgeRangeFilter = value)),
              _filterChoices(
                  'Religion',
                  _clientReligionFilter,
                  const ['Christian', 'Muslim', 'Traditional'],
                  (value) => _setFilter(
                      sheetSetState, () => _clientReligionFilter = value)),
              _filterChoices(
                  'Ethnicity',
                  _clientEthnicityFilter,
                  const ['Yoruba', 'Igbo', 'Hausa', 'Other'],
                  (value) => _setFilter(
                      sheetSetState, () => _clientEthnicityFilter = value)),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _activeFilterCount == 0
                    ? null
                    : () {
                        setState(() {
                          _clientClassFilter = null;
                          _clientCategoryFilter = null;
                          _clientAgeRangeFilter = null;
                          _clientReligionFilter = null;
                          _clientEthnicityFilter = null;
                        });
                        sheetSetState(() {});
                      },
                child: const Text('Clear filters'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _setFilter(StateSetter sheetSetState, VoidCallback update) {
    setState(update);
    sheetSetState(() {});
  }

  Widget _filterChoices(
    String label,
    String? selected,
    List<String> options,
    ValueChanged<String?> onChanged,
  ) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: options
                  .map((option) => ChoiceChip(
                        label: Text(option),
                        selected: selected == option,
                        onSelected: (_) =>
                            onChanged(selected == option ? null : option),
                        selectedColor: _brandPink.withValues(alpha: 0.18),
                        side: BorderSide(
                          color: selected == option
                              ? _brandPink
                              : AppTheme.borderColor,
                        ),
                      ))
                  .toList(),
            ),
          ],
        ),
      );

  bool _isRentListing(MarketplaceListing listing) {
    final type = (listing.listingTypeName ?? '').toLowerCase();
    final period = (listing.pricePeriod ?? '').toLowerCase();
    return type.contains('rent') ||
        period.contains('month') ||
        listing.rawData['monthly_rent_amount'] != null;
  }

  bool _isCoLivingListing(MarketplaceListing listing) =>
      _isRentListing(listing) &&
      (listing.allowCoLivingOffers || listing.isSharedApartment);

  String _occupantsRequired(MarketplaceListing listing) {
    final min = listing.minCoLivers;
    final max = listing.maxCoLivers;
    if (min != null && max != null) return '$min-$max';
    if (max != null) return 'up to $max';
    if (min != null) return '$min+';
    return 'open';
  }

  Widget _tag(String label, IconData icon) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: _brandPink.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: _brandPink, size: 13),
            const SizedBox(width: 5),
            Text(label,
                style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 10,
                    fontWeight: FontWeight.w500)),
          ],
        ),
      );

  String _formatRent(MarketplaceListing listing) {
    final rawRent = listing.rawData['monthly_rent_amount'];
    final amount = rawRent is num
        ? rawRent.toDouble()
        : double.tryParse(rawRent?.toString() ?? '') ?? listing.price;
    return 'NGN ${_amountFormat.format(amount.round())}/mo';
  }

  Future<void> _openForum(MarketplaceListing listing) async {
    final coLiving = Provider.of<CoLivingProvider>(context, listen: false);
    final hasJoined = await coLiving.hasCurrentUserJoined(listing.id);
    if (!mounted) return;

    if (hasJoined) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CoLivingForumScreen(listing: listing),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Join this co-living request before viewing the forum.'),
        backgroundColor: AppTheme.primaryColor,
      ),
    );
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CoLivingRequestScreen(listing: listing),
      ),
    );
  }
}
