import 'package:flutter/material.dart';
import '../../config/theme.dart';
import '../../widgets/app_bottom_nav.dart';
import '../properties/add_property_screen.dart';
import '../marketplace/create_listing_screen.dart';
import '../crowd_funding/crowd_funding_screen.dart';
import '../investment/investment_screen.dart';
import '../consultation/consultation_screen.dart';
import '../verification/verification_screen.dart';

class FullDashboardScreen extends StatelessWidget {
  const FullDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: [
                  const Text(
                    'Dashboard',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.notifications_outlined,
                      color: AppTheme.primaryColor,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
            // Content
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                children: [
                  _DashboardAccountBalance(),
                  const SizedBox(height: 16),

                  _DashboardStatsGrid(),
                  const SizedBox(height: 16),

                  const Text(
                    'Quick Actions',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _DashboardQuickActions(),
                  const SizedBox(height: 16),

                  const Text(
                    'Recent Activity',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _DashboardRecentActivity(),
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: -1),
    );
  }
}

class _DashboardAccountBalance extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryColor, AppTheme.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Account Balance',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    '₦0.00',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: Colors.white,
                  size: 24,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _DashboardBalanceAction(
                  icon: Icons.add_circle_outline,
                  label: 'Top Up',
                  onTap: () {
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _DashboardBalanceAction(
                  icon: Icons.send_outlined,
                  label: 'Transfer',
                  onTap: () {
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _DashboardBalanceAction(
                  icon: Icons.history_outlined,
                  label: 'History',
                  onTap: () {
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DashboardBalanceAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _DashboardBalanceAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardStatsGrid extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 1.5,
      children: const [
        _StatCard(
          icon: Icons.home_work_outlined,
          label: 'Properties',
          value: '0',
          color: AppTheme.primaryColor,
        ),
        _StatCard(
          icon: Icons.store_outlined,
          label: 'Listings',
          value: '0',
          color: AppTheme.secondaryColor,
        ),
        _StatCard(
          icon: Icons.how_to_vote_outlined,
          label: 'Votes',
          value: '0',
          color: Color(0xFF10B981),
        ),
        _StatCard(
          icon: Icons.trending_up_rounded,
          label: 'Investments',
          value: '0',
          color: Color(0xFF8B5CF6),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DashboardQuickActions extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        _QuickActionChip(
          icon: Icons.add_home_outlined,
          label: 'Add Property',
          onTap: () {
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => const AddPropertyScreen()));
          },
        ),
        _QuickActionChip(
          icon: Icons.add_business_outlined,
          label: 'Create Listing',
          onTap: () {
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => const CreateListingScreen()));
          },
        ),
        _QuickActionChip(
          icon: Icons.volunteer_activism_outlined,
          label: 'Crowd Fund',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const CrowdFundingScreen(
                  view: CrowdFundingView.personal,
                ),
              ),
            );
          },
        ),
        _QuickActionChip(
          icon: Icons.trending_up_rounded,
          label: 'Investment',
          onTap: () {
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => const InvestmentScreen()));
          },
        ),
        _QuickActionChip(
          icon: Icons.verified_outlined,
          label: 'Verification',
          onTap: () {
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => const VerificationScreen()));
          },
        ),
        _QuickActionChip(
          icon: Icons.headset_mic_outlined,
          label: 'Consultation',
          onTap: () {
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => const ConsultationScreen()));
          },
        ),
      ],
    );
  }
}

class _QuickActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.borderColor),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppTheme.primaryColor, size: 16),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardRecentActivity extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: const Column(
        children: [
          _ActivityItem(
            icon: Icons.how_to_vote_outlined,
            title: 'Voted on Property',
            subtitle: 'Luxury Apartment in Lekki',
            time: '2 hours ago',
            color: AppTheme.primaryColor,
          ),
          Divider(height: 20),
          _ActivityItem(
            icon: Icons.add_home_outlined,
            title: 'Added Property',
            subtitle: 'Modern Villa in Victoria Island',
            time: '1 day ago',
            color: AppTheme.secondaryColor,
          ),
          Divider(height: 20),
          _ActivityItem(
            icon: Icons.store_outlined,
            title: 'Created Listing',
            subtitle: 'Office Space for Rent',
            time: '3 days ago',
            color: Color(0xFF10B981),
          ),
        ],
      ),
    );
  }
}

class _ActivityItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String time;
  final Color color;

  const _ActivityItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.time,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.textSecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        Text(
          time,
          style: const TextStyle(
            fontSize: 10,
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }
}
