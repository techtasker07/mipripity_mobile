import 'package:flutter/material.dart';
import 'dart:math' as math;

import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../providers/auth_provider.dart';
import '../../providers/property_provider.dart';
import '../../providers/marketplace_provider.dart';
import '../../config/theme.dart';
import '../properties/property_detail_screen.dart';
import '../marketplace/listing_detail_screen.dart';
import '../crowd_funding/crowd_funding_screen.dart';
import '../investment/investment_screen.dart';
import '../consultation/consultation_screen.dart';
import '../verification/verification_screen.dart';
import '../co_living/co_living_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../assets/assets_registry_screen.dart';
import '../ai_assistant/ai_chat_screen.dart';
import '../marketplace/create_listing_screen.dart';
import '../../widgets/brand_pattern.dart';
import '../../widgets/marketplace_countdown_timer.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _totalProperties = 0;
  int _totalListings = 0;
  int _totalVotes = 0;
  bool _statsLoading = true;
  int _marketplaceDisplayCount = 12;

  @override
  void initState() {
    super.initState();
    _loadStats();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<PropertyProvider>(context, listen: false).fetchProperties();
      Provider.of<MarketplaceProvider>(context, listen: false).fetchListings();
    });
  }

  Future<void> _loadStats() async {
    try {
      final s = Supabase.instance.client;
      final p = await s.from('properties').select('id').count();
      final m = await s
          .from('marketplace_listings')
          .select('id')
          .eq('is_active', true)
          .count();
      final v = await s.from('votes').select('id').count();
      if (mounted) {
        setState(() {
          _totalProperties = p.count;
          _totalListings = m.count;
          _totalVotes = v.count;
          _statsLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _statsLoading = false);
    }
  }

  void _go(BuildContext ctx, Widget w) =>
      Navigator.push(ctx, MaterialPageRoute(builder: (_) => w));

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final propP = Provider.of<PropertyProvider>(context);
    final mktP = Provider.of<MarketplaceProvider>(context);
    final firstName = auth.currentUser?.firstName ??
        auth.currentUser?.displayName.split(' ').first ??
        'there';

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Stack(
        children: [
          RefreshIndicator(
            color: AppTheme.primaryColor,
            onRefresh: () async {
              await _loadStats();
              await propP.fetchProperties();
              await mktP.fetchListings();
            },
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: _TopBar(firstName: firstName)),

                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: _HeroBanner(
                      onTap: () => _go(context, const CreateListingScreen()),
                    ),
                  ),
                ),

                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Quick Actions',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textPrimary)),
                        const SizedBox(height: 10),
                        Row(children: [
                          _QuickAction(
                            iconPath: 'assets/icons/foundation.png',
                            label: 'Crowd Fund',
                            subtitle: 'Coming Soon',
                            onTap: () =>
                                _go(context, const CrowdFundingScreen()),
                          ),
                          _QuickAction(
                            iconPath: 'assets/icons/invest.png',
                            label: 'Investment',
                            onTap: () => _go(context, const InvestmentScreen()),
                          ),
                          _QuickAction(
                            iconPath: 'assets/icons/consult.png',
                            label: 'Consultations',
                            onTap: () =>
                                _go(context, const ConsultationScreen()),
                          ),
                          _QuickAction(
                            iconPath: 'assets/icons/verify.png',
                            label: 'Due Diligence',
                            onTap: () =>
                                _go(context, const VerificationScreen()),
                          ),
                        ]),
                        const SizedBox(height: 10),
                        _CoLivingQuickAction(
                          onTap: () => _go(context, const CoLivingScreen()),
                        ),
                      ],
                    ),
                  ),
                ),

                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: _StatsStrip(
                      properties: _totalProperties,
                      listings: _totalListings,
                      votes: _totalVotes,
                      loading: _statsLoading,
                    ),
                  ),
                ),

                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Poll Properties',
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textPrimary)),
                        TextButton(
                          onPressed: () {},
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(0, 0),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text('See all',
                              style: TextStyle(
                                  color: AppTheme.primaryColor, fontSize: 12)),
                        ),
                      ],
                    ),
                  ),
                ),

                SliverToBoxAdapter(
                  child: propP.isLoading
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Center(
                              child: CircularProgressIndicator(
                                  color: AppTheme.primaryColor)),
                        )
                      : propP.error != null
                          ? _errorState(
                              propP.error!, () => propP.fetchProperties())
                          : propP.properties.isEmpty
                              ? _emptyState(
                                  'No properties yet', Icons.home_outlined)
                              : SizedBox(
                                  height: 190,
                                  child: ListView.separated(
                                    scrollDirection: Axis.horizontal,
                                    padding:
                                        const EdgeInsets.fromLTRB(16, 0, 16, 4),
                                    itemCount: propP.properties.take(10).length,
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(width: 10),
                                    itemBuilder: (ctx, i) {
                                      final p = propP.properties[i];
                                      return GestureDetector(
                                        onTap: () => _go(
                                            ctx,
                                            PropertyDetailScreen(
                                                propertyId: p.id)),
                                        child: _HCard(
                                          title: p.title,
                                          subtitle: p.location,
                                          imageUrl: p.primaryImage,
                                          badge: '${p.voteCount} votes',
                                          badgeIcon: Icons.how_to_vote_outlined,
                                        ),
                                      );
                                    },
                                  ),
                                ),
                ),

                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Marketplace',
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textPrimary)),
                        TextButton(
                          onPressed: () {},
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(0, 0),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text('See all',
                              style: TextStyle(
                                  color: AppTheme.primaryColor, fontSize: 12)),
                        ),
                      ],
                    ),
                  ),
                ),

                SliverToBoxAdapter(
                  child: mktP.isLoading
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Center(
                              child: CircularProgressIndicator(
                                  color: AppTheme.primaryColor)),
                        )
                      : mktP.error != null
                          ? _errorState(mktP.error!, () => mktP.fetchListings())
                          : mktP.listings.isEmpty
                              ? _emptyState(
                                  'No listings yet', Icons.store_outlined)
                              : Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16),
                                  child: Column(
                                    children: [
                                      GridView.builder(
                                        shrinkWrap: true,
                                        physics:
                                            const NeverScrollableScrollPhysics(),
                                        gridDelegate:
                                            const SliverGridDelegateWithFixedCrossAxisCount(
                                          crossAxisCount: 3,
                                          crossAxisSpacing: 10,
                                          mainAxisSpacing: 10,
                                          mainAxisExtent: 182,
                                        ),
                                        itemCount: _marketplaceDisplayCount >
                                                mktP.listings.length
                                            ? mktP.listings.length
                                            : _marketplaceDisplayCount,
                                        itemBuilder: (ctx, i) {
                                          final l = mktP.listings[i];
                                          final price = l.price >= 1000000000
                                              ? '₦${(l.price / 1000000000).toStringAsFixed(1)}B'
                                              : l.price >= 1000000
                                                  ? '₦${(l.price / 1000000).toStringAsFixed(1)}M'
                                                  : l.price >= 1000
                                                      ? '₦${(l.price / 1000).toStringAsFixed(0)}K'
                                                      : '₦${l.price.toStringAsFixed(0)}';
                                          return GestureDetector(
                                            onTap: () => _go(
                                                ctx,
                                                ListingDetailScreen(
                                                    listingId: l.id)),
                                            child: _GridCard(
                                              title: l.title,
                                              subtitle: l.location,
                                              imageUrl: l.primaryImage,
                                              badge: price,
                                              badgeIcon: Icons
                                                  .monetization_on_outlined,
                                              urgencyTimerEnabled:
                                                  l.hasActiveUrgencyTimer,
                                              urgencyEndsAt: l.countdownEndsAt,
                                              urgencyLabel: l.urgencyLabel,
                                            ),
                                          );
                                        },
                                      ),
                                      if (_marketplaceDisplayCount <
                                          mktP.listings.length)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                              top: 16, bottom: 8),
                                          child: ElevatedButton(
                                            onPressed: () {
                                              setState(() {
                                                _marketplaceDisplayCount += 12;
                                              });
                                            },
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor:
                                                  const Color(0xFFD81B8A),
                                              foregroundColor: Colors.white,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 32,
                                                      vertical: 12),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                            ),
                                            child: const Text(
                                              'Load More',
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 32)),
              ],
            ),
          ),

          Positioned(
            right: 16,
            bottom: 16,
            child: GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AIChatScreen()),
              ),
              child: Container(
                width: 56,
                height: 56,
                padding: const EdgeInsets.all(8),
                child: Image.asset(
                  'assets/icons/bot.png',
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(
                      Icons.smart_toy_rounded,
                      color: Colors.white,
                      size: 28,
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState(String msg, IconData icon) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Center(
          child: Column(
            children: [
              Icon(icon, size: 36, color: AppTheme.textSecondary),
              const SizedBox(height: 8),
              Text(msg,
                  style: const TextStyle(
                      color: AppTheme.textSecondary, fontSize: 13)),
            ],
          ),
        ),
      );

  Widget _errorState(String error, VoidCallback onRetry) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
        child: Center(
          child: Column(
            children: [
              const Icon(Icons.wifi_off_rounded,
                  size: 32, color: AppTheme.textSecondary),
              const SizedBox(height: 8),
              const Text(
                'Failed to load data',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: onRetry,
                child: const Text('Retry',
                    style:
                        TextStyle(color: AppTheme.primaryColor, fontSize: 12)),
              ),
            ],
          ),
        ),
      );
}

class _TopBar extends StatelessWidget {
  final String firstName;
  const _TopBar({required this.firstName});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          'Hello, $firstName ',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      const Text('👋', style: TextStyle(fontSize: 16)),
                    ],
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'What would you like to do today?',
                    style:
                        TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _TopAction(
              assetPath: 'assets/icons/assets_registry.png',
              fallbackIcon: Icons.inventory_2_outlined,
              label: 'Assets',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AssetsRegistryScreen()),
              ),
            ),
            const SizedBox(width: 8),
            _TopAction(
              assetPath: 'assets/icons/dashboard_custom.png',
              fallbackIcon: Icons.dashboard_outlined,
              label: 'Dashboard',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const DashboardScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopAction extends StatelessWidget {
  final String assetPath;
  final IconData fallbackIcon;
  final String label;
  final VoidCallback onTap;

  const _TopAction({
    required this.assetPath,
    required this.fallbackIcon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 38,
            height: 38,
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: Image.asset(
                assetPath,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Icon(
                  fallbackIcon,
                  color: const Color(0xFFD81B8A),
                  size: 20,
                ),
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 9,
              color: AppTheme.primaryColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroBanner extends StatelessWidget {
  final VoidCallback onTap;
  const _HeroBanner({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.primaryColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          const Positioned.fill(
            child: CustomPaint(painter: BrandPatternPainter()),
          ),
          Positioned(
            right: -10,
            bottom: -20,
            child: Opacity(
              opacity: 0.90,
              child: Image.asset(
                'assets/icons/logo512.png',
                width: 128,
                height: 128,
                fit: BoxFit.contain,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 90, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Find, Vote & Get\nProperties Fast',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Discover, list and vote on properties near you',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: onTap,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD81B8A),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Text(
                      'Add Property',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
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
}

class _QuickAction extends StatelessWidget {
  final String iconPath;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;

  const _QuickAction({
    required this.iconPath,
    required this.label,
    this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 86,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.borderColor),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryColor.withValues(alpha: 0.05),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Stack(
              children: [
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(6, 14, 6, 9),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.asset(
                          iconPath,
                          width: 28,
                          height: 28,
                          fit: BoxFit.contain,
                          cacheWidth: 56,
                          cacheHeight: 56,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          label,
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppTheme.textPrimary,
                            fontWeight: FontWeight.w500,
                            height: 1.1,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
                if (subtitle != null)
                  Positioned(
                    top: 7,
                    left: -22,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.96, end: 1),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, child) {
                        return Transform.rotate(
                          angle: -0.72,
                          child: Transform.scale(scale: value, child: child),
                        );
                      },
                      child: Container(
                        width: 82,
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD81B8A),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFD81B8A)
                                  .withValues(alpha: 0.22),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Text(
                          subtitle!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 6.7,
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            height: 1,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CoLivingQuickAction extends StatefulWidget {
  final VoidCallback onTap;

  const _CoLivingQuickAction({required this.onTap});

  @override
  State<_CoLivingQuickAction> createState() => _CoLivingQuickActionState();
}

class _CoLivingQuickActionState extends State<_CoLivingQuickAction>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glowController;
  late final Animation<double> _glow;

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat(reverse: true);
    _glow = CurvedAnimation(
      parent: _glowController,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _glow,
      builder: (context, child) {
        final glow = Curves.easeInOut.transform(_glow.value);
        return GestureDetector(
          onTap: widget.onTap,
          child: SizedBox(
            height: 72,
            width: double.infinity,
            child: CustomPaint(
              painter: _CoLivingGlowBorderPainter(
                progress: glow,
                bodyRadius: 16,
                bodyInset: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 7,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(14, 0, 10, 0),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          Color(0xFF070086),
                          Color(0xFF090073),
                          Color(0xFF14006E),
                        ],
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
                              color: const Color(0xFFFFB0A6)
                                  .withValues(alpha: 0.35 + glow * 0.25),
                              width: 1,
                            ),
                          ),
                          child: Center(
                            child: Image.asset(
                              'assets/icons/residential.png',
                              width: 24,
                              height: 24,
                              cacheWidth: 44,
                              cacheHeight: 44,
                            ),
                          ),
                        ),
                        const SizedBox(width: 13),
                        const Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Co-Living',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              SizedBox(height: 3),
                              Text(
                                'Find occupants, connect and save together',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 10),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          width: 38,
                          height: 42,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.14),
                            ),
                          ),
                          child: const Icon(
                            Icons.arrow_forward_rounded,
                            color: Colors.white,
                            size: 21,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CoLivingGlowBorderPainter extends CustomPainter {
  final double progress;
  final double bodyRadius;
  final EdgeInsets bodyInset;

  const _CoLivingGlowBorderPainter({
    required this.progress,
    required this.bodyRadius,
    required this.bodyInset,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final buttonRect = Rect.fromLTRB(
      bodyInset.left,
      bodyInset.top,
      size.width - bodyInset.right,
      size.height - bodyInset.bottom,
    );
    final edgeRect = buttonRect.inflate(0.45);
    final glowRect = buttonRect.inflate(1.8 + progress * 1.2);
    final auraRect = buttonRect.inflate(4.2 + progress * 2);
    final radius = Radius.circular(bodyRadius + 0.45);
    final auraRRect = RRect.fromRectAndRadius(
      auraRect,
      Radius.circular(bodyRadius + 4.2 + progress * 1.2),
    );
    final glowRRect = RRect.fromRectAndRadius(glowRect, radius);
    final lineRRect = RRect.fromRectAndRadius(edgeRect, radius);
    final edgeColor = Color.lerp(
      const Color(0xFFFFB000),
      const Color(0xFFFF241A),
      progress,
    )!;
    final accentColor = Color.lerp(
      const Color(0xFFFFE06A),
      const Color(0xFFFF4A2D),
      progress,
    )!;

    final auraPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.5 + progress * 2
      ..color = edgeColor.withValues(alpha: 0.11 + progress * 0.18)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 9 + progress * 6);

    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8 + progress * 1.3
      ..color = edgeColor.withValues(alpha: 0.34 + progress * 0.34)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 5 + progress * 6);

    final warmPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.65 + progress * 0.45
      ..shader = LinearGradient(
        colors: [
          edgeColor,
          accentColor,
          edgeColor,
        ],
      ).createShader(rect)
      ..color = edgeColor;

    final highlightPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..color = accentColor.withValues(alpha: 0.24 + progress * 0.22);

    canvas.drawRRect(auraRRect, auraPaint);
    canvas.drawRRect(glowRRect, glowPaint);
    canvas.drawRRect(lineRRect, warmPaint);
    canvas.drawRRect(lineRRect.deflate(1.4), highlightPaint);
    _drawTopSparkles(canvas, buttonRect, edgeColor, accentColor);
  }

  void _drawTopSparkles(
    Canvas canvas,
    Rect buttonRect,
    Color edgeColor,
    Color accentColor,
  ) {
    final sparklePaint = Paint()..style = PaintingStyle.fill;
    final points = <Offset>[
      Offset(buttonRect.left + buttonRect.width * 0.18, buttonRect.top - 2.8),
      Offset(buttonRect.left + buttonRect.width * 0.34, buttonRect.top - 4.1),
      Offset(buttonRect.left + buttonRect.width * 0.53, buttonRect.top - 3.0),
      Offset(buttonRect.left + buttonRect.width * 0.71, buttonRect.top - 4.4),
      Offset(buttonRect.left + buttonRect.width * 0.86, buttonRect.top - 2.7),
    ];

    for (var index = 0; index < points.length; index++) {
      final wave = (math.sin((progress * math.pi) + index * 0.78) + 1) / 2;
      final alpha = 0.18 + wave * 0.54;
      final size = 1.15 + wave * 1.35;
      sparklePaint.color =
          Color.lerp(accentColor, edgeColor, wave)!.withValues(alpha: alpha);
      canvas.drawCircle(points[index], size, sparklePaint);
      sparklePaint.color = Colors.white.withValues(alpha: alpha * 0.42);
      canvas.drawCircle(points[index], size * 0.38, sparklePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CoLivingGlowBorderPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.bodyRadius != bodyRadius ||
        oldDelegate.bodyInset != bodyInset;
  }
}

class _StatsStrip extends StatelessWidget {
  final int properties;
  final int listings;
  final int votes;
  final bool loading;

  const _StatsStrip({
    required this.properties,
    required this.listings,
    required this.votes,
    required this.loading,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        children: [
          const Icon(Icons.bar_chart_rounded, color: Colors.white, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Platform Stats',
                    style: TextStyle(color: Colors.white70, fontSize: 10)),
                const SizedBox(height: 2),
                loading
                    ? Container(
                        height: 13,
                        width: 80,
                        decoration: BoxDecoration(
                            color: Colors.white24,
                            borderRadius: BorderRadius.circular(4)))
                    : Text(
                        '$properties props · $listings listings · $votes votes',
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12),
                        overflow: TextOverflow.ellipsis,
                      ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFD81B8A),
              borderRadius: BorderRadius.circular(16),
            ),
            child: InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const DashboardScreen()),
                );
              },
              child: const Text('View All',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 11)),
            ),
          ),
        ],
      ),
    );
  }
}

class _HCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String imageUrl;
  final String badge;
  final IconData badgeIcon;

  const _HCard({
    required this.title,
    required this.subtitle,
    required this.imageUrl,
    required this.badge,
    required this.badgeIcon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 155,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            child: imageUrl.isNotEmpty
                ? Image.network(
                    imageUrl,
                    height: 95,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _placeholder(),
                  )
                : _placeholder(),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 7, 8, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 12)),
                const SizedBox(height: 3),
                Row(children: [
                  const Icon(Icons.location_on_outlined,
                      size: 10, color: AppTheme.textSecondary),
                  const SizedBox(width: 2),
                  Expanded(
                    child: Text(subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 10, color: AppTheme.textSecondary)),
                  ),
                ]),
                const SizedBox(height: 5),
                Row(children: [
                  Icon(badgeIcon, size: 10, color: AppTheme.primaryColor),
                  const SizedBox(width: 3),
                  Expanded(
                    child: Text(badge,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 10,
                            color: AppTheme.primaryColor,
                            fontWeight: FontWeight.w600)),
                  ),
                ]),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD81B8A).withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.payments_outlined,
                          size: 10, color: Color(0xFFD81B8A)),
                      SizedBox(width: 3),
                      Text(
                        'Earn NGN 100',
                        style: TextStyle(
                          fontSize: 9.5,
                          color: Color(0xFFD81B8A),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _placeholder() => Container(
        height: 95,
        width: double.infinity,
        color: AppTheme.borderColor,
        child: const Icon(Icons.home_outlined,
            size: 30, color: AppTheme.textSecondary),
      );
}

class _GridCard extends StatelessWidget {
  static const double _imageHeight = 100;

  final String title;
  final String subtitle;
  final String imageUrl;
  final String badge;
  final IconData badgeIcon;
  final bool urgencyTimerEnabled;
  final DateTime? urgencyEndsAt;
  final String? urgencyLabel;

  const _GridCard({
    required this.title,
    required this.subtitle,
    required this.imageUrl,
    required this.badge,
    required this.badgeIcon,
    this.urgencyTimerEnabled = false,
    this.urgencyEndsAt,
    this.urgencyLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            child: imageUrl.isNotEmpty
                ? Image.network(
                    imageUrl,
                    height: _imageHeight,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _placeholder(),
                  )
                : _placeholder(),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 1),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 11)),
                  const SizedBox(height: 2),
                  Row(children: [
                    const Icon(Icons.location_on_outlined,
                        size: 9, color: AppTheme.textSecondary),
                    const SizedBox(width: 2),
                    Expanded(
                      child: Text(subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 9, color: AppTheme.textSecondary)),
                    ),
                  ]),
                  const SizedBox(height: 2),
                  Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(badgeIcon, size: 12, color: AppTheme.primaryColor),
                        const SizedBox(width: 2),
                        Flexible(
                          child: Text(badge,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  fontSize: 14,
                                  color: AppTheme.primaryColor,
                                  fontWeight: FontWeight.w500)),
                        ),
                      ],
                    ),
                  ),
                  if (urgencyTimerEnabled && urgencyEndsAt != null) ...[
                    const SizedBox(height: 10),
                    Center(
                      child: SizedBox(
                        width: 72,
                        child: MarketplaceCountdownTimer(
                          endAt: urgencyEndsAt!,
                          label: urgencyLabel,
                          variant: MarketplaceCountdownVariant.inline,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _placeholder() => Container(
        height: _imageHeight,
        width: double.infinity,
        color: AppTheme.borderColor,
        child: const Icon(Icons.store_outlined,
            size: 48, color: AppTheme.textSecondary),
      );
}
