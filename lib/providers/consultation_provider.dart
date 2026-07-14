import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/consultant.dart';
import '../models/consultation.dart';

class ConsultationProvider with ChangeNotifier {
  final _supabase = Supabase.instance.client;

  List<Consultant> _consultants = [];
  List<Consultation> _consultations = [];
  bool _isLoading = false;
  String? _error;

  List<Consultant> get consultants => _consultants;
  List<Consultation> get consultations => _consultations;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> fetchConsultants() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _supabase
          .from('consultants')
          .select()
          .eq('is_available', true)
          .order('rating', ascending: false);

      _consultants = (response as List).map((json) => Consultant.fromJson(json)).toList();
      _error = null;
    } catch (e) {
      _error = e.toString();
      _consultants = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Consultant?> getConsultantById(String id) async {
    try {
      final response = await _supabase
          .from('consultants')
          .select()
          .eq('id', id)
          .single();
      return Consultant.fromJson(response);
    } catch (e) {
      return null;
    }
  }

  Future<bool> bookConsultation({
    required String userId,
    required String consultantId,
    required String consultantName,
    String? consultantImage,
    required String consultationType,
    required String topic,
    required String description,
    required DateTime scheduledDate,
    required String timeSlot,
    required int duration,
    required double fee,
  }) async {
    try {
      final consultationData = {
        'user_id': userId,
        'consultant_id': consultantId,
        'consultant_name': consultantName,
        'consultant_image': consultantImage,
        'consultation_type': consultationType,
        'topic': topic,
        'description': description,
        'scheduled_date': scheduledDate.toIso8601String(),
        'time_slot': timeSlot,
        'duration': duration,
        'fee': fee,
        'status': 'pending',
      };

      await _supabase.from('consultations').insert(consultationData);
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    }
  }

  Future<void> fetchUserConsultations(String userId) async {
    try {
      final response = await _supabase
          .from('consultations')
          .select()
          .eq('user_id', userId)
          .order('scheduled_date', ascending: false);

      _consultations = (response as List).map((json) => Consultation.fromJson(json)).toList();
    } catch (e) {
      _error = e.toString();
      _consultations = [];
    }
    notifyListeners();
  }

  Future<bool> cancelConsultation(String consultationId) async {
    try {
      await _supabase
          .from('consultations')
          .update({'status': 'cancelled'})
          .eq('id', consultationId);
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    }
  }

  List<Consultant> searchConsultants(String query) {
    if (query.isEmpty) return _consultants;
    
    final lowerQuery = query.toLowerCase();
    return _consultants.where((consultant) {
      return consultant.fullName.toLowerCase().contains(lowerQuery) ||
          consultant.specialization.toLowerCase().contains(lowerQuery) ||
          consultant.expertise.any((exp) => exp.toLowerCase().contains(lowerQuery));
    }).toList();
  }

  List<Consultant> filterBySpecialization(String specialization) {
    if (specialization.isEmpty) return _consultants;
    return _consultants
        .where((c) => c.specialization.toLowerCase() == specialization.toLowerCase())
        .toList();
  }
}
