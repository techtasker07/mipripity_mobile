import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CoLivingProvider with ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;

  bool _isLoading = false;
  String? _error;
  List<Map<String, dynamic>> _requests = [];
  List<Map<String, dynamic>> _messages = [];
  List<Map<String, dynamic>> _savings = [];
  final Set<String> _joinedListingIds = {};
  final Map<String, int> _requestCountsByListing = {};

  bool get isLoading => _isLoading;
  String? get error => _error;
  List<Map<String, dynamic>> get requests => _requests;
  List<Map<String, dynamic>> get messages => _messages;
  List<Map<String, dynamic>> get savings => _savings;
  Set<String> get joinedListingIds => Set.unmodifiable(_joinedListingIds);
  Map<String, int> get requestCountsByListing =>
      Map.unmodifiable(_requestCountsByListing);

  Future<void> fetchJoinedListings() async {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      _joinedListingIds.clear();
      notifyListeners();
      return;
    }

    try {
      final rows = await _supabase
          .from('co_living_requests')
          .select('listing_id')
          .eq('user_id', user.id)
          .eq('status', 'active');

      _joinedListingIds
        ..clear()
        ..addAll(
          List<Map<String, dynamic>>.from(rows as List)
              .map((row) => row['listing_id']?.toString())
              .whereType<String>(),
        );
    } catch (e) {
      _error = _friendlyError(e);
      debugPrint('Fetch joined co-living listings error: $e');
    } finally {
      notifyListeners();
    }
  }

  Future<void> fetchRequestCounts() async {
    try {
      final rows = await _supabase
          .from('co_living_requests')
          .select('listing_id')
          .eq('status', 'active');
      _requestCountsByListing.clear();
      for (final row in List<Map<String, dynamic>>.from(rows as List)) {
        final listingId = row['listing_id']?.toString();
        if (listingId == null) continue;
        _requestCountsByListing[listingId] =
            (_requestCountsByListing[listingId] ?? 0) + 1;
      }
    } catch (e) {
      _error = _friendlyError(e);
      debugPrint('Fetch co-living request counts error: $e');
    } finally {
      notifyListeners();
    }
  }

  Future<bool> hasCurrentUserJoined(String listingId) async {
    final user = _supabase.auth.currentUser;
    if (user == null) return false;

    try {
      final request = await _supabase
          .from('co_living_requests')
          .select('id')
          .eq('listing_id', listingId)
          .eq('user_id', user.id)
          .maybeSingle();
      return request != null;
    } catch (e) {
      _error = _friendlyError(e);
      notifyListeners();
      return false;
    }
  }

  Future<void> fetchForum(String listingId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _ensureForum(listingId: listingId);

      final results = await Future.wait<dynamic>([
        _supabase
            .from('co_living_requests')
            .select()
            .eq('listing_id', listingId)
            .order('created_at', ascending: false),
        _supabase
            .from('co_living_messages')
            .select()
            .eq('listing_id', listingId)
            .order('created_at', ascending: true),
        _supabase
            .from('co_living_savings')
            .select()
            .eq('listing_id', listingId)
            .order('created_at', ascending: false),
      ]);

      _requests = List<Map<String, dynamic>>.from(results[0] as List);
      _messages = List<Map<String, dynamic>>.from(results[1] as List);
      _savings = List<Map<String, dynamic>>.from(results[2] as List);
    } catch (e) {
      _error = _friendlyError(e);
      debugPrint('Co-living forum error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createRequest({
    required String listingId,
    required String listingTitle,
    required String fullName,
    required String phone,
    required String livingCondition,
    required String preferredPair,
    required String pairingStatus,
    required double targetContribution,
    Map<String, dynamic>? details,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final user = _supabase.auth.currentUser;
      if (user == null) throw Exception('Please sign in to join co-living.');

      final forumId = await _ensureForum(
        listingId: listingId,
        listingTitle: listingTitle,
      );

      final row = await _supabase
          .from('co_living_requests')
          .insert({
            'forum_id': forumId,
            'listing_id': listingId,
            'user_id': user.id,
            'full_name': fullName,
            'phone': phone,
            'living_condition': livingCondition,
            'preferred_pair': preferredPair,
            'pairing_status': pairingStatus,
            'target_contribution': targetContribution,
            'details': details ?? const {},
            'status': 'active',
          })
          .select('id')
          .single();

      await _supabase.from('co_living_messages').insert({
        'forum_id': forumId,
        'listing_id': listingId,
        'user_id': user.id,
        'request_id': row['id'],
        'sender_name': fullName,
        'message':
            '$fullName joined this co-living request and is ready to connect.',
        'message_type': 'system',
      });

      await fetchForum(listingId);
      await fetchRequestCounts();
      _joinedListingIds.add(listingId);
      notifyListeners();
      return true;
    } catch (e) {
      _error = _friendlyError(e);
      debugPrint('Create co-living request error: $e');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> addMessage({
    required String listingId,
    required String message,
    required String senderName,
  }) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) throw Exception('Please sign in to post.');
      final forumId = await _ensureForum(listingId: listingId);

      await _supabase.from('co_living_messages').insert({
        'forum_id': forumId,
        'listing_id': listingId,
        'user_id': user.id,
        'sender_name': senderName,
        'message': message,
        'message_type': 'chat',
      });
      await fetchForum(listingId);
      return true;
    } catch (e) {
      _error = _friendlyError(e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> pledgeSavings({
    required String listingId,
    required double amount,
    required String contributorName,
  }) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) throw Exception('Please sign in to save.');
      final forumId = await _ensureForum(listingId: listingId);

      await _supabase.from('co_living_savings').insert({
        'forum_id': forumId,
        'listing_id': listingId,
        'user_id': user.id,
        'contributor_name': contributorName,
        'amount': amount,
        'status': 'pledged',
      });
      await fetchForum(listingId);
      return true;
    } catch (e) {
      _error = _friendlyError(e);
      notifyListeners();
      return false;
    }
  }

  Future<String> _ensureForum({
    required String listingId,
    String? listingTitle,
  }) async {
    final existing = await _supabase
        .from('co_living_forums')
        .select('id')
        .eq('listing_id', listingId)
        .maybeSingle();
    if (existing != null) return existing['id'] as String;

    final userId = _supabase.auth.currentUser?.id;
    final inserted = await _supabase
        .from('co_living_forums')
        .insert({
          'listing_id': listingId,
          'title': listingTitle == null
              ? 'Co-living forum'
              : 'Co-living: $listingTitle',
          'created_by': userId,
          'status': 'open',
        })
        .select('id')
        .single();
    return inserted['id'] as String;
  }

  double get totalSaved {
    return _savings.fold(0.0, (sum, item) {
      final value = item['amount'];
      return sum + (value is num ? value.toDouble() : 0.0);
    });
  }

  String _friendlyError(Object e) {
    final message = e.toString();
    if (message.contains('co_living_')) {
      return 'Co-living tables are not set up yet. Run the co_living_schema.sql file in Supabase.';
    }
    return message;
  }
}
