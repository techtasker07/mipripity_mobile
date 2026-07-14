import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/property_model.dart';

class PropertyProvider with ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;

  List<PropertyModel> _properties = [];
  bool _isLoading = false;
  String? _error;

  List<PropertyModel> get properties => _properties;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> fetchProperties() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _supabase.from('properties').select('''
        *,
        profiles!properties_user_id_fkey (
          first_name, last_name, email, phone_number, profile_picture
        ),
        categories!properties_category_id_fkey (name),
        property_images (id, property_id, image_url, is_primary)
      ''').order('created_at', ascending: false);

      final rows = response as List;
      if (rows.isEmpty) {
        _properties = [];
        _isLoading = false;
        notifyListeners();
        return;
      }

      final propertyIds = rows.map((r) => r['id'] as String).toList();
      final votesResponse = await _supabase
          .from('votes')
          .select('property_id')
          .inFilter('property_id', propertyIds);

      final Map<String, int> voteCounts = {};
      for (final v in votesResponse as List) {
        final pid = v['property_id'] as String;
        voteCounts[pid] = (voteCounts[pid] ?? 0) + 1;
      }

      _properties = rows.map((row) {
        final data = Map<String, dynamic>.from(row);
        final profile = data['profiles'] as Map<String, dynamic>?;
        final category = data['categories'] as Map<String, dynamic>?;
        final rawImages = data['property_images'] as List? ?? [];

        data['owner_name'] =
            '${profile?['first_name'] ?? ''} ${profile?['last_name'] ?? ''}'.trim();
        data['owner_email'] = profile?['email'];
        data['category_name'] = category?['name'];
        data['images'] = rawImages;
        data['vote_count'] = voteCounts[data['id']] ?? 0;

        return PropertyModel.fromJson(data);
      }).toList();

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<PropertyModel?> getPropertyById(String id) async {
    try {
      final response = await _supabase.from('properties').select('''
        *,
        profiles!properties_user_id_fkey (
          first_name, last_name, email, phone_number, profile_picture
        ),
        categories!properties_category_id_fkey (name),
        property_images (id, property_id, image_url, is_primary)
      ''').eq('id', id).single();

      final data = Map<String, dynamic>.from(response);
      final profile = data['profiles'] as Map<String, dynamic>?;
      final category = data['categories'] as Map<String, dynamic>?;

      data['owner_name'] =
          '${profile?['first_name'] ?? ''} ${profile?['last_name'] ?? ''}'.trim();
      data['owner_email'] = profile?['email'];
      data['category_name'] = category?['name'];
      data['images'] = data['property_images'] ?? [];

      final votesResp = await _supabase
          .from('votes')
          .select()
          .eq('property_id', id)
          .count();
      data['vote_count'] = votesResp.count;

      return PropertyModel.fromJson(data);
    } catch (e) {
      debugPrint('Error fetching property: $e');
      return null;
    }
  }

  Future<bool> voteOnProperty(String propertyId, String voteOptionId) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return false;
      await _supabase.from('votes').insert({
        'user_id': userId,
        'property_id': propertyId,
        'vote_option_id': voteOptionId,
        'created_at': DateTime.now().toIso8601String(),
      });
      return true;
    } catch (e) {
      debugPrint('Error voting: $e');
      return false;
    }
  }
}
