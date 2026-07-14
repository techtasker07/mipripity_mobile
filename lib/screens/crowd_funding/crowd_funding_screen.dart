import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/crowd_funding_provider.dart';
import '../../models/crowd_funding_model.dart';
import '../../config/theme.dart';
import '../../widgets/app_bottom_nav.dart';
import '../../widgets/brand_pattern.dart';
import 'crowd_funding_detail_screen.dart';
import 'create_crowd_funding_screen.dart';

const Color _brandPink = Color(0xFFD81B8A);

enum CrowdFundingView { public, personal }

class CrowdFundingScreen extends StatefulWidget {
  final CrowdFundingView view;

  const CrowdFundingScreen({
    super.key,
    this.view = CrowdFundingView.public,
  });

  @override
  State<CrowdFundingScreen> createState() => _CrowdFundingScreenState();
}

class _CrowdFundingScreenState extends State<CrowdFundingScreen> {
  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider =
          Provider.of<CrowdFundingProvider>(context, listen: false);
      provider.fetchProperties();
      provider.fetchMyContributions();
    });
  }

  String _formatCurrency(double amount) {
    if (amount >= 1e9) return 'NGN ${(amount / 1e9).toStringAsFixed(1)}B';
    if (amount >= 1e6) return 'NGN ${(amount / 1e6).toStringAsFixed(1)}M';
    if (amount >= 1e3) return 'NGN ${(amount / 1e3).toStringAsFixed(0)}K';
    return 'NGN ${amount.toStringAsFixed(0)}';
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'active':
        return const Color(0xFF16A34A);
      case 'funded':
        return AppTheme.primaryColor;
      case 'cancelled':
        return AppTheme.errorColor;
      default:
        return AppTheme.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final provider = Provider.of<CrowdFundingProvider>(context);
    final userId = auth.currentUser?.id;
    final createdByMe = userId == null
        ? <CrowdFundingProperty>[]
        : provider.properties
            .where((item) => item.userId == userId)
            .toList(growable: false);
    final publicItems = provider.properties
        .where((item) => item.status == 'active' || item.status == 'funded')
        .toList(growable: false);
    final visibleItems = widget.view == CrowdFundingView.personal
        ? (_selectedTab == 0 ? createdByMe : provider.myContributions)
        : publicItems;
    final isPersonal = widget.view == CrowdFundingView.personal;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      floatingActionButton: auth.isAuthenticated
          ? FloatingActionButton.extended(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Create'),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CreateCrowdFundingScreen(),
                ),
              ),
            )
          : null,
      bottomNavigationBar: const AppBottomNav(currentIndex: -1),
      body: RefreshIndicator(
        color: AppTheme.primaryColor,
        onRefresh: () => _selectedTab == 0
            ? provider.fetchProperties()
            : provider.fetchMyContributions(),
        child: CustomScrollView(
          slivers: [
            _buildMinimalAppBar(isPersonal, auth.isAuthenticated),
            if (isPersonal)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: _buildSegmentedTabs(
                    createdByMe.length,
                    provider.myContributions.length,
                  ),
                ),
              )
            else
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                  child: _buildPublicIntro(),
                ),
              ),
            if (provider.isLoading && _selectedTab == 0)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: CircularProgressIndicator(
                    color: AppTheme.primaryColor,
                  ),
                ),
              )
            else if (visibleItems.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _emptyState(
                  _selectedTab == 0
                      ? isPersonal
                          ? 'No personal campaigns yet'
                          : 'No public campaigns available'
                      : 'No accepted campaigns yet',
                  _selectedTab == 0
                      ? isPersonal
                          ? 'Create a crowd fund or open a campaign from the dashboard'
                          : 'Public crowd funding campaigns will appear here'
                      : 'Accepted invitations and contributions will appear here',
                  _selectedTab == 0
                      ? Icons.foundation_outlined
                      : Icons.handshake_outlined,
                  _selectedTab == 0 && auth.isAuthenticated
                      ? () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const CreateCrowdFundingScreen(),
                            ),
                          )
                      : null,
                ),
              )
            else
              SliverList.separated(
                itemCount: visibleItems.length,
                separatorBuilder: (_, __) => const SizedBox(height: 14),
                itemBuilder: (context, index) {
                  final property = visibleItems[index];
                  return Padding(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      index == 0 ? 10 : 0,
                      16,
                      index == visibleItems.length - 1 ? 110 : 0,
                    ),
                    child: _selectedTab == 0
                        ? _buildCampaignCard(property, publicMode: !isPersonal)
                        : _buildContributionCard(property),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMinimalAppBar(bool personal, bool isAuthenticated) {
    return SliverAppBar(
      expandedHeight: 74,
      toolbarHeight: 74,
      pinned: true,
      elevation: 0,
      backgroundColor: AppTheme.primaryColor,
      surfaceTintColor: Colors.transparent,
      iconTheme: const IconThemeData(color: Colors.white),
      titleSpacing: 6,
      title: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              personal ? Icons.dashboard_customize_outlined : Icons.public,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  personal ? 'My Crowd Funds' : 'Public Crowd Funds',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  personal
                      ? 'Track campaigns you created or joined'
                      : 'Explore campaigns and request to join',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 11,
                    fontWeight: FontWeight.w300,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      titleTextStyle: const TextStyle(
        color: Colors.white,
        fontFamily: 'Poppins',
        fontSize: 16,
        fontWeight: FontWeight.bold,
      ),
      actions: [
        if (isAuthenticated)
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: IconButton(
              tooltip: 'Create campaign',
              icon: const Icon(Icons.add_circle_outline),
              color: Colors.white,
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CreateCrowdFundingScreen(),
                ),
              ),
            ),
          ),
      ],
      flexibleSpace: const BrandPatternBackground(),
    );
  }

  Widget _buildPublicIntro() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _brandPink.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.handshake_outlined,
              color: _brandPink,
              size: 21,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Request to join campaigns that match your contribution terms. Creators can review your request before accepting.',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentedTabs(int createdCount, int joinedCount) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildTab(
              'Campaigns',
              Icons.foundation_outlined,
              0,
              createdCount,
            ),
          ),
          Expanded(
            child: _buildTab(
              'Contributions',
              Icons.handshake_outlined,
              1,
              joinedCount,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTab(String label, IconData icon, int index, int count) {
    final isSelected = _selectedTab == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedTab = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
        decoration: BoxDecoration(
          gradient: isSelected
              ? const LinearGradient(
                  colors: [AppTheme.primaryColor, AppTheme.primaryDark],
                )
              : null,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? Colors.white : AppTheme.primaryColor,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white : AppTheme.textPrimary,
                ),
              ),
            ),
            if (count > 0) ...[
              const SizedBox(width: 6),
              Container(
                constraints: const BoxConstraints(minWidth: 22),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isSelected
                      ? Colors.white.withValues(alpha: 0.18)
                      : _brandPink.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$count',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: isSelected ? Colors.white : _brandPink,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCampaignCard(
    CrowdFundingProperty property, {
    bool publicMode = false,
  }) {
    final userId =
        Provider.of<AuthProvider>(context, listen: false).currentUser?.id;
    final isCreator = userId != null && property.userId == userId;
    final hasRequested = userId != null &&
        property.invitations.any((item) => item.inviteeId == userId);
    final progress =
        (property.fundingPercentage / 100).clamp(0.0, 1.0).toDouble();
    final remaining = (property.targetAmount - property.currentAmount)
        .clamp(0.0, double.infinity);

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CrowdFundingDetailScreen(propertyId: property.id),
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.borderColor),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryColor.withValues(alpha: 0.08),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(18)),
                  child: property.primaryImage.isNotEmpty
                      ? Image.network(
                          property.primaryImage,
                          height: 170,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _imgPlaceholder(170),
                        )
                      : _imgPlaceholder(170),
                ),
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(18)),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.02),
                          AppTheme.primaryDark.withValues(alpha: 0.78),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  left: 12,
                  child: _StatusPill(
                    label: property.status.toUpperCase(),
                    color: _getStatusColor(property.status),
                  ),
                ),
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: _FundingRing(
                    progress: progress,
                    label: '${property.fundingPercentage}%',
                    size: 62,
                    stroke: 6,
                  ),
                ),
                Positioned(
                  left: 14,
                  bottom: 16,
                  right: 88,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        property.categoryName ?? 'Crowd funding',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.76),
                          fontSize: 10,
                          fontWeight: FontWeight.w300,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        property.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _locationLine(property.location),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _AmountBlock(
                          label: 'Raised',
                          value: _formatCurrency(property.currentAmount),
                          color: AppTheme.primaryColor,
                        ),
                      ),
                      Expanded(
                        child: _AmountBlock(
                          label: 'Remaining',
                          value: _formatCurrency(remaining.toDouble()),
                          color: _brandPink,
                          alignEnd: true,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _ProgressBar(progress: progress),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _infoChip(
                        Icons.people_outline,
                        '${property.contributions.length} backers',
                      ),
                      const SizedBox(width: 8),
                      _infoChip(
                        Icons.mail_outline,
                        '${property.invitations.length} invites',
                      ),
                    ],
                  ),
                  if (publicMode) ...[
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: isCreator || hasRequested
                            ? null
                            : () => _requestToJoin(property),
                        icon: Icon(
                          isCreator
                              ? Icons.admin_panel_settings_outlined
                              : hasRequested
                                  ? Icons.mark_email_read_outlined
                                  : Icons.person_add_alt_1,
                          size: 17,
                        ),
                        label: Text(
                          isCreator
                              ? 'Your Campaign'
                              : hasRequested
                                  ? 'Request Pending'
                                  : 'Request to Join',
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.primaryColor,
                          side: const BorderSide(
                            color: AppTheme.primaryColor,
                            width: 1.2,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _requestToJoin(CrowdFundingProperty property) async {
    final auth = context.read<AuthProvider>();
    if (!auth.isAuthenticated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to request access.')),
      );
      return;
    }
    final success = await context.read<CrowdFundingProvider>().requestToJoin(
          property,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Request sent to the campaign creator.'
              : 'Unable to send request right now.',
        ),
      ),
    );
  }

  Widget _buildContributionCard(CrowdFundingProperty property) {
    final progress =
        (property.fundingPercentage / 100).clamp(0.0, 1.0).toDouble();

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CrowdFundingDetailScreen(propertyId: property.id),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.borderColor),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryColor.withValues(alpha: 0.06),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Stack(
              alignment: Alignment.bottomRight,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: property.primaryImage.isNotEmpty
                      ? Image.network(
                          property.primaryImage,
                          width: 86,
                          height: 92,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _smallImgPlaceholder(),
                        )
                      : _smallImgPlaceholder(),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: Text(
                    '${property.fundingPercentage}%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    property.title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textPrimary,
                      height: 1.3,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  _locationLine(property.location, compact: true),
                  const SizedBox(height: 10),
                  _ProgressBar(progress: progress, height: 6),
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _formatCurrency(property.currentAmount),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_ios,
                        color: AppTheme.textSecondary,
                        size: 14,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState(
    String title,
    String subtitle,
    IconData icon,
    VoidCallback? onAction,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppTheme.borderColor),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.primaryColor.withValues(alpha: 0.12),
                      _brandPink.withValues(alpha: 0.12),
                    ],
                  ),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 32, color: AppTheme.primaryColor),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                  height: 1.5,
                ),
              ),
              if (onAction != null) ...[
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: onAction,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Create Campaign'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _locationLine(String location, {bool compact = false}) {
    return Row(
      children: [
        Icon(
          Icons.location_on_outlined,
          size: compact ? 12 : 14,
          color: _brandPink,
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            location,
            style: TextStyle(
              fontSize: compact ? 10 : 11,
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _infoChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(10),
        border:
            Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppTheme.primaryColor),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              color: AppTheme.primaryColor,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }

  Widget _imgPlaceholder(double height) => Container(
        height: height,
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppTheme.primaryColor, AppTheme.primaryDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Icon(
          Icons.home_work_outlined,
          size: 58,
          color: Colors.white.withValues(alpha: 0.82),
        ),
      );

  Widget _smallImgPlaceholder() => Container(
        width: 86,
        height: 92,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppTheme.primaryColor.withValues(alpha: 0.12),
              _brandPink.withValues(alpha: 0.12),
            ],
          ),
        ),
        child: const Icon(
          Icons.home_work_outlined,
          size: 30,
          color: AppTheme.primaryColor,
        ),
      );
}

class _AmountBlock extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final bool alignEnd;

  const _AmountBlock({
    required this.label,
    required this.value,
    required this.color,
    this.alignEnd = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: color,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 9,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  final double progress;
  final double height;

  const _ProgressBar({required this.progress, this.height = 8});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Container(color: AppTheme.borderColor),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: progress.clamp(0.0, 1.0).toDouble(),
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppTheme.primaryColor, _brandPink],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FundingRing extends StatelessWidget {
  final double progress;
  final String label;
  final double size;
  final double stroke;

  const _FundingRing({
    required this.progress,
    required this.label,
    this.size = 72,
    this.stroke = 7,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size.square(size),
            painter: _RingPainter(progress.clamp(0.0, 1.0).toDouble(), stroke),
          ),
          Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontSize: size <= 64 ? 12 : 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final double stroke;

  _RingPainter(this.progress, this.stroke);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final inset = stroke / 2;
    final arcRect = rect.deflate(inset);
    final track = Paint()
      ..color = Colors.white.withValues(alpha: 0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    final fill = Paint()
      ..shader = const SweepGradient(
        colors: [_brandPink, Colors.white, _brandPink],
      ).createShader(arcRect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(arcRect, -1.5708, 6.2831, false, track);
    canvas.drawArc(arcRect, -1.5708, 6.2831 * progress, false, fill);
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.stroke != stroke;
  }
}
