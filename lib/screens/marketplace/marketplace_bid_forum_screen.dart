import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/theme.dart';
import '../../models/marketplace_listing.dart';
import '../../utils/app_feedback.dart';

class MarketplaceBidForumScreen extends StatefulWidget {
  final MarketplaceListing listing;
  final Map<String, dynamic>? initialCurrentDeposit;
  final List<Map<String, dynamic>> initialDeposits;

  const MarketplaceBidForumScreen({
    super.key,
    required this.listing,
    this.initialCurrentDeposit,
    this.initialDeposits = const [],
  });

  @override
  State<MarketplaceBidForumScreen> createState() =>
      _MarketplaceBidForumScreenState();
}

class _MarketplaceBidForumScreenState extends State<MarketplaceBidForumScreen> {
  static const _pink = Color(0xFFD81B8A);
  final _supabase = Supabase.instance.client;
  final _messageController = TextEditingController();
  final _money = NumberFormat.compactCurrency(symbol: 'NGN ', decimalDigits: 1);

  bool _loading = true;
  bool _sending = false;
  List<Map<String, dynamic>> _bids = [];
  List<Map<String, dynamic>> _messages = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _seedInitialBids();
    });

    try {
      final bids = await _supabase
          .from('marketplace_deposits')
          .select()
          .eq('listing_id', widget.listing.id)
          .eq('payment_status', 'completed')
          .order('amount', ascending: false);
      if (!mounted) return;
      setState(() {
        _bids = _mergeBidRows(List<Map<String, dynamic>>.from(bids as List));
      });
    } catch (e) {
      if (!mounted) return;
      AppFeedback.show(
        context,
        'Could not load every bidder. Your own completed deposit will still appear here.',
        type: AppFeedbackType.info,
      );
    }

    try {
      final messages = await _supabase
          .from('marketplace_bid_messages')
          .select()
          .eq('listing_id', widget.listing.id)
          .order('created_at', ascending: true);
      if (!mounted) return;
      setState(() {
        _messages = List<Map<String, dynamic>>.from(messages as List);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _messages = []);
      if (e.toString().contains('marketplace_bid_messages')) {
        AppFeedback.show(
          context,
          'Bid forum messages table is not set up yet. Apply marketplace_bid_forum_schema.sql in Supabase.',
          type: AppFeedbackType.info,
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _seedInitialBids() {
    _bids = _mergeBidRows(widget.initialDeposits);
  }

  List<Map<String, dynamic>> _mergeBidRows(List<Map<String, dynamic>> rows) {
    final merged = <String, Map<String, dynamic>>{};
    for (final row in rows) {
      final id =
          (row['id'] ?? row['payment_reference'] ?? row.hashCode).toString();
      merged[id] = Map<String, dynamic>.from(row);
    }
    final current = widget.initialCurrentDeposit;
    if (current != null) {
      final id = (current['id'] ?? current['payment_reference'] ?? 'current')
          .toString();
      merged[id] = Map<String, dynamic>.from(current);
    }
    final list = merged.values
        .where((row) =>
            (row['payment_status'] ?? 'completed').toString().toLowerCase() ==
            'completed')
        .toList()
      ..sort((a, b) => _number(b['amount']).compareTo(_number(a['amount'])));
    return list;
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    final user = _supabase.auth.currentUser;
    if (text.isEmpty) return;
    if (user == null) {
      AppFeedback.show(context, 'Please sign in to send a bidder message.',
          type: AppFeedbackType.error);
      return;
    }
    if (!_canMessage(user.id)) {
      AppFeedback.show(
        context,
        'Only bidders with a recorded deposit or the listing owner can message here.',
        type: AppFeedbackType.error,
      );
      return;
    }

    setState(() => _sending = true);
    try {
      final payload = {
        'listing_id': widget.listing.id,
        'user_id': user.id,
        'sender_name': user.email ?? 'Bidder',
        'message': text,
        'message_type': 'chat',
      };
      await _supabase.from('marketplace_bid_messages').insert(payload);
      _messageController.clear();
      if (mounted) {
        setState(() {
          _messages = [
            ..._messages,
            {
              ...payload,
              'id': DateTime.now().microsecondsSinceEpoch.toString(),
              'created_at': DateTime.now().toIso8601String(),
            },
          ];
        });
      }
      await _load();
    } catch (e) {
      if (!mounted) return;
      debugPrint('Bid forum message insert error: $e');
      AppFeedback.show(
        context,
        _friendlySendError(e),
        type: AppFeedbackType.error,
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  bool _canMessage(String userId) {
    if (widget.listing.userId == userId) return true;
    if (widget.initialCurrentDeposit?['user_id'] == userId) return true;
    return _bids.any((bid) => bid['user_id'] == userId);
  }

  String _friendlySendError(Object error) {
    final raw = error.toString();
    final lower = raw.toLowerCase();
    if (lower.contains('row-level security') || lower.contains('rls')) {
      return 'Message was blocked by Supabase policy. Run marketplace_bid_forum_policy_fix.sql, then try again.';
    }
    if (lower.contains('marketplace_bid_messages') ||
        lower.contains('schema cache')) {
      return 'Bid forum table needs a schema refresh. Run the policy fix SQL, then refresh the app.';
    }
    if (lower.contains('permission denied')) {
      return 'Supabase denied message access. Please apply the bidder forum policy fix.';
    }
    return 'Message could not be sent: $raw';
  }

  @override
  Widget build(BuildContext context) {
    final highestBid = _bids.isEmpty ? null : _bids.first;
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundColor,
        foregroundColor: AppTheme.textPrimary,
        title: const Text('Bidder Forum'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryColor),
            )
          : RefreshIndicator(
              color: AppTheme.primaryColor,
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                children: [
                  _hero(highestBid),
                  const SizedBox(height: 14),
                  _biddersPanel(),
                  const SizedBox(height: 14),
                  _messagesPanel(),
                ],
              ),
            ),
    );
  }

  Widget _hero(Map<String, dynamic>? highestBid) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.gavel_rounded, color: Colors.white, size: 30),
          const SizedBox(height: 14),
          Text(
            widget.listing.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            highestBid == null
                ? 'No completed bidder deposit yet.'
                : 'Leading bid: ${_formatMoney(_number(highestBid['amount']))}',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.76),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _biddersPanel() {
    return _surface(
      title: 'Bidders',
      icon: Icons.groups_2_outlined,
      child: _bids.isEmpty
          ? const Text(
              'Completed deposits will appear here as bidder entries.',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            )
          : Column(
              children: _bids.asMap().entries.map((entry) {
                final index = entry.key;
                final bid = entry.value;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: index == 0
                        ? _pink.withValues(alpha: 0.08)
                        : AppTheme.backgroundColor,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: index == 0
                          ? _pink.withValues(alpha: 0.25)
                          : AppTheme.borderColor,
                    ),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: AppTheme.primaryColor,
                        child: Text(
                          '${index + 1}',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              index == 0 ? 'Leading bidder' : 'Bidder',
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Reference ${(bid['payment_reference'] ?? '').toString()}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        _formatMoney(_number(bid['amount'])),
                        style: const TextStyle(
                          color: AppTheme.primaryColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
    );
  }

  Widget _messagesPanel() {
    final user = _supabase.auth.currentUser;
    final canMessage = user != null && _canMessage(user.id);
    return _surface(
      title: 'Bid Messages',
      icon: Icons.forum_outlined,
      child: Column(
        children: [
          if (_messages.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'Messages from selected bidders and the lister will appear here until the final buyer is selected.',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            )
          else
            ..._messages.map(_messageBubble),
          TextField(
            controller: _messageController,
            enabled: canMessage && !_sending,
            minLines: 1,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: canMessage
                  ? 'Send message to bidder forum...'
                  : 'Make a deposit to join bidder messages',
              suffixIcon: IconButton(
                onPressed: canMessage && !_sending ? _sendMessage : null,
                icon: _sending
                    ? const SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_rounded),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _messageBubble(Map<String, dynamic> message) {
    final mine = message['user_id'] == _supabase.auth.currentUser?.id;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 330),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: mine ? AppTheme.primaryColor : AppTheme.backgroundColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: mine ? AppTheme.primaryColor : AppTheme.borderColor,
          ),
        ),
        child: Column(
          crossAxisAlignment:
              mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(
              (message['sender_name'] ?? 'Bidder').toString(),
              style: TextStyle(
                color: mine ? Colors.white70 : AppTheme.textSecondary,
                fontSize: 9.5,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              (message['message'] ?? '').toString(),
              style: TextStyle(
                color: mine ? Colors.white : AppTheme.textPrimary,
                fontSize: 12,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _surface({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: _pink, size: 19),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          child,
        ],
      ),
    );
  }

  String _formatMoney(double amount) => _money.format(amount);

  double _number(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.replaceAll(',', '')) ?? 0;
    return 0;
  }
}
