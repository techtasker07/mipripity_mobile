import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/verification_request.dart';

class VerificationProvider with ChangeNotifier {
  final _supabase = Supabase.instance.client;

  List<VerificationRequest> _requests = [];
  bool _isLoading = false;
  String? _error;

  List<VerificationRequest> get requests => _requests;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> fetchUserVerifications(String userId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _supabase
          .from('verification_requests')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      _requests = (response as List)
          .map((json) => VerificationRequest.fromJson(json))
          .toList();
      _error = null;
    } catch (e) {
      _error = e.toString();
      _requests = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> submitVerificationRequest({
    required String userId,
    required String verificationType,
    required String propertyAddress,
    required String propertyTitle,
    required String ownerName,
    required String description,
    required List<String> documentUrls,
    required String serviceId,
    required String serviceType,
    required Map<String, dynamic> requestData,
    required Map<String, dynamic> feeEstimate,
  }) async {
    try {
      final payload = {
        'user_id': userId,
        'verification_type': verificationType,
        'property_address': propertyAddress,
        'property_title': propertyTitle,
        'owner_name': ownerName,
        'description': description,
        'document_urls': documentUrls,
        'service_id': serviceId,
        'service_type': serviceType,
        'request_data': requestData,
        'fee_estimate': feeEstimate,
        'status': 'pending',
      };

      await _supabase.from('verification_requests').insert(payload);
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    }
  }

  Future<VerificationRequest?> getVerificationById(String id) async {
    try {
      final response = await _supabase
          .from('verification_requests')
          .select()
          .eq('id', id)
          .single();
      return VerificationRequest.fromJson(response);
    } catch (e) {
      _error = e.toString();
      return null;
    }
  }

  Future<bool> cancelVerification(String id) async {
    try {
      await _supabase
          .from('verification_requests')
          .update({'status': 'cancelled'}).eq('id', id);
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    }
  }

  List<VerificationRequest> getRequestsByStatus(String status) {
    return _requests.where((req) => req.status == status).toList();
  }

  int get pendingCount =>
      _requests.where((req) => req.status == 'pending').length;
  int get verifiedCount =>
      _requests.where((req) => req.status == 'verified').length;
  int get rejectedCount =>
      _requests.where((req) => req.status == 'rejected').length;
}
