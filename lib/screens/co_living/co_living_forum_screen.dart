import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../models/marketplace_listing.dart';
import '../../providers/auth_provider.dart';
import '../../providers/co_living_provider.dart';
import '../../widgets/app_bottom_nav.dart';
import 'co_living_request_screen.dart';

class CoLivingForumScreen extends StatefulWidget {
  final MarketplaceListing listing;

  const CoLivingForumScreen({super.key, required this.listing});

  @override
  State<CoLivingForumScreen> createState() => _CoLivingForumScreenState();
}

class _CoLivingForumScreenState extends State<CoLivingForumScreen> {
  static const _brandPink = Color(0xFFD81B8A);
  static final _amountFormat = NumberFormat.decimalPattern();
  final _messageController = TextEditingController();
  final _savingController = TextEditingController();
  bool _accessChecked = false;
  bool _canViewForum = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkForumAccess();
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _savingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<CoLivingProvider>(context);
    final rentTarget = _rentAmount(widget.listing);
    final progress = rentTarget <= 0
        ? 0.0
        : (provider.totalSaved / rentTarget).clamp(0.0, 1.0).toDouble();

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Co-Living Forum'),
        backgroundColor: AppTheme.backgroundColor,
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: -1),
      body: !_accessChecked
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryColor),
            )
          : !_canViewForum
              ? _joinRequired()
              : RefreshIndicator(
                  color: AppTheme.primaryColor,
                  onRefresh: () => provider.fetchForum(widget.listing.id),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
                    children: [
                      _forumHero(),
                      const SizedBox(height: 14),
                      if (provider.error != null) _errorBox(provider.error!),
                      if (provider.error != null) const SizedBox(height: 14),
                      _savingsPanel(provider, rentTarget, progress),
                      const SizedBox(height: 14),
                      _occupantsPanel(provider),
                      const SizedBox(height: 14),
                      _messagesPanel(provider),
                    ],
                  ),
                ),
    );
  }

  Widget _joinRequired() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _forumHero(),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _brandPink.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.lock_outline_rounded,
                    color: _brandPink, size: 24),
              ),
              const SizedBox(height: 14),
              const Text(
                'Join before viewing this forum',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 7),
              const Text(
                'Only occupants who have joined this listing can view the forum, connect with others and participate in rent savings.',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          CoLivingRequestScreen(listing: widget.listing),
                    ),
                  ),
                  icon: const Icon(Icons.group_add_rounded),
                  label: const Text('Join Co-Living'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _forumHero() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: widget.listing.primaryImage.isEmpty
                ? Container(
                    width: 94,
                    height: 98,
                    color: AppTheme.borderColor,
                    child: const Icon(Icons.apartment_rounded),
                  )
                : Image.network(
                    widget.listing.primaryImage,
                    width: 94,
                    height: 98,
                    fit: BoxFit.cover,
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: _brandPink.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'Property forum',
                    style: TextStyle(
                      color: _brandPink,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.listing.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  widget.listing.location,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _savingsPanel(
    CoLivingProvider provider,
    double rentTarget,
    double progress,
  ) {
    return _panel(
      title: 'Shared Rent Progress',
      icon: Icons.savings_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  'NGN ${_formatAmount(provider.totalSaved)}',
                  style: const TextStyle(
                    color: AppTheme.primaryColor,
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Text(
                'of NGN ${_formatAmount(rentTarget)}',
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.08),
              valueColor: const AlwaysStoppedAnimation<Color>(_brandPink),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _savingController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Pledge amount',
                    prefixText: 'NGN ',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: provider.isLoading ? null : _pledgeSaving,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _brandPink,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  child: const Text('Save'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _occupantsPanel(CoLivingProvider provider) {
    return _panel(
      title: 'Interested Occupants',
      icon: Icons.diversity_3_outlined,
      child: provider.isLoading && provider.requests.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(color: AppTheme.primaryColor),
              ),
            )
          : provider.requests.isEmpty
              ? const Text(
                  'No occupants have joined this apartment yet.',
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                )
              : Column(
                  children: provider.requests.map(_occupantTile).toList(),
                ),
    );
  }

  Widget _occupantTile(Map<String, dynamic> request) {
    final status = (request['pairing_status'] ?? '').toString();
    final isSearching = status == 'searching';
    final details = request['details'] is Map
        ? Map<String, dynamic>.from(request['details'] as Map)
        : <String, dynamic>{};
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.primaryColor, _brandPink],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.person_rounded,
                    color: Colors.white, size: 19),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  (request['full_name'] ?? 'Occupant').toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              _chip(isSearching ? 'Searching' : 'Connected'),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            (request['living_condition'] ?? '').toString(),
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 12,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            (request['preferred_pair'] ?? '').toString(),
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              height: 1.45,
            ),
          ),
          if (details.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                if ((details['age'] ?? '').toString().isNotEmpty)
                  _detailChip('Age ${details['age']}'),
                if ((details['gender'] ?? '').toString().isNotEmpty)
                  _detailChip(details['gender'].toString()),
                if ((details['occupation'] ?? '').toString().isNotEmpty)
                  _detailChip(details['occupation'].toString()),
                if ((details['religion'] ?? '').toString().isNotEmpty)
                  _detailChip(details['religion'].toString()),
                if ((details['ethnicity'] ?? '').toString().isNotEmpty)
                  _detailChip(details['ethnicity'].toString()),
              ],
            ),
            if ((details['personality'] ?? '').toString().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                details['personality'].toString(),
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ],
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.phone_outlined,
                  size: 14, color: AppTheme.textSecondary),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  (request['phone'] ?? '').toString(),
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ),
              Text(
                'NGN ${_formatAmount(_number(request['target_contribution']))}',
                style: const TextStyle(
                  color: AppTheme.primaryColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _messagesPanel(CoLivingProvider provider) {
    return _panel(
      title: 'Forum Conversation',
      icon: Icons.forum_outlined,
      child: Column(
        children: [
          if (provider.messages.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'The forum is ready. Start the conversation around viewing, pairing and savings.',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
              ),
            )
          else
            ...provider.messages.map(_messageBubble),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _messageController,
                  minLines: 1,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    hintText: 'Write to this forum...',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.primaryColor, _brandPink],
                  ),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: IconButton(
                  onPressed: provider.isLoading ? null : _sendMessage,
                  icon: const Icon(Icons.send_rounded, color: Colors.white),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _messageBubble(Map<String, dynamic> message) {
    final isSystem = message['message_type'] == 'system';
    return Align(
      alignment: isSystem ? Alignment.center : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSystem
              ? _brandPink.withValues(alpha: 0.09)
              : AppTheme.primaryColor.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isSystem)
              Text(
                (message['sender_name'] ?? 'Member').toString(),
                style: const TextStyle(
                  color: AppTheme.primaryColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            if (!isSystem) const SizedBox(height: 3),
            Text(
              (message['message'] ?? '').toString(),
              style: TextStyle(
                color: isSystem ? _brandPink : AppTheme.textPrimary,
                fontSize: 12,
                height: 1.4,
                fontWeight: isSystem ? FontWeight.w700 : FontWeight.w300,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _panel({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: _brandPink, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _chip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: _brandPink.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: _brandPink,
          fontSize: 10,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _detailChip(String label) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppTheme.borderColor),
        ),
        child: Text(
          label,
          style: const TextStyle(color: AppTheme.textPrimary, fontSize: 10),
        ),
      );

  Widget _errorBox(String message) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.errorColor.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        message,
        style: const TextStyle(color: AppTheme.errorColor, fontSize: 12),
      ),
    );
  }

  Future<void> _pledgeSaving() async {
    final amount = double.tryParse(_savingController.text.replaceAll(',', ''));
    if (amount == null || amount <= 0) {
      _snack('Enter a valid savings amount.', AppTheme.errorColor);
      return;
    }

    final provider = Provider.of<CoLivingProvider>(context, listen: false);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final ok = await provider.pledgeSavings(
      listingId: widget.listing.id,
      amount: amount,
      contributorName: auth.currentUser?.displayName ?? 'Member',
    );
    if (!mounted) return;
    if (ok) {
      _savingController.clear();
      _snack('Savings pledge added.', AppTheme.primaryColor);
    } else {
      _snack(
          provider.error ?? 'Unable to pledge savings.', AppTheme.errorColor);
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    final provider = Provider.of<CoLivingProvider>(context, listen: false);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final ok = await provider.addMessage(
      listingId: widget.listing.id,
      message: text,
      senderName: auth.currentUser?.displayName ?? 'Member',
    );
    if (!mounted) return;
    if (ok) {
      _messageController.clear();
    } else {
      _snack(provider.error ?? 'Unable to send message.', AppTheme.errorColor);
    }
  }

  void _snack(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: color),
    );
  }

  double _rentAmount(MarketplaceListing listing) {
    final rawRent = listing.rawData['monthly_rent_amount'];
    return rawRent is num
        ? rawRent.toDouble()
        : double.tryParse(rawRent?.toString() ?? '') ?? listing.price;
  }

  double _number(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }

  String _formatAmount(double value) {
    return _amountFormat.format(value.round());
  }

  Future<void> _checkForumAccess() async {
    final provider = Provider.of<CoLivingProvider>(context, listen: false);
    final hasJoined = await provider.hasCurrentUserJoined(widget.listing.id);
    if (!mounted) return;

    setState(() {
      _accessChecked = true;
      _canViewForum = hasJoined;
    });

    if (hasJoined) {
      await provider.fetchForum(widget.listing.id);
    }
  }
}
