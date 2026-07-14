import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../config/theme.dart';
import '../../models/marketplace_listing.dart';
import '../../providers/marketplace_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_bottom_nav.dart';
import '../../services/paystack_service.dart';
import '../../services/location_condition_history_service.dart';
import '../../utils/app_feedback.dart';
import '../../widgets/compact_video_player.dart';
import '../../widgets/marketplace_countdown_timer.dart';
import '../co_living/co_living_inspection_screen.dart';
import 'virtual_tour_screen.dart';
import 'fullscreen_video_player.dart';
import 'marketplace_bid_forum_screen.dart';

class ListingDetailScreen extends StatefulWidget {
  final String listingId;
  const ListingDetailScreen({super.key, required this.listingId});

  @override
  State<ListingDetailScreen> createState() => _ListingDetailScreenState();
}

class _ListingDetailScreenState extends State<ListingDetailScreen> {
  MarketplaceListing? _listing;
  static const _moneyFields = {
    'monthly_rent_amount',
    'security_deposit',
    'lease_amount',
    'hourly_rate',
    'daily_rate',
    'weekly_rate',
    'caution_fee',
    'inspection_fee',
  };
  bool _loading = true;
  int _currentImageIndex = 0;
  final _pageCtrl = PageController();
  bool _showDepositOptions = false;
  int? _selectedPercentage;
  bool _processingPayment = false;
  bool _loadingDeposit = false;
  Map<String, dynamic>? _depositRecord;
  List<Map<String, dynamic>> _listingDeposits = [];
  bool _showLocationHistory = false;
  bool _loadingLocationHistory = false;
  LocationConditionHistory? _locationHistory;
  String? _locationHistoryError;
  final _locationHistoryService = LocationConditionHistoryService();
  final _paystackService = PaystackService();
  final _scrollController = ScrollController();
  bool _isScrolling = false;

  @override
  void initState() {
    super.initState();
    _load();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.offset > 50 && !_isScrolling) {
      setState(() => _isScrolling = true);
    } else if (_scrollController.offset <= 50 && _isScrolling) {
      setState(() => _isScrolling = false);
    }
  }

  Future<void> _load() async {
    final l = await Provider.of<MarketplaceProvider>(context, listen: false)
        .getListingById(widget.listingId);
    if (mounted) {
      setState(() {
        _listing = l;
        _loading = false;
      });
    }
    await _loadDepositRecord();
  }

  Future<void> _loadDepositRecord() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;
    if (mounted) setState(() => _loadingDeposit = true);

    try {
      final record = await Supabase.instance.client
          .from('marketplace_deposits')
          .select()
          .eq('listing_id', widget.listingId)
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();
      final deposits = await Supabase.instance.client
          .from('marketplace_deposits')
          .select()
          .eq('listing_id', widget.listingId)
          .eq('payment_status', 'completed')
          .order('amount', ascending: false);
      if (!mounted) return;
      final depositRows = List<Map<String, dynamic>>.from(deposits as List);
      if (record != null &&
          !depositRows.any((row) => row['id'] == record['id'])) {
        depositRows.insert(0, Map<String, dynamic>.from(record));
      }
      setState(() {
        _depositRecord = record;
        _listingDeposits = depositRows;
      });
    } catch (e) {
      debugPrint('Error loading marketplace deposit: $e');
    } finally {
      if (mounted) setState(() => _loadingDeposit = false);
    }
  }

  String _formatPrice(double price) {
    if (price >= 1000000000) {
      return '₦${(price / 1000000000).toStringAsFixed(1)}B';
    }
    if (price >= 1000000) return '₦${(price / 1000000).toStringAsFixed(1)}M';
    if (price >= 1000) return '₦${(price / 1000).toStringAsFixed(0)}K';
    return '₦${price.toStringAsFixed(0)}';
  }

  Widget _buildDepositSuccessCard() {
    final record = _depositRecord ?? const <String, dynamic>{};
    final amount = _number(record['amount']);
    final percentage = _number(record['percentage']).round();
    final status = (record['payment_status'] ?? 'completed').toString();
    final reference = (record['payment_reference'] ?? '').toString();

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFEFFAF2),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFBDE8C8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFF16A34A).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.verified_rounded,
                  color: Color(0xFF16A34A),
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Deposit secured',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Your payment has been recorded for this listing.',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 10.5,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _depositMetric(
                  'Amount paid',
                  _formatPrice(amount),
                  Icons.payments_outlined,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _depositMetric(
                  'Deposit size',
                  percentage > 0 ? '$percentage%' : '--',
                  Icons.pie_chart_outline_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _depositMetric(
                  'Status',
                  _titleCase(status),
                  Icons.check_circle_outline_rounded,
                ),
              ),
              if (reference.isNotEmpty) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: _depositMetric(
                    'Reference',
                    reference,
                    Icons.receipt_long_outlined,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _openBidderForum,
              icon: const Icon(Icons.forum_outlined, size: 16),
              label: const Text(
                'Open Bidder Forum',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.primaryColor,
                side: const BorderSide(color: AppTheme.primaryColor),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _depositMetric(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFDCF4E3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFFD81B8A), size: 16),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 9,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.primaryColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openBidderForum() {
    final listing = _listing;
    if (listing == null || _depositRecord == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MarketplaceBidForumScreen(
          listing: listing,
          initialCurrentDeposit: _depositRecord,
          initialDeposits: _listingDeposits,
        ),
      ),
    );
  }

  Future<void> _processDeposit() async {
    if (_listing == null || _selectedPercentage == null) return;

    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (auth.currentUser == null) {
      AppFeedback.show(context, 'Please sign in to make a deposit.',
          type: AppFeedbackType.error);
      return;
    }

    final email = auth.currentUser!.email;
    if (email.isEmpty) {
      AppFeedback.show(context, 'Email address is required for payment.',
          type: AppFeedbackType.error);
      return;
    }

    setState(() => _processingPayment = true);

    try {
      final amount = _listing!.price * (_selectedPercentage! / 100);

      final result = await _paystackService.makeDeposit(
        context: context,
        listingId: _listing!.id,
        amount: amount,
        percentage: _selectedPercentage!,
        email: email,
      );

      if (!mounted) return;

      if (result['success']) {
        AppFeedback.show(context, result['message'],
            type: AppFeedbackType.success);
        setState(() {
          _depositRecord = {
            'id': result['reference'],
            'listing_id': _listing!.id,
            'user_id': auth.currentUser!.id,
            'amount': result['amount'] ?? amount,
            'percentage': result['percentage'] ?? _selectedPercentage,
            'payment_reference': result['reference'],
            'payment_status': result['status'] ?? 'completed',
          };
          _listingDeposits = [
            Map<String, dynamic>.from(_depositRecord!),
            ..._listingDeposits.where((row) => row['id'] != result['reference'])
          ];
        });
        await _loadDepositRecord();

        setState(() {
          _showDepositOptions = false;
          _selectedPercentage = null;
        });
      } else {
        AppFeedback.show(context, result['message'],
            type: AppFeedbackType.error);
      }
    } catch (e) {
      if (!mounted) return;
      AppFeedback.show(context, 'Payment error: $e',
          type: AppFeedbackType.error);
    } finally {
      if (mounted) {
        setState(() => _processingPayment = false);
      }
    }
  }

  Future<void> _toggleLocationHistory(MarketplaceListing listing) async {
    final next = !_showLocationHistory;
    setState(() => _showLocationHistory = next);
    if (!next || _locationHistory != null || _loadingLocationHistory) return;
    await _loadLocationHistoryFor(listing);
  }

  Future<void> _loadLocationHistoryFor(MarketplaceListing listing) async {
    setState(() {
      _loadingLocationHistory = true;
      _locationHistoryError = null;
    });
    try {
      final result = await _locationHistoryService.fetch(
        listingId: listing.id,
        title: listing.title,
        location: listing.location,
        city: listing.city,
        state: listing.state,
      );
      if (!mounted) return;
      setState(() => _locationHistory = result);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _locationHistoryError =
            'Condition history could not be loaded. Please check your connection and try again.';
      });
      AppFeedback.show(
        context,
        'Location condition history could not be loaded right now.',
        type: AppFeedbackType.error,
      );
    } finally {
      if (mounted) setState(() => _loadingLocationHistory = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        body: Center(
            child: CircularProgressIndicator(color: AppTheme.primaryColor)),
      );
    }
    if (_listing == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Listing')),
        body: const Center(child: Text('Listing not found')),
      );
    }

    final l = _listing!;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Stack(
        children: [
          CustomScrollView(
            controller: _scrollController,
            slivers: [
              SliverToBoxAdapter(
                child: Stack(
                  children: [
                    ClipPath(
                      clipper: _CurvedBottomClipper(),
                      child: Container(
                        height: 340,
                        decoration: BoxDecoration(
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.15),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onTap: () {
                            if (l.images.isNotEmpty) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => VirtualTourScreen(
                                    images: l.images,
                                    listingTitle: l.title,
                                  ),
                                ),
                              );
                            }
                          },
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              l.images.isNotEmpty
                                  ? PageView.builder(
                                      controller: _pageCtrl,
                                      itemCount: l.images.length,
                                      physics: const BouncingScrollPhysics(),
                                      onPageChanged: (i) => setState(
                                          () => _currentImageIndex = i),
                                      itemBuilder: (_, i) => AnimatedBuilder(
                                        animation: _pageCtrl,
                                        builder: (context, child) {
                                          double value = 0.0;
                                          if (_pageCtrl
                                              .position.haveDimensions) {
                                            value = i - (_pageCtrl.page ?? 0);
                                          }

                                          double scale = 1.0 -
                                              (value.abs() * 0.15)
                                                  .clamp(0.0, 0.15);
                                          double opacity = 1.0 -
                                              (value.abs() * 0.3)
                                                  .clamp(0.0, 0.3);
                                          double offset =
                                              value * 50;

                                          return Transform.translate(
                                            offset: Offset(offset, 0),
                                            child: Transform.scale(
                                              scale: scale,
                                              child: Opacity(
                                                opacity: opacity,
                                                child: Image.network(
                                                  l.images[i].imageUrl,
                                                  fit: BoxFit.cover,
                                                  width: double.infinity,
                                                  errorBuilder: (_, __, ___) =>
                                                      _imgPlaceholder(),
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    )
                                  : _imgPlaceholder(),

                              Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.black.withValues(alpha: 0.3),
                                      Colors.transparent,
                                      Colors.black.withValues(alpha: 0.5),
                                    ],
                                    stops: const [0.0, 0.5, 1.0],
                                  ),
                                ),
                              ),

                              if (l.images.length > 1)
                                Positioned(
                                  bottom: 30,
                                  left: 0,
                                  right: 0,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: List.generate(
                                      l.images.length,
                                      (i) => AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 300),
                                        margin: const EdgeInsets.symmetric(
                                            horizontal: 3),
                                        width: i == _currentImageIndex ? 24 : 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          gradient: i == _currentImageIndex
                                              ? const LinearGradient(
                                                  colors: [
                                                    Color(0xFFD81B8A),
                                                    Color(0xFFFF69B4),
                                                  ],
                                                )
                                              : null,
                                          color: i == _currentImageIndex
                                              ? null
                                              : Colors.white
                                                  .withValues(alpha: 0.5),
                                          borderRadius:
                                              BorderRadius.circular(4),
                                          boxShadow: i == _currentImageIndex
                                              ? [
                                                  BoxShadow(
                                                    color:
                                                        const Color(0xFFD81B8A)
                                                            .withValues(
                                                                alpha: 0.5),
                                                    blurRadius: 8,
                                                    offset: const Offset(0, 2),
                                                  ),
                                                ]
                                              : null,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                              if (l.isFeatured)
                                Positioned(
                                  top: 60,
                                  right: 16,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [
                                          Color(0xFFD81B8A),
                                          Color(0xFFFF69B4)
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(20),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFFD81B8A)
                                              .withValues(alpha: 0.5),
                                          blurRadius: 12,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.star_rounded,
                                            color: Colors.white, size: 14),
                                        SizedBox(width: 4),
                                        Text('Featured',
                                            style: TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 11)),
                                      ],
                                    ),
                                  ),
                                ),

                              Positioned(
                                left: 16,
                                bottom: 36,
                                child: _imagePriceBadge(l),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.95),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.15),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: IconButton(
                                icon: const Icon(Icons.arrow_back_ios_new,
                                    color: AppTheme.primaryColor, size: 18),
                                onPressed: () => Navigator.pop(context),
                              ),
                            ),
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.95),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.15),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: IconButton(
                                icon: const Icon(Icons.share_rounded,
                                    color: AppTheme.primaryColor, size: 18),
                                onPressed: () {
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    if (!_isScrolling &&
                        l.videoUrl != null &&
                        l.videoUrl!.isNotEmpty)
                      Positioned(
                        bottom: 40,
                        right: 16,
                        child: CompactVideoPlayer(
                          videoUrl: l.videoUrl!,
                          isPlaying: !_isScrolling,
                          onTap: () {
                            Navigator.push(
                              context,
                              PageRouteBuilder(
                                pageBuilder:
                                    (context, animation, secondaryAnimation) =>
                                        FullscreenVideoPlayer(
                                  videoUrl: l.videoUrl!,
                                  listingTitle: l.title,
                                ),
                                transitionsBuilder: (context, animation,
                                    secondaryAnimation, child) {
                                  return FadeTransition(
                                    opacity: animation,
                                    child: child,
                                  );
                                },
                                transitionDuration:
                                    const Duration(milliseconds: 400),
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),

              SliverToBoxAdapter(
                child: Transform.translate(
                  offset: const Offset(0, -30),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        margin: const EdgeInsets.all(12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 10,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (l.listingTypeName != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      AppTheme.primaryColor
                                          .withValues(alpha: 0.15),
                                      const Color(0xFFD81B8A)
                                          .withValues(alpha: 0.15),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  l.listingTypeName!,
                                  style: const TextStyle(
                                    color: AppTheme.primaryColor,
                                    fontWeight: FontWeight.w500,
                                    fontSize: 10,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 10),

                            Text(
                              l.title,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textPrimary,
                                height: 1.3,
                              ),
                            ),
                            const SizedBox(height: 10),

                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        AppTheme.primaryColor
                                            .withValues(alpha: 0.1),
                                        const Color(0xFFD81B8A)
                                            .withValues(alpha: 0.1),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(Icons.location_on,
                                      color: Color(0xFFD81B8A), size: 16),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        l.location,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: AppTheme.textPrimary,
                                        ),
                                      ),
                                      if (l.city != null || l.state != null)
                                        Text(
                                          [l.city, l.state]
                                              .whereType<String>()
                                              .join(', '),
                                          style: const TextStyle(
                                            fontSize: 10,
                                            color: AppTheme.textSecondary,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),

                            _marketActionRow(l),
                          ],
                        ),
                      ),

                      _buildSection(
                        'Property Details',
                        Icons.home_outlined,
                        child: Column(
                          children: [
                            if (l.bedrooms != null ||
                                l.bathrooms != null ||
                                l.areaSqft != null)
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      AppTheme.primaryColor
                                          .withValues(alpha: 0.05),
                                      const Color(0xFFD81B8A)
                                          .withValues(alpha: 0.05),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceAround,
                                  children: [
                                    if (l.bedrooms != null)
                                      _specItem(Icons.bed_outlined,
                                          '${l.bedrooms}', 'Bedrooms'),
                                    if (l.bathrooms != null)
                                      _specItem(Icons.bathtub_outlined,
                                          '${l.bathrooms}', 'Bathrooms'),
                                    if (l.areaSqft != null)
                                      _specItem(
                                          Icons.square_foot_outlined,
                                          l.areaSqft!.toStringAsFixed(0),
                                          'Sq.ft'),
                                  ],
                                ),
                              ),
                            const SizedBox(height: 12),

                            if (l.propertyTypeName != null)
                              _detailRow('Property Type', l.propertyTypeName!),
                            if (l.categoryName != null)
                              _detailRow('Category', l.categoryName!),
                            if (l.furnishingStatus != null)
                              _detailRow('Furnishing', l.furnishingStatus!),
                          ],
                        ),
                      ),

                      _buildSection(
                        'Description',
                        Icons.description_outlined,
                        child: Text(
                          l.description,
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12,
                            height: 1.6,
                          ),
                        ),
                      ),

                      _buildLocationConditionSection(l),

                      _buildBiddingSection(l),

                      ..._buildMarketplaceSchemaSections(l),

                      if (l.amenities.isNotEmpty)
                        _buildSection(
                          'Amenities',
                          Icons.check_circle_outline,
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: l.amenities
                                .map((a) => Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            Colors.white,
                                            AppTheme.primaryColor
                                                .withValues(alpha: 0.02),
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                            color: AppTheme.primaryColor
                                                .withValues(alpha: 0.2)),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.check_circle,
                                            size: 13,
                                            color: Color(0xFFD81B8A),
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            a,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: AppTheme.textPrimary,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ))
                                .toList(),
                          ),
                        ),

                      _buildSection(
                        'Make a Deposit',
                        Icons.account_balance_wallet,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (_depositRecord != null)
                              _buildDepositSuccessCard()
                            else if (_loadingDeposit)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 4),
                                child: LinearProgressIndicator(
                                  minHeight: 3,
                                  color: Color(0xFFD81B8A),
                                  backgroundColor: AppTheme.backgroundColor,
                                ),
                              )
                            else
                              const Text(
                                'Secure your property with a deposit',
                                style: TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  setState(() => _showDepositOptions =
                                      !_showDepositOptions);
                                },
                                icon: Icon(
                                  _showDepositOptions
                                      ? Icons.expand_less
                                      : Icons.account_balance_wallet,
                                  size: 16,
                                ),
                                label: Text(
                                  _showDepositOptions
                                      ? 'Hide Deposit Options'
                                      : _depositRecord == null
                                          ? 'Show Deposit Options'
                                          : 'Add Another Deposit',
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFD81B8A),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      if (_showDepositOptions)
                        Container(
                          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 10,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          AppTheme.primaryColor
                                              .withValues(alpha: 0.15),
                                          const Color(0xFFD81B8A)
                                              .withValues(alpha: 0.15),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                        Icons.account_balance_wallet,
                                        color: Color(0xFFD81B8A),
                                        size: 16),
                                  ),
                                  const SizedBox(width: 10),
                                  const Expanded(
                                    child: Text(
                                      'Select Deposit Amount',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () => setState(() {
                                      _showDepositOptions = false;
                                      _selectedPercentage = null;
                                    }),
                                    icon: const Icon(Icons.close,
                                        size: 18,
                                        color: AppTheme.textSecondary),
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate:
                                    const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 3,
                                  crossAxisSpacing: 7,
                                  mainAxisSpacing: 7,
                                  childAspectRatio: 1.95,
                                ),
                                itemCount: 9,
                                itemBuilder: (context, index) {
                                  final percentage = (index + 1) * 10;
                                  final amount = l.price * (percentage / 100);
                                  final isSelected =
                                      _selectedPercentage == percentage;

                                  return GestureDetector(
                                    onTap: () => setState(
                                        () => _selectedPercentage = percentage),
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 200),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 7),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? AppTheme.primaryColor
                                            : Colors.white,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: isSelected
                                              ? const Color(0xFFD81B8A)
                                              : AppTheme.borderColor,
                                          width: isSelected ? 1.4 : 1,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: (isSelected
                                                    ? AppTheme.primaryColor
                                                    : Colors.black)
                                                .withValues(
                                                    alpha: isSelected
                                                        ? 0.18
                                                        : 0.04),
                                            blurRadius: isSelected ? 12 : 8,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 26,
                                            height: 26,
                                            decoration: BoxDecoration(
                                              color: isSelected
                                                  ? const Color(0xFFD81B8A)
                                                  : const Color(0xFFD81B8A)
                                                      .withValues(alpha: 0.10),
                                              borderRadius:
                                                  BorderRadius.circular(9),
                                            ),
                                            child: Icon(
                                              isSelected
                                                  ? Icons.check_rounded
                                                  : Icons.savings_outlined,
                                              size: 15,
                                              color: isSelected
                                                  ? Colors.white
                                                  : const Color(0xFFD81B8A),
                                            ),
                                          ),
                                          const SizedBox(width: 7),
                                          Expanded(
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  '$percentage%',
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w600,
                                                    color: isSelected
                                                        ? Colors.white
                                                        : AppTheme.primaryColor,
                                                  ),
                                                ),
                                                const SizedBox(height: 1),
                                                Text(
                                                  _formatPrice(amount),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 9.5,
                                                    color: isSelected
                                                        ? Colors.white
                                                            .withValues(
                                                                alpha: 0.74)
                                                        : AppTheme
                                                            .textSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                              if (_selectedPercentage != null) ...[
                                const SizedBox(height: 14),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryColor,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                        color: const Color(0xFFD81B8A)),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppTheme.primaryColor
                                            .withValues(alpha: 0.16),
                                        blurRadius: 14,
                                        offset: const Offset(0, 7),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 36,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFD81B8A),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: const Icon(
                                          Icons.account_balance_wallet_rounded,
                                          color: Colors.white,
                                          size: 18,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Selected deposit',
                                              style: TextStyle(
                                                fontSize: 10,
                                                color: Colors.white
                                                    .withValues(alpha: 0.72),
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              _formatPrice(l.price *
                                                  (_selectedPercentage! / 100)),
                                              style: const TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.w500,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 9, vertical: 5),
                                        decoration: BoxDecoration(
                                          color: Colors.white
                                              .withValues(alpha: 0.12),
                                          borderRadius:
                                              BorderRadius.circular(99),
                                        ),
                                        child: Text(
                                          '$_selectedPercentage%',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: _processingPayment
                                        ? null
                                        : _processDeposit,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFFD81B8A),
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 14),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    icon: _processingPayment
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              color: Colors.white,
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : const Icon(Icons.payment, size: 16),
                                    label: Text(
                                      _processingPayment
                                          ? 'Processing...'
                                          : 'Pay Deposit',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),

                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 2), // Market tab
    );
  }

  Widget _buildSection(String title, IconData icon, {required Widget child}) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.primaryColor.withValues(alpha: 0.15),
                      const Color(0xFFD81B8A).withValues(alpha: 0.15),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: const Color(0xFFD81B8A), size: 16),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _imagePriceBadge(MarketplaceListing listing) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          width: 165,
          padding: const EdgeInsets.fromLTRB(13, 10, 13, 11),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.01),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.01),
                blurRadius: 20,
                offset: const Offset(0, 9),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.14),
                  ),
                ),
                child: const Icon(
                  Icons.payments_outlined,
                  color: Colors.white,
                  size: 17,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            listing.pricePeriod ?? 'Price',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.72),
                              fontSize: 9.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: Color(0xFFD81B8A),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _formatPrice(listing.price),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        height: 1.0,
                      ),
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

  Widget _marketActionRow(MarketplaceListing listing) {
    final hasTimer =
        listing.hasActiveUrgencyTimer && listing.countdownEndsAt != null;
    return SizedBox(
      height: 64,
      child: Row(
        children: [
          if (hasTimer)
            Expanded(
              child: MarketplaceCountdownTimer(
                endAt: listing.countdownEndsAt!,
                label: listing.urgencyLabel,
                variant: MarketplaceCountdownVariant.detail,
              ),
            )
          else
            Expanded(
              child: _statusPill(
                icon: Icons.gavel_outlined,
                label: 'Bidding',
                value: _biddingStatus(listing),
              ),
            ),
          const SizedBox(width: 10),
          SizedBox(
            width: 124,
            height: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CoLivingInspectionScreen(listing: listing),
                ),
              ),
              icon: const Icon(Icons.fact_check_outlined, size: 16),
              label: const Text(
                'Inspect',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD81B8A),
                foregroundColor: Colors.white,
                elevation: 8,
                shadowColor: const Color(0xFFD81B8A).withValues(alpha: 0.25),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusPill({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      constraints: const BoxConstraints(minHeight: 58),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD81B8A), width: 1),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFFD81B8A), size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.70),
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBiddingSection(MarketplaceListing listing) {
    return _buildSection(
      'Bidding Information',
      Icons.gavel_outlined,
      child: Row(
        children: [
          Expanded(
            child: _bidMetric(
              'Bidding status',
              _biddingStatus(listing),
              Icons.timeline_rounded,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _bidMetric(
              'Highest bid',
              _highestBidText(listing),
              Icons.emoji_events_outlined,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationConditionSection(MarketplaceListing listing) {
    return _buildSection(
      'Location Condition History',
      Icons.water_drop_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Check public reports around rainy season, flooding, drainage, road access and dry-season condition signals for this location.',
            style: TextStyle(
              color: AppTheme.textSecondary.withValues(alpha: 0.92),
              fontSize: 11,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _loadingLocationHistory
                  ? null
                  : () => _toggleLocationHistory(listing),
              icon: Icon(
                _showLocationHistory
                    ? Icons.expand_less_rounded
                    : Icons.travel_explore_rounded,
                size: 17,
              ),
              label: Text(
                _showLocationHistory
                    ? 'Hide Condition History'
                    : 'Check Location History',
                style:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.primaryColor,
                side: const BorderSide(color: AppTheme.primaryColor),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          if (_showLocationHistory) ...[
            const SizedBox(height: 14),
            if (_loadingLocationHistory)
              _locationHistoryLoadingCard()
            else if (_locationHistoryError != null)
              _locationHistoryErrorCard(listing)
            else if (_locationHistory != null)
              _locationHistoryResults(_locationHistory!),
          ],
        ],
      ),
    );
  }

  Widget _locationHistoryLoadingCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: const Row(
        children: [
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Color(0xFFD81B8A),
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Searching public condition reports...',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  Widget _locationHistoryErrorCard(MarketplaceListing listing) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F7),
        borderRadius: BorderRadius.circular(14),
        border:
            Border.all(color: const Color(0xFFD81B8A).withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _locationHistoryError!,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 11,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: () {
              setState(() {
                _locationHistory = null;
                _locationHistoryError = null;
              });
              _loadLocationHistoryFor(listing);
            },
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('Try again'),
          ),
        ],
      ),
    );
  }

  Widget _locationHistoryResults(LocationConditionHistory history) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.primaryColor,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: const Color(0xFFD81B8A)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.insights_rounded,
                      color: Color(0xFFD81B8A), size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      history.fromCache
                          ? 'Cached public condition scan'
                          : 'Latest public condition scan',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                history.summary,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.76),
                  fontSize: 11,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (history.reports.isEmpty)
          const Text(
            'No public reports were found for this exact location search.',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 11),
          )
        else
          ...history.reports.take(8).map(_locationReportTile),
      ],
    );
  }

  Widget _locationReportTile(LocationConditionReport report) {
    final date = report.publishedAt == null
        ? 'Recent web report'
        : '${report.publishedAt!.day}/${report.publishedAt!.month}/${report.publishedAt!.year}';
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFD81B8A).withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  report.seasonSignal,
                  style: const TextStyle(
                    color: Color(0xFFD81B8A),
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                date,
                style:
                    const TextStyle(color: AppTheme.textSecondary, fontSize: 9),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            report.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            report.source,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => _openExternalUrl(report.url),
              icon: const Icon(Icons.open_in_new_rounded, size: 14),
              label: const Text(
                'Open report',
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openExternalUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Widget _bidMetric(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFFD81B8A), size: 18),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppTheme.primaryColor,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildMarketplaceSchemaSections(MarketplaceListing listing) {
    const sections = <_MarketplaceDetailSection>[
      _MarketplaceDetailSection(
        'Listing Overview',
        Icons.assignment_outlined,
        ['listing_type', 'property_type', 'category', 'country', 'is_featured'],
      ),
      _MarketplaceDetailSection(
        'Pricing Terms',
        Icons.payments_outlined,
        [
          'currency',
          'price_period',
          'monthly_rent_amount',
          'security_deposit',
          'utilities_included',
          'payment_frequency',
          'minimum_rental_period',
          'lease_amount',
          'lease_duration',
          'renewal_terms',
        ],
      ),
      _MarketplaceDetailSection(
        'Lister Terms and Inspection',
        Icons.rule_folder_outlined,
        [
          'lister_terms',
          'lister_terms_pdf_url',
          'inspection_fee',
          'inspection_period',
          'allow_co_living_offers',
        ],
      ),
      _MarketplaceDetailSection(
        'Co-Living Client Preferences',
        Icons.diversity_3_outlined,
        [
          'min_co_livers',
          'max_co_livers',
          'target_client_class',
          'target_client_category',
          'target_client_age_range',
          'target_client_religion',
          'target_client_ethnicity',
        ],
      ),
      _MarketplaceDetailSection(
        'Building Specifications',
        Icons.foundation_outlined,
        [
          'property_condition',
          'property_size',
          'area_sqft',
          'area_sqm',
          'year_of_construction',
          'bedrooms',
          'bathrooms',
          'toilets',
          'kitchen_size',
          'dining_room',
          'balcony_terrace',
          'furnishing_status',
          'parking_spaces',
          'pet_friendly',
          'appliances_included',
          'property_usage_type',
          'total_floors',
          'floor_number',
        ],
      ),
      _MarketplaceDetailSection(
        'Commercial and Safety',
        Icons.business_center_outlined,
        [
          'office_rooms',
          'conference_rooms',
          'internet_available',
          'power_supply',
          'loading_dock',
          'storage_space',
          'accessibility_features',
          'fire_safety_features',
          'security_features',
        ],
      ),
      _MarketplaceDetailSection(
        'Land and Location Access',
        Icons.terrain_outlined,
        [
          'land_type',
          'title_document',
          'topography',
          'water_access',
          'electricity_access',
          'fence_boundary_status',
          'road_access',
          'soil_type',
          'proximity_to_amenities',
          'neighbourhood_features',
        ],
      ),
    ];

    return sections
        .map((section) => _buildSchemaSection(listing, section))
        .whereType<Widget>()
        .toList();
  }

  Widget? _buildSchemaSection(
    MarketplaceListing listing,
    _MarketplaceDetailSection section,
  ) {
    final rows = section.fields
        .map((field) => _SchemaDisplayRow(
              field,
              _labelForField(field),
              _valueForField(listing, field),
            ))
        .where((entry) => entry.value != null)
        .toList();
    if (rows.isEmpty) return null;

    return _buildSection(
      section.title,
      section.icon,
      child: Column(
        children: rows
            .map((entry) => entry.field == 'lister_terms_pdf_url'
                ? _pdfDocumentTile(entry.value!)
                : _detailRow(entry.label, entry.value!))
            .toList(),
      ),
    );
  }

  String? _valueForField(MarketplaceListing listing, String field) {
    return switch (field) {
      'listing_type' => listing.listingTypeName,
      'property_type' => listing.propertyTypeName,
      'category' => listing.categoryName,
      _ => _formatRawField(field, listing.rawData[field]),
    };
  }

  String _biddingStatus(MarketplaceListing listing) {
    if (_completedDeposits.isNotEmpty || _depositRecord != null) {
      return 'Active';
    }
    final raw = listing.rawData;
    final explicit = raw['bidding_status'] ??
        raw['bid_status'] ??
        raw['auction_status'] ??
        raw['bidding_state'];
    if (explicit != null && explicit.toString().trim().isNotEmpty) {
      return _titleCase(explicit.toString());
    }
    final enabled = raw['bidding_enabled'] ??
        raw['is_bidding_enabled'] ??
        raw['accepts_bids'] ??
        raw['auction_enabled'];
    if (_truthy(enabled)) return 'Open';
    return 'Not active';
  }

  String _highestBidText(MarketplaceListing listing) {
    final completed = _completedDeposits;
    if (completed.isNotEmpty) {
      final highest = completed
          .map((row) => _number(row['amount']))
          .fold<double>(0, (max, value) => value > max ? value : max);
      if (highest > 0) return _formatPrice(highest);
    }
    if (_depositRecord != null) {
      final amount = _number(_depositRecord!['amount']);
      if (amount > 0) return _formatPrice(amount);
    }
    final raw = listing.rawData;
    final value = _numberValue(raw['highest_bid'] ??
        raw['highest_bid_amount'] ??
        raw['current_highest_bid'] ??
        raw['top_bid'] ??
        raw['max_bid']);
    if (value == null || value <= 0) return 'No bids yet';
    return _formatPrice(value);
  }

  List<Map<String, dynamic>> get _completedDeposits => _listingDeposits
      .where((row) =>
          (row['payment_status'] ?? '').toString().toLowerCase() == 'completed')
      .toList();

  bool _truthy(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      return normalized == 'true' ||
          normalized == 'yes' ||
          normalized == '1' ||
          normalized == 'open' ||
          normalized == 'active';
    }
    return false;
  }

  double? _numberValue(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) {
      return double.tryParse(value.replaceAll(',', '').trim());
    }
    return null;
  }

  double _number(dynamic value) => _numberValue(value) ?? 0;

  String _titleCase(String value) {
    final clean = value.replaceAll('_', ' ').trim();
    if (clean.isEmpty) return clean;
    return clean
        .split(RegExp(r'\s+'))
        .map((word) => word.isEmpty
            ? word
            : '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}')
        .join(' ');
  }

  String? _formatRawField(String field, dynamic value) {
    if (value == null) return null;
    if (value is String && value.trim().isEmpty) return null;
    if (value is List && value.isEmpty) return null;
    if (value is Map && value.isEmpty) return null;

    if (value is bool) return value ? 'Yes' : 'No';
    if (value is List) return value.map((item) => item.toString()).join(', ');
    if (value is Map) {
      return value.values.map((item) => item.toString()).join(', ');
    }
    if (value is num && _moneyFields.contains(field)) {
      return _formatPrice(value.toDouble());
    }

    final text = value.toString();
    if (field.endsWith('_at') && DateTime.tryParse(text) != null) {
      final date = DateTime.parse(text).toLocal();
      return '${date.day}/${date.month}/${date.year}';
    }
    return _humanizeValue(text);
  }

  String _labelForField(String field) {
    const labels = {
      'area_sqft': 'Area Sqft',
      'area_sqm': 'Area Sqm',
      'price_period': 'Price Period',
      'monthly_rent_amount': 'Monthly Rent',
      'security_deposit': 'Security Deposit',
      'utilities_included': 'Utilities Included',
      'payment_frequency': 'Payment Frequency',
      'minimum_rental_period': 'Minimum Rental Period',
      'lease_amount': 'Lease Amount',
      'lease_duration': 'Lease Duration',
      'renewal_terms': 'Renewal Terms',
      'lister_terms': 'Lister T&Cs',
      'lister_terms_pdf_url': 'T&Cs PDF',
      'inspection_fee': 'Inspection Fee',
      'inspection_period': 'Inspection Period',
      'allow_co_living_offers': 'Accepts Co-Living Offers',
      'min_co_livers': 'Minimum Co-Livers',
      'max_co_livers': 'Maximum Co-Livers',
      'target_client_class': 'Client Class',
      'target_client_category': 'Client Category',
      'target_client_age_range': 'Age Range',
      'target_client_religion': 'Religion',
      'target_client_ethnicity': 'Ethnicity',
      'hourly_rate': 'Hourly Rate',
      'daily_rate': 'Daily Rate',
      'weekly_rate': 'Weekly Rate',
      'check_in_time': 'Check In',
      'check_out_time': 'Check Out',
      'minimum_stay_duration': 'Minimum Stay',
      'maximum_stay_duration': 'Maximum Stay',
      'minimum_booking_duration': 'Minimum Booking',
      'maximum_booking_duration': 'Maximum Booking',
      'cancellation_policy': 'Cancellation Policy',
      'caution_fee': 'Caution Fee',
      'year_of_construction': 'Year Built',
      'dining_room': 'Dining Room',
      'balcony_terrace': 'Balcony / Terrace',
      'furnishing_status': 'Furnishing',
      'parking_spaces': 'Parking Spaces',
      'pet_friendly': 'Pet Friendly',
      'appliances_included': 'Appliances',
      'property_usage_type': 'Usage Type',
      'office_rooms': 'Office Rooms',
      'conference_rooms': 'Conference Rooms',
      'internet_available': 'Internet Available',
      'power_supply': 'Power Supply',
      'loading_dock': 'Loading Dock',
      'storage_space': 'Storage Space',
      'accessibility_features': 'Accessibility',
      'fire_safety_features': 'Fire Safety',
      'title_document': 'Title Document',
      'water_access': 'Water Access',
      'electricity_access': 'Electricity Access',
      'fence_boundary_status': 'Fence / Boundary',
      'road_access': 'Road Access',
      'soil_type': 'Soil Type',
      'proximity_to_amenities': 'Nearby Amenities',
      'neighbourhood_features': 'Neighbourhood',
      'has_virtual_tour': 'Virtual Tour',
      'virtual_tour_url': 'Virtual Tour URL',
      'video_url': 'Video URL',
      'contact_whatsapp': 'WhatsApp',
      'views_count': 'Views',
      'created_at': 'Created',
      'updated_at': 'Updated',
      'is_featured': 'Featured',
    };
    return labels[field] ?? _humanizeValue(field);
  }

  String _humanizeValue(String value) {
    return value
        .replaceAll('_', ' ')
        .replaceAll('-', ' ')
        .split(' ')
        .where((part) => part.isNotEmpty)
        .map((part) => part[0].toUpperCase() + part.substring(1))
        .join(' ');
  }

  Widget _specItem(IconData icon, String value, String label) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: AppTheme.primaryColor.withValues(alpha: 0.2),
            ),
          ),
          child: Icon(icon, color: const Color(0xFFD81B8A), size: 22),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 14,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 10,
          ),
        ),
      ],
    );
  }

  Widget _pdfDocumentTile(String url) {
    final fileName = _pdfFileName(url);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () => _openPdfDocument(url),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFD81B8A).withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFFD81B8A).withValues(alpha: 0.25),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFD81B8A).withValues(alpha: 0.18),
                  ),
                ),
                child: const Icon(
                  Icons.folder_copy_rounded,
                  color: Color(0xFFD81B8A),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Lister T&Cs PDF',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.open_in_new_rounded,
                  color: Colors.white,
                  size: 16,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openPdfDocument(String url) async {
    final uri = Uri.tryParse(_publicTermsPdfUrl(url));
    if (uri == null) return;
    final opened = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
      webOnlyWindowName: '_blank',
    );
    if (!opened && mounted) {
      AppFeedback.show(context, 'Unable to open T&Cs PDF.',
          type: AppFeedbackType.error);
    }
  }

  String _publicTermsPdfUrl(String storedUrl) {
    final clean = storedUrl.trim();
    final objectPath = _termsObjectPath(clean);
    if (objectPath == null) return clean;
    return Supabase.instance.client.storage
        .from('property-images')
        .getPublicUrl(objectPath);
  }

  String? _termsObjectPath(String storedUrl) {
    final decoded = Uri.decodeFull(storedUrl).replaceAll('\\', '/');
    final marketplaceIndex = decoded.indexOf('/marketplace/');
    if (marketplaceIndex >= 0) {
      return decoded.substring(marketplaceIndex + 1).split('?').first;
    }
    final plainIndex = decoded.indexOf('marketplace/');
    if (plainIndex >= 0) {
      return decoded.substring(plainIndex).split('?').first;
    }
    return null;
  }

  String _pdfFileName(String url) {
    final uri = Uri.tryParse(url);
    final segment = uri?.pathSegments.isNotEmpty == true
        ? uri!.pathSegments.last
        : 'terms-and-conditions.pdf';
    return segment.toLowerCase().endsWith('.pdf')
        ? segment
        : 'terms-and-conditions.pdf';
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 122,
            child: Text(
              label,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 11,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _imgPlaceholder() => Container(
        color: AppTheme.borderColor,
        child: const Center(
          child: Icon(Icons.store_outlined,
              size: 80, color: AppTheme.textSecondary),
        ),
      );
}

class _MarketplaceDetailSection {
  final String title;
  final IconData icon;
  final List<String> fields;

  const _MarketplaceDetailSection(this.title, this.icon, this.fields);
}

class _SchemaDisplayRow {
  final String field;
  final String label;
  final String? value;

  const _SchemaDisplayRow(this.field, this.label, this.value);
}

class _CurvedBottomClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 40);

    final firstControlPoint = Offset(size.width / 4, size.height);
    final firstEndPoint = Offset(size.width / 2, size.height - 20);
    path.quadraticBezierTo(
      firstControlPoint.dx,
      firstControlPoint.dy,
      firstEndPoint.dx,
      firstEndPoint.dy,
    );

    final secondControlPoint = Offset(size.width * 3 / 4, size.height - 40);
    final secondEndPoint = Offset(size.width, size.height - 20);
    path.quadraticBezierTo(
      secondControlPoint.dx,
      secondControlPoint.dy,
      secondEndPoint.dx,
      secondEndPoint.dy,
    );

    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}
