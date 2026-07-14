import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../providers/auth_provider.dart';
import '../../config/theme.dart';
import '../../widgets/brand_pattern.dart';
import '../auth/login_screen.dart';
import '../assets/assets_registry_screen.dart';
import '../consultation/consultation_screen.dart';
import 'profile_settings_screens.dart';

const _brandPink = Color(0xFFD81B8A);

const _privacyPolicyContent = '''
Last Updated: June 17, 2026

1. Introduction
Welcome to Mipripity. We respect your privacy and are committed to protecting your personal data when you use our real-estate mobile and web services. By using Mipripity, you agree to the practices described in this Privacy Policy.

2. Information We Collect
We may collect your name, email address, phone number, payment details, identity verification documents, property listings, search preferences, saved properties, inquiries, location data with your permission, device information, IP address, browser or app activity, and cookies or similar tracking information used to improve your experience.

3. How We Use Your Information
We use your information to provide, operate and improve Mipripity; support property searches, listings, polls, co-living, crowdfunding, consultations, asset registry and marketplace transactions; process payments securely; send important account, property, offer and policy notifications; prevent fraud; and comply with legal or regulatory obligations.

4. Sharing Your Information
We may share relevant information with service providers such as payment processors and hosting providers, and with real-estate agents, sellers, buyers, valuers or other users where required to facilitate a transaction or requested service. We may also disclose information to legal authorities where required by law. We do not sell your personal data.

5. Data Security
We use appropriate technical and organizational safeguards to protect personal data from unauthorized access, loss, misuse or disclosure.

6. Data Retention
We retain personal data only for as long as necessary for the purposes described in this policy or as required by law.

7. Your Rights
Depending on your location, you may request access, correction or deletion of your personal data; restrict or object to processing; or withdraw consent for permission-based data such as location access.

8. Third-Party Links
Mipripity may link to third-party websites or services. We are not responsible for their privacy practices.

9. Children's Privacy
Mipripity is not intended for individuals under 18 years old.

10. Contact
For privacy questions, contact support@mipripity.com.
''';

const _termsOfServiceContent = '''
Last Updated: June 17, 2026

1. Acceptance of Terms
By downloading, accessing or using Mipripity, you agree to these Terms of Service. If you do not agree, you must stop using the app.

2. Eligibility and Account Responsibility
You must be at least 18 years old and capable of entering into a binding agreement. You agree to provide accurate registration information, protect your login credentials, and avoid sharing your account or impersonating another person.

3. Platform Services
Mipripity provides real-estate related tools including property discovery, marketplace listings, poll properties, crowdfunding, investment interest flows, consultations, co-living forums, verification requests, Smart-assisted prospects and Assets Registry valuation guidance. We may update, add, suspend or remove features to improve the platform.

4. User Content and Listings
You are responsible for all property details, images, descriptions, asset records, forum posts and other content you upload. You confirm that you own the content or have permission to post it, and that it is accurate, lawful and not misleading. We may remove content that appears fraudulent, unsafe, illegal, inaccurate or harmful to users.

5. Marketplace, Payments and Transactions
Payments may be handled by third-party providers. Fees, charges and transaction terms will be shown before payment where applicable. Mipripity is not a party to private disputes between buyers, sellers, agents, contributors, co-living participants or other users, but we may assist with platform records where appropriate.

6. Polls, Rewards and Promotions
Poll rewards, voting incentives or promotional earnings are subject to availability, eligibility, verification and anti-fraud review. We may adjust, delay, reject or reverse rewards where suspicious, automated, duplicate or abusive activity is detected.

7. Crowdfunding, Investment and Co-Living Features
Crowdfunding, investment interest and co-living features are coordination tools. Users remain responsible for reviewing contribution terms, property details, participants, risks and legal obligations before making commitments. Mipripity may restrict or remove campaigns, forums or requests that violate policy or law.

8. Assets Registry and Smart Valuation
Assets Registry estimates are informational guidance only. Smart depreciation or appreciation values do not replace professional valuation, legal, tax or financial advice. You should review asset information carefully and may contact a qualified valuer before selling or publicly listing an asset.

9. Consultations and Professional Services
Consultation requests may connect users with professionals or internal support. Any professional guidance, valuation, legal advice or advisory service is subject to the professional's own terms and applicable law.

10. Prohibited Activities
You must not use Mipripity for fraud, scams, unlawful activity, misleading listings, spam, harmful software, unauthorized scraping, harassment, identity misuse, payment abuse or attempts to interfere with platform security.

11. Intellectual Property
Mipripity's app, design, branding, logo, code, content and platform experience are owned by Mipripity or its licensors. You may not copy, modify, distribute or exploit them without permission.

12. Privacy
Your use of Mipripity is also governed by our Privacy Policy, which explains how we collect, use, protect and share information.

13. Disclaimer and Limitation of Liability
Mipripity is provided on an as-is and as-available basis. We do not guarantee that listings, valuations, user content, campaign information or third-party services are error-free. To the maximum extent permitted by law, Mipripity is not liable for indirect losses, user disputes, failed transactions, listing inaccuracies or reliance on Smart estimates.

14. Suspension and Termination
We may suspend or terminate accounts, listings, campaigns, forum access or platform features if users violate these terms, create risk, or engage in suspicious or unlawful activity.

15. Changes to Terms
We may update these terms from time to time. Continued use of Mipripity after updates means you accept the revised terms.

16. Governing Law and Contact
These terms are governed by applicable laws in the jurisdiction where Mipripity operates. For questions, contact support@mipripity.com.
''';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int _myProperties = 0;
  int _myListings = 0;
  int _myVotes = 0;
  bool _statsLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMyStats();
  }

  Future<void> _loadMyStats() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;
    try {
      final results = await Future.wait([
        Supabase.instance.client
            .from('properties')
            .select('id')
            .eq('user_id', userId)
            .count(),
        Supabase.instance.client
            .from('marketplace_listings')
            .select('id')
            .eq('user_id', userId)
            .count(),
        Supabase.instance.client
            .from('votes')
            .select('id')
            .eq('user_id', userId)
            .count(),
      ]);
      if (mounted) {
        setState(() {
          _myProperties = results[0].count;
          _myListings = results[1].count;
          _myVotes = results[2].count;
          _statsLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _statsLoading = false);
    }
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD81B8A)),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await Provider.of<AuthProvider>(context, listen: false).signOut();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final user = auth.currentUser;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 210,
            pinned: true,
            backgroundColor: AppTheme.primaryColor,
            flexibleSpace: FlexibleSpaceBar(
              background: BrandPatternBackground(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 40),
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: _brandPink,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: CircleAvatar(
                        radius: 42,
                        backgroundColor: Colors.white.withValues(alpha: 0.14),
                        backgroundImage: user?.profilePicture != null
                            ? NetworkImage(user!.profilePicture!)
                            : null,
                        child: user?.profilePicture == null
                            ? Text(
                                user?.displayName.isNotEmpty == true
                                    ? user!.displayName[0].toUpperCase()
                                    : 'U',
                                style: const TextStyle(
                                    fontSize: 30,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600),
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      user?.displayName ?? 'User',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w600),
                    ),
                    Text(
                      user?.email ?? '',
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.76),
                          fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 18)
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _statItem(
                            'Properties', _myProperties, Icons.home_outlined),
                        _divider(),
                        _statItem(
                            'Listings', _myListings, Icons.store_outlined),
                        _divider(),
                        _statItem(
                            'Votes', _myVotes, Icons.how_to_vote_outlined),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  _sectionCard('Account Information', [
                    if (user?.firstName != null)
                      _infoRow(Icons.person_outlined, 'First Name',
                          user!.firstName!),
                    if (user?.lastName != null)
                      _infoRow(
                          Icons.person_outlined, 'Last Name', user!.lastName!),
                    _infoRow(Icons.email_outlined, 'Email', user?.email ?? ''),
                    if (user?.phoneNumber != null)
                      _infoRow(
                          Icons.phone_outlined, 'Phone', user!.phoneNumber!),
                  ]),
                  const SizedBox(height: 16),

                  _sectionCard('Settings', [
                    _menuItem(
                      Icons.edit_outlined,
                      'Edit Profile',
                      () async {
                        final updated = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                              builder: (_) => EditProfileScreen(user: user)),
                        );
                        if (updated == true) _loadMyStats();
                      },
                    ),
                    _menuItem(
                      Icons.lock_outlined,
                      'Change Password',
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) =>
                                ChangePasswordScreen(email: user?.email)),
                      ),
                    ),
                    _menuItem(Icons.notifications_outlined, 'Notifications',
                        () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const NotificationSettingsScreen()),
                      );
                    }),
                    _menuItem(Icons.help_outline, 'Help & Support', () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const HelpSupportScreen()),
                      );
                    }),
                    _menuItem(Icons.privacy_tip_outlined, 'Privacy Policy', () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const LegalInfoScreen(
                            title: 'Privacy Policy',
                            icon: Icons.privacy_tip_outlined,
                            body: _privacyPolicyContent,
                          ),
                        ),
                      );
                    }),
                    _menuItem(Icons.description_outlined, 'Terms of Service',
                        () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const LegalInfoScreen(
                            title: 'Terms of Service',
                            icon: Icons.description_outlined,
                            body: _termsOfServiceContent,
                          ),
                        ),
                      );
                    }),
                  ]),
                  const SizedBox(height: 16),

                  _sectionCard('Assets Registry', [
                    _menuItem(
                      Icons.inventory_2_outlined,
                      'Real, Home & Business Assets',
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const AssetsRegistryScreen()),
                      ),
                    ),
                    _menuItem(
                      Icons.support_agent_rounded,
                      'Contact a Valuer',
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const ConsultationScreen()),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 16),

                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _signOut,
                      icon: const Icon(Icons.logout, color: Color(0xFFD81B8A)),
                      label: const Text('Sign Out',
                          style: TextStyle(color: Color(0xFFD81B8A))),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFFD81B8A)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statItem(String label, int value, IconData icon) {
    return Column(children: [
      Icon(icon, color: _brandPink, size: 20),
      const SizedBox(height: 6),
      _statsLoading
          ? Container(
              height: 18,
              width: 30,
              decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(4)))
          : Text('$value',
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
      Text(label,
          style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
    ]);
  }

  Widget _divider() =>
      Container(height: 40, width: 1, color: AppTheme.borderColor);

  Widget _sectionCard(String title, List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 16)
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(title,
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary)),
          ),
          ...children,
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(children: [
        Icon(icon, size: 18, color: _brandPink),
        const SizedBox(width: 12),
        Text('$label: ',
            style:
                const TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
        Expanded(
            child: Text(value,
                style:
                    const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
                overflow: TextOverflow.ellipsis)),
      ]),
    );
  }

  Widget _menuItem(IconData icon, String label, VoidCallback onTap) {
    return ListTile(
      leading: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: _brandPink.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: _brandPink, size: 18),
      ),
      title: Text(label, style: const TextStyle(fontSize: 13)),
      trailing: const Icon(Icons.chevron_right,
          size: 18, color: AppTheme.textSecondary),
      onTap: onTap,
      dense: true,
    );
  }
}
