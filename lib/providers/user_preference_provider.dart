import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_preference.dart';

class UserPreferenceProvider with ChangeNotifier {
  final _supabase = Supabase.instance.client;
  
  UserPreference? _preferences;
  bool _isLoading = false;
  String? _error;

  UserPreference? get preferences => _preferences;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> fetchPreferences() async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final response = await _supabase
          .from('user_preferences')
          .select()
          .eq('user_id', userId)
          .maybeSingle();

      if (response != null) {
        _preferences = UserPreference.fromJson(response);
      }
    } catch (e) {
      _error = e.toString();
      debugPrint('Error fetching preferences: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> savePreferences({
    required String discoverySource,
    required List<String> purposes,
    required List<String> interests,
  }) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final data = {
        'user_id': userId,
        'discovery_source': discoverySource,
        'purposes': purposes,
        'interests': interests,
        'updated_at': DateTime.now().toIso8601String(),
      };

      final existing = await _supabase
          .from('user_preferences')
          .select('id')
          .eq('user_id', userId)
          .maybeSingle();

      if (existing != null) {
        await _supabase
            .from('user_preferences')
            .update(data)
            .eq('user_id', userId);
      } else {
        await _supabase.from('user_preferences').insert(data);
      }

      await fetchPreferences();
      return true;
    } catch (e) {
      _error = e.toString();
      debugPrint('Error saving preferences: $e');
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearPreferences() {
    _preferences = null;
    _error = null;
    notifyListeners();
  }
}
