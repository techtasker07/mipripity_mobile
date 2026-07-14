import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/crowd_funding_model.dart';

class CrowdFundingFriend {
  final String id;
  final String? firstName;
  final String? lastName;
  final String? email;
  final String? phoneNumber;

  const CrowdFundingFriend({
    required this.id,
    this.firstName,
    this.lastName,
    this.email,
    this.phoneNumber,
  });

  String get displayName {
    final name = [firstName, lastName]
        .where((value) => (value ?? '').trim().isNotEmpty)
        .join(' ')
        .trim();
    return name.isNotEmpty ? name : email ?? 'Mipripity friend';
  }

  String get subtitle {
    if ((email ?? '').trim().isNotEmpty) return email!;
    if ((phoneNumber ?? '').trim().isNotEmpty) return phoneNumber!;
    return 'Registered friend';
  }

  factory CrowdFundingFriend.fromJson(Map<String, dynamic> json) {
    return CrowdFundingFriend(
      id: json['id'] as String,
      firstName: json['first_name'] as String?,
      lastName: json['last_name'] as String?,
      email: json['email'] as String?,
      phoneNumber: json['phone_number'] as String?,
    );
  }
}

class CrowdFundingProvider with ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;

  List<CrowdFundingProperty> _properties = [];
  List<CrowdFundingProperty> _myContributions = [];
  List<CrowdFundingFriend> _friends = [];
  bool _isLoading = false;
  String? _error;

  List<CrowdFundingProperty> get properties => _properties;
  List<CrowdFundingProperty> get myContributions => _myContributions;
  List<CrowdFundingFriend> get friends => _friends;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> fetchFriends() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return;

      final friendsById = <String, CrowdFundingFriend>{};

      final currentProfile = await _supabase
          .from('profiles')
          .select('id, referrer_id')
          .eq('id', userId)
          .maybeSingle();

      final referredProfiles = await _supabase
          .from('profiles')
          .select('id, first_name, last_name, email, phone_number')
          .eq('referrer_id', userId);

      for (final item in referredProfiles as List) {
        final friend =
            CrowdFundingFriend.fromJson(Map<String, dynamic>.from(item));
        if (friend.id != userId) friendsById[friend.id] = friend;
      }

      final referrerId = currentProfile?['referrer_id'] as String?;
      if (referrerId != null && referrerId != userId) {
        final referrerProfile = await _supabase
            .from('profiles')
            .select('id, first_name, last_name, email, phone_number')
            .eq('id', referrerId)
            .maybeSingle();
        if (referrerProfile != null) {
          final friend = CrowdFundingFriend.fromJson(
            Map<String, dynamic>.from(referrerProfile),
          );
          friendsById[friend.id] = friend;
        }
      }

      final registeredReferralLinks = await _supabase
          .from('referrals')
          .select('referee_id')
          .eq('referrer_id', userId)
          .eq('status', 'registered')
          .not('referee_id', 'is', null);

      final linkedIds = (registeredReferralLinks as List)
          .map((item) => item['referee_id'] as String?)
          .whereType<String>()
          .where((id) => id != userId && !friendsById.containsKey(id))
          .toList();

      if (linkedIds.isNotEmpty) {
        final linkedProfiles = await _supabase
            .from('profiles')
            .select('id, first_name, last_name, email, phone_number')
            .inFilter('id', linkedIds);

        for (final item in linkedProfiles as List) {
          final friend =
              CrowdFundingFriend.fromJson(Map<String, dynamic>.from(item));
          friendsById[friend.id] = friend;
        }
      }

      _friends = friendsById.values.toList()
        ..sort((a, b) => a.displayName.compareTo(b.displayName));
      notifyListeners();
    } catch (e) {
      debugPrint('Error fetching friends: $e');
    }
  }

  Future<void> fetchProperties() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final userId = _supabase.auth.currentUser?.id;

      var query = _supabase.from('crowd_funding_properties').select('''
            *,
            category:categories(name),
            media:crowd_funding_media(*),
            invitations:crowd_funding_invitations(
              id,
              property_id,
              inviter_id,
              invitee_id,
              invitee_email,
              invitee_phone,
              status,
              invited_at
            ),
            contributions:crowd_funding_contributions(
              id,
              property_id,
              contributor_id,
              invitation_id,
              amount,
              contribution_percentage,
              payment_status,
              payment_reference,
              contributed_at
            )
          ''');

      query = userId == null
          ? query.inFilter('status', ['active', 'funded'])
          : query.or('status.eq.active,status.eq.funded,user_id.eq.$userId');

      final response = await query.order('created_at', ascending: false);

      _properties = (response as List)
          .map((json) =>
              CrowdFundingProperty.fromJson(Map<String, dynamic>.from(json)))
          .toList();

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchMyContributions() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return;

      final response = await _supabase
          .from('crowd_funding_contributions')
          .select('''
            *,
            property:crowd_funding_properties(
              *,
              category:categories(name),
              media:crowd_funding_media(*),
              contributions:crowd_funding_contributions(*)
            )
          ''')
          .eq('contributor_id', userId)
          .order('contributed_at', ascending: false);

      final contributions = (response as List)
          .map((json) {
            final propertyData = json['property'] as Map<String, dynamic>?;
            if (propertyData != null) {
              return CrowdFundingProperty.fromJson(propertyData);
            }
            return null;
          })
          .whereType<CrowdFundingProperty>()
          .toList();

      final invitationsResponse = await _supabase
          .from('crowd_funding_invitations')
          .select('''
            id,
            status,
            invited_at,
            property:crowd_funding_properties(
              *,
              category:categories(name),
              media:crowd_funding_media(*),
              contributions:crowd_funding_contributions(*)
            )
          ''')
          .eq('invitee_id', userId)
          .eq('status', 'accepted')
          .order('invited_at', ascending: false);

      final contributedIds =
          contributions.map((property) => property.id).toSet();
      final invitedProperties = (invitationsResponse as List)
          .map((json) => json['property'] as Map<String, dynamic>?)
          .whereType<Map<String, dynamic>>()
          .where((propertyData) => !contributedIds.contains(propertyData['id']))
          .map((propertyData) => CrowdFundingProperty.fromJson(propertyData))
          .toList();

      _myContributions = [...contributions, ...invitedProperties];
      notifyListeners();
    } catch (e) {
      debugPrint('Error fetching contributions: $e');
    }
  }

  Future<CrowdFundingProperty?> getPropertyById(String id) async {
    try {
      final response =
          await _supabase.from('crowd_funding_properties').select('''
            *,
            category:categories(name),
            media:crowd_funding_media(*),
            invitations:crowd_funding_invitations(*),
            contributions:crowd_funding_contributions(*)
          ''').eq('id', id).single();

      return CrowdFundingProperty.fromJson(Map<String, dynamic>.from(response));
    } catch (e) {
      debugPrint('Error fetching property: $e');
      return null;
    }
  }

  Future<bool> createProperty(
    Map<String, dynamic> data, {
    List<String> invitedFriendIds = const [],
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return false;

      data['user_id'] = userId;
      data['status'] = 'active';

      final property = await _supabase
          .from('crowd_funding_properties')
          .insert(data)
          .select('id')
          .single();

      if (invitedFriendIds.isNotEmpty) {
        await sendInvitations(property['id'] as String, invitedFriendIds);
      }

      await fetchProperties();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> uploadMedia(String propertyId, List<String> mediaUrls,
      List<String> mediaTypes) async {
    try {
      final mediaData = List.generate(
          mediaUrls.length,
          (index) => {
                'property_id': propertyId,
                'media_url': mediaUrls[index],
                'media_type': mediaTypes[index],
                'is_primary': index == 0,
              });

      await _supabase.from('crowd_funding_media').insert(mediaData);
      return true;
    } catch (e) {
      debugPrint('Error uploading media: $e');
      return false;
    }
  }

  Future<bool> contribute(
    String propertyId,
    double amount,
    String? invitationId, {
    String? paymentReference,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return false;

      await _supabase.from('crowd_funding_contributions').insert({
        'property_id': propertyId,
        'contributor_id': userId,
        'invitation_id': invitationId,
        'amount': amount,
        'payment_status': 'completed',
        if (paymentReference != null) 'payment_reference': paymentReference,
      });

      await fetchProperties();
      await fetchMyContributions();
      return true;
    } catch (e) {
      debugPrint('Error contributing: $e');
      return false;
    }
  }

  Future<bool> sendInvitations(
      String propertyId, List<String> contactIds) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return false;

      final contacts = await _supabase
          .from('profiles')
          .select('id, email, phone_number')
          .inFilter('id', contactIds);

      final invitations = (contacts as List)
          .map((contact) => {
                'property_id': propertyId,
                'inviter_id': userId,
                'invitee_id': contact['id'],
                'invitee_email': contact['email'],
                'invitee_phone': contact['phone_number'],
                'status': 'pending',
              })
          .toList();

      await _supabase.from('crowd_funding_invitations').insert(invitations);
      await fetchProperties();
      return true;
    } catch (e) {
      debugPrint('Error sending invitations: $e');
      return false;
    }
  }

  Future<bool> requestToJoin(CrowdFundingProperty property) async {
    try {
      final user = _supabase.auth.currentUser;
      final userId = user?.id;
      if (userId == null || property.userId == userId) return false;

      final existing = await _supabase
          .from('crowd_funding_invitations')
          .select('id')
          .eq('property_id', property.id)
          .eq('invitee_id', userId)
          .maybeSingle();
      if (existing != null) return true;

      await _supabase.from('crowd_funding_invitations').insert({
        'property_id': property.id,
        'inviter_id': property.userId,
        'invitee_id': userId,
        'invitee_email': user?.email,
        'status': 'pending',
      });
      await fetchProperties();
      return true;
    } catch (e) {
      debugPrint('Error requesting crowd funding access: $e');
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }
}
