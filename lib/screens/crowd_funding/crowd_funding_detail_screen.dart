import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../providers/crowd_funding_provider.dart';
import '../../config/theme.dart';
import '../../models/crowd_funding_model.dart';
import '../../services/secure_checkout_service.dart';
import '../../utils/app_feedback.dart';

const Color _brandPink = Color(0xFFD81B8A);

class CrowdFundingDetailScreen extends StatefulWidget {
  final String propertyId;
  const CrowdFundingDetailScreen({super.key, required this.propertyId});

  @override
  State<CrowdFundingDetailScreen> createState() =>
      _CrowdFundingDetailScreenState();
}

class _CrowdFundingDetailScreenState extends State<CrowdFundingDetailScreen> {
  CrowdFundingProperty? _property;
  bool _loading = true;
  bool _contributing = false;
  bool _requestingJoin = false;
  int _currentImageIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadProperty();
  }

  Future<void> _loadProperty() async {
    final provider = Provider.of<CrowdFundingProvider>(context, listen: false);
    final property = await provider.getPropertyById(widget.propertyId);
    if (mounted) {
      setState(() {
        _property = property;
        _loading = false;
      });
    }
  }

  String _formatCurrency(double amount) {
    if (amount >= 1e9) return 'NGN ${(amount / 1e9).toStringAsFixed(1)}B';
    if (amount >= 1e6) return 'NGN ${(amount / 1e6).toStringAsFixed(1)}M';
    if (amount >= 1e3) return 'NGN ${(amount / 1e3).toStringAsFixed(0)}K';
    return 'NGN ${amount.toStringAsFixed(0)}';
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Flexible';
    return '${date.day}/${date.month}/${date.year}';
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

  Future<void> _startContribution(CrowdFundingProperty p) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      AppFeedback.show(
        context,
        'Please sign in before making a contribution.',
        type: AppFeedbackType.error,
      );
      return;
    }

    final amount = await _showContributionAmountSheet(p);
    if (amount == null) return;
    if (!mounted) return;

    final result = await SecureCheckoutService.start(
      context: context,
      amount: amount,
      email: user.email ?? 'contributor@mipripity.app',
      purpose: 'Crowd funding contribution',
    );
    if (!mounted) return;
    if (result == null || !result.success) {
      AppFeedback.show(
        context,
        'Payment was not completed. Please try again.',
        type: AppFeedbackType.info,
      );
      return;
    }

    setState(() => _contributing = true);
    final provider = context.read<CrowdFundingProvider>();
    final success = await provider.contribute(
      p.id,
      amount,
      null,
      paymentReference: result.reference,
    );
    await _loadProperty();
    if (!mounted) return;
    setState(() => _contributing = false);
    AppFeedback.show(
      context,
      success
          ? 'Contribution confirmed. Payment reference: ${result.reference}.'
          : 'Payment approved, but the contribution could not be saved.',
      type: success ? AppFeedbackType.success : AppFeedbackType.error,
    );
  }

  Future<void> _requestToJoin(CrowdFundingProperty p) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      AppFeedback.show(
        context,
        'Please sign in before requesting to join.',
        type: AppFeedbackType.error,
      );
      return;
    }
    if (user.id == p.userId) {
      AppFeedback.show(
        context,
        'You created this crowd fund.',
        type: AppFeedbackType.info,
      );
      return;
    }
    setState(() => _requestingJoin = true);
    final success = await context.read<CrowdFundingProvider>().requestToJoin(p);
    await _loadProperty();
    if (!mounted) return;
    setState(() => _requestingJoin = false);
    AppFeedback.show(
      context,
      success
          ? 'Request sent. The creator can review your request on their terms.'
          : 'Unable to send request right now.',
      type: success ? AppFeedbackType.success : AppFeedbackType.error,
    );
  }

  Future<double?> _showContributionAmountSheet(CrowdFundingProperty p) async {
    final controller = TextEditingController(
      text: p.minContribution.toStringAsFixed(0),
    );
    final remaining =
        (p.targetAmount - p.currentAmount).clamp(0.0, double.infinity);
    final quickAmounts = <double>{
      p.minContribution,
      if (p.minContribution * 2 <= remaining) p.minContribution * 2,
      if (p.minContribution * 5 <= remaining) p.minContribution * 5,
      if (p.maxContribution != null) p.maxContribution!,
    }.where((value) => value > 0).take(4).toList();

    return showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 16,
        ),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppTheme.borderColor),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.14),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: _brandPink.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(
                      Icons.volunteer_activism,
                      color: _brandPink,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Choose contribution',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: quickAmounts
                    .map(
                      (amount) => ChoiceChip(
                        selected: controller.text == amount.toStringAsFixed(0),
                        label: Text(_formatCurrency(amount)),
                        onSelected: (_) =>
                            controller.text = amount.toStringAsFixed(0),
                        selectedColor: AppTheme.primaryColor,
                        labelStyle: TextStyle(
                          color: controller.text == amount.toStringAsFixed(0)
                              ? Colors.white
                              : AppTheme.primaryColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Amount (NGN)',
                  helperText:
                      'Min ${_formatCurrency(p.minContribution)}${p.maxContribution == null ? '' : ' • Max ${_formatCurrency(p.maxContribution!)}'}',
                  prefixIcon: const Icon(Icons.payments_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    final amount =
                        double.tryParse(controller.text.replaceAll(',', ''));
                    final max = p.maxContribution ?? remaining;
                    if (amount == null || amount <= 0) {
                      AppFeedback.show(
                        context,
                        'Enter a valid contribution amount.',
                        type: AppFeedbackType.error,
                      );
                      return;
                    }
                    if (amount < p.minContribution) {
                      AppFeedback.show(
                        context,
                        'Contribution cannot be below the campaign minimum.',
                        type: AppFeedbackType.error,
                      );
                      return;
                    }
                    if (amount > max || amount > remaining) {
                      AppFeedback.show(
                        context,
                        'Contribution is above the available campaign limit.',
                        type: AppFeedbackType.error,
                      );
                      return;
                    }
                    Navigator.pop(sheetContext, amount);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: const Text(
                    'Continue to Payment',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        body: Center(
          child: CircularProgressIndicator(color: AppTheme.primaryColor),
        ),
      );
    }

    if (_property == null) {
      return Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        appBar: AppBar(title: const Text('Campaign')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 60,
                color: AppTheme.textSecondary.withValues(alpha: 0.5),
              ),
              const SizedBox(height: 16),
              const Text(
                'Campaign not found',
                style: TextStyle(fontSize: 14, color: AppTheme.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    final p = _property!;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: CustomScrollView(
        slivers: [
          _buildHeroAppBar(p),
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildCampaignIdentity(p),
                _buildFundingVisualization(p),
                _buildInvestmentRules(p),
                _buildJoinRequestSection(p),
                _buildDescriptionSection(p),
                if (p.features.isNotEmpty) _buildFeaturesSection(p),
                _buildContributorsSection(p),
                const SizedBox(height: 104),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildContributeButton(p),
    );
  }

  Widget _buildHeroAppBar(CrowdFundingProperty p) {
    final progress = (p.fundingPercentage / 100).clamp(0.0, 1.0).toDouble();

    return SliverAppBar(
      expandedHeight: 318,
      pinned: true,
      elevation: 0,
      backgroundColor: AppTheme.backgroundColor,
      surfaceTintColor: Colors.transparent,
      leading: _roundIconButton(
        Icons.arrow_back,
        () => Navigator.pop(context),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: _roundIconButton(Icons.share_outlined, () {}),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            p.media.isNotEmpty
                ? PageView.builder(
                    itemCount: p.media.length,
                    onPageChanged: (i) =>
                        setState(() => _currentImageIndex = i),
                    itemBuilder: (_, i) => Image.network(
                      p.media[i].mediaUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _heroPlaceholder(),
                    ),
                  )
                : _heroPlaceholder(),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppTheme.primaryDark.withValues(alpha: 0.1),
                    AppTheme.primaryDark.withValues(alpha: 0.9),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 18,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _StatusPill(
                          label: p.status.toUpperCase(),
                          color: _getStatusColor(p.status),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          p.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 23,
                            fontWeight: FontWeight.w800,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              color: _brandPink,
                              size: 16,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                p.location,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.84),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  _FundingRing(
                    progress: progress,
                    label: '${p.fundingPercentage}%',
                  ),
                ],
              ),
            ),
            if (p.media.length > 1)
              Positioned(
                bottom: 8,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    p.media.length,
                    (i) => AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == _currentImageIndex ? 18 : 6,
                      height: 5,
                      decoration: BoxDecoration(
                        color: i == _currentImageIndex
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCampaignIdentity(CrowdFundingProperty p) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: _surfaceDecoration(),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  label: 'Property Value',
                  value: _formatCurrency(p.price),
                  icon: Icons.home_work_outlined,
                  color: AppTheme.primaryColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricTile(
                  label: 'Deadline',
                  value: _formatDate(p.deadline),
                  icon: Icons.event_outlined,
                  color: _brandPink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  label: 'Target',
                  value: _formatCurrency(p.targetAmount),
                  icon: Icons.flag_outlined,
                  color: AppTheme.primaryColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricTile(
                  label: 'Backers',
                  value: '${p.contributions.length}',
                  icon: Icons.groups_outlined,
                  color: _brandPink,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFundingVisualization(CrowdFundingProperty p) {
    final progress = (p.fundingPercentage / 100).clamp(0.0, 1.0).toDouble();
    final remaining =
        (p.targetAmount - p.currentAmount).clamp(0.0, double.infinity);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryColor, AppTheme.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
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
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.insights_outlined,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Funding progress',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.74),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _formatCurrency(p.currentAmount),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              _FundingRing(
                  progress: progress, label: '${p.fundingPercentage}%'),
            ],
          ),
          const SizedBox(height: 18),
          _ProgressBar(progress: progress, light: true),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _DarkMetric(
                  label: 'Target',
                  value: _formatCurrency(p.targetAmount),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _DarkMetric(
                  label: 'Remaining',
                  value: _formatCurrency(remaining.toDouble()),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInvestmentRules(CrowdFundingProperty p) {
    return _buildSection(
      'Contribution Details',
      Icons.monetization_on_outlined,
      child: Column(
        children: [
          _RuleRow(
            label: 'Minimum contribution',
            value: _formatCurrency(p.minContribution),
            icon: Icons.south_west_outlined,
          ),
          _RuleRow(
            label: 'Maximum per person',
            value: p.maxContribution == null
                ? 'No cap'
                : _formatCurrency(p.maxContribution!),
            icon: Icons.north_east_outlined,
          ),
          _RuleRow(
            label: 'Campaign deadline',
            value: _formatDate(p.deadline),
            icon: Icons.calendar_today_outlined,
          ),
        ],
      ),
    );
  }

  Widget _buildJoinRequestSection(CrowdFundingProperty p) {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId != null && userId == p.userId) return const SizedBox.shrink();
    final hasRequested =
        userId != null && p.invitations.any((item) => item.inviteeId == userId);

    return _buildSection(
      'Join On Creator Terms',
      Icons.person_add_alt_1_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Send a request to the creator before joining this crowd fund. The creator can review your profile, campaign terms and contribution fit before accepting.',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 12,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: hasRequested || _requestingJoin
                  ? null
                  : () => _requestToJoin(p),
              icon: _requestingJoin
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppTheme.primaryColor,
                      ),
                    )
                  : Icon(
                      hasRequested
                          ? Icons.mark_email_read_outlined
                          : Icons.person_add_alt_1,
                      size: 18,
                    ),
              label: Text(
                hasRequested
                    ? 'Request Pending'
                    : _requestingJoin
                        ? 'Sending Request...'
                        : 'Request to Join',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.primaryColor,
                side: BorderSide(
                  color: hasRequested
                      ? AppTheme.borderColor
                      : AppTheme.primaryColor,
                  width: 1.2,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDescriptionSection(CrowdFundingProperty p) {
    return _buildSection(
      'About This Campaign',
      Icons.description_outlined,
      child: Text(
        p.description.isEmpty ? 'No description supplied.' : p.description,
        style: const TextStyle(
          color: AppTheme.textSecondary,
          fontSize: 13,
          height: 1.65,
        ),
      ),
    );
  }

  Widget _buildFeaturesSection(CrowdFundingProperty p) {
    return _buildSection(
      'Property Features',
      Icons.check_circle_outline,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: p.features
            .map(
              (feature) => Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppTheme.primaryColor.withValues(alpha: 0.13),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_circle,
                      size: 14,
                      color: _brandPink,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      feature,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _buildContributorsSection(CrowdFundingProperty p) {
    return _buildSection(
      'Contribution Activity',
      Icons.people_outline,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  label: 'Contributors',
                  value: '${p.contributions.length}',
                  icon: Icons.groups_outlined,
                  color: AppTheme.primaryColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricTile(
                  label: 'Invitations',
                  value: '${p.invitations.length}',
                  icon: Icons.mark_email_read_outlined,
                  color: _brandPink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (p.contributions.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.backgroundColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.borderColor),
              ),
              child: const Text(
                'No recorded contributions yet.',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            )
          else
            Column(
              children: p.contributions
                  .take(3)
                  .map((item) => _ContributionRow(item: item))
                  .toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildContributeButton(CrowdFundingProperty p) {
    if (p.status != 'active') return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: SafeArea(
        child: SizedBox(
          width: double.infinity,
          height: 54,
          child: ElevatedButton(
            onPressed: _contributing ? null : () => _startContribution(p),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              elevation: 0,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _contributing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.volunteer_activism, size: 20),
                const SizedBox(width: 10),
                Text(
                  _contributing ? 'Confirming...' : 'Contribute Now',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSection(String title, IconData icon, {required Widget child}) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(18),
      decoration: _surfaceDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppTheme.primaryColor, size: 19),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _roundIconButton(IconData icon, VoidCallback onTap) {
    return Container(
      margin: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: IconButton(
        icon: Icon(icon, color: AppTheme.textPrimary, size: 20),
        onPressed: onTap,
      ),
    );
  }

  BoxDecoration _surfaceDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppTheme.borderColor),
      boxShadow: [
        BoxShadow(
          color: AppTheme.primaryColor.withValues(alpha: 0.06),
          blurRadius: 18,
          offset: const Offset(0, 9),
        ),
      ],
    );
  }

  Widget _heroPlaceholder() => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppTheme.primaryColor, AppTheme.primaryDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: Icon(
            Icons.home_work_outlined,
            size: 92,
            color: Colors.white.withValues(alpha: 0.72),
          ),
        ),
      );
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _MetricTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.12)),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.82),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 17),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 9,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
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

class _DarkMetric extends StatelessWidget {
  final String label;
  final String value;

  const _DarkMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Colors.white.withValues(alpha: 0.13)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.68),
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _RuleRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _RuleRow({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: _brandPink.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: _brandPink, size: 17),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _ContributionRow extends StatelessWidget {
  final CrowdFundingContribution item;

  const _ContributionRow({required this.item});

  String _formatCurrency(double amount) {
    if (amount >= 1e6) return 'NGN ${(amount / 1e6).toStringAsFixed(1)}M';
    if (amount >= 1e3) return 'NGN ${(amount / 1e3).toStringAsFixed(0)}K';
    return 'NGN ${amount.toStringAsFixed(0)}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.volunteer_activism,
              color: AppTheme.primaryColor,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _formatCurrency(item.amount),
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.paymentStatus.toUpperCase(),
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (item.contributionPercentage != null)
            Text(
              '${item.contributionPercentage!.toStringAsFixed(1)}%',
              style: const TextStyle(
                color: _brandPink,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
        ],
      ),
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
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  final double progress;
  final bool light;

  const _ProgressBar({required this.progress, this.light = false});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        height: 10,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Container(
              color: light
                  ? Colors.white.withValues(alpha: 0.18)
                  : AppTheme.borderColor,
            ),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: progress.clamp(0.0, 1.0).toDouble(),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: light
                        ? [Colors.white, _brandPink]
                        : [AppTheme.primaryColor, _brandPink],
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

  const _FundingRing({required this.progress, required this.label});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 74,
      height: 74,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size.square(74),
            painter: _RingPainter(progress.clamp(0.0, 1.0).toDouble()),
          ),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;

  _RingPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 7.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final track = Paint()
      ..color = Colors.white.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    final fill = Paint()
      ..shader = const SweepGradient(
        colors: [_brandPink, Colors.white, _brandPink],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, -1.5708, 6.2831, false, track);
    canvas.drawArc(rect, -1.5708, 6.2831 * progress, false, fill);
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
