import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/privacy_consent.dart';

class PrivacyConsentProvider with ChangeNotifier {
  final _supabase = Supabase.instance.client;
  
  PrivacyConsent? _consent;
  bool _isLoading = false;
  String? _error;

  PrivacyConsent? get consent => _consent;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> fetchConsent() async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final response = await _supabase
          .from('privacy_consent')
          .select()
          .eq('user_id', userId)
          .maybeSingle();

      if (response != null) {
        _consent = PrivacyConsent.fromJson(response);
      }
    } catch (e) {
      _error = e.toString();
      debugPrint('Error fetching consent: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> saveConsent({
    required bool privacyPolicyAccepted,
    required bool termsOfUseAccepted,
    required bool dataProcessingConsent,
    required bool trackingConsent,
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
        'privacy_policy_accepted': privacyPolicyAccepted,
        'terms_of_use_accepted': termsOfUseAccepted,
        'data_processing_consent': dataProcessingConsent,
        'tracking_consent': trackingConsent,
        'consent_date': DateTime.now().toIso8601String(),
        'consent_version': '1.0',
        'updated_at': DateTime.now().toIso8601String(),
      };

      final existing = await _supabase
          .from('privacy_consent')
          .select('id')
          .eq('user_id', userId)
          .maybeSingle();

      if (existing != null) {
        await _supabase
            .from('privacy_consent')
            .update(data)
            .eq('user_id', userId);
      } else {

        await _supabase.from('privacy_consent').insert(data);
      }

      await fetchConsent();
      return true;
    } catch (e) {
      _error = e.toString();
      debugPrint('Error saving consent: $e');
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearConsent() {
    _consent = null;
    _error = null;
    notifyListeners();
  }
}
