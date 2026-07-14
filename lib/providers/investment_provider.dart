import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/investment_plan.dart';
import '../models/investment_proposal.dart';
import '../utils/roi_calculator.dart';

class InvestmentProvider with ChangeNotifier {
  final _supabase = Supabase.instance.client;

  List<InvestmentPlan> _plans = [];
  List<InvestmentProposal> _proposals = [];
  bool _isLoading = false;
  String? _error;

  List<InvestmentPlan> get plans => _plans;
  List<InvestmentProposal> get proposals => _proposals;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> fetchInvestmentPlans() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _supabase
          .from('investment_plans')
          .select()
          .eq('is_active', true)
          .order('created_at', ascending: false);

      _plans = (response as List).map((json) => InvestmentPlan.fromJson(json)).toList();
      _error = null;
    } catch (e) {
      _error = e.toString();
      _plans = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<InvestmentPlan?> getInvestmentPlanById(String id) async {
    try {
      final response = await _supabase
          .from('investment_plans')
          .select()
          .eq('id', id)
          .single();
      return InvestmentPlan.fromJson(response);
    } catch (e) {
      return null;
    }
  }

  ROICalculatorResult calculateROI({
    required InvestmentPlan plan,
    required int units,
    required int termYears,
  }) {
    final validTermYears = termYears.clamp(plan.termYearsMin, plan.termYearsMax);
    return ROICalculator.calculateROI(
      minUnitPrice: plan.minUnitPrice,
      units: units,
      vendorRateMargin: plan.vendorRateMargin,
      termYears: validTermYears,
    );
  }

  Future<bool> submitInvestmentProposal({
    required String userId,
    required String investmentPlanId,
    required int units,
    required double capitalAmount,
    required int termYears,
    required String firstName,
    required String lastName,
    required String email,
    required String phoneNumber,
    required String address,
    required String nextOfKin,
    required String nextOfKinPhone,
  }) async {
    try {
      final plan = await getInvestmentPlanById(investmentPlanId);
      if (plan == null) throw Exception('Investment plan not found');

      final roiResult = calculateROI(plan: plan, units: units, termYears: termYears);

      final proposalData = {
        'user_id': userId,
        'investment_plan_id': investmentPlanId,
        'units': units,
        'capital_amount': capitalAmount,
        'term_years': termYears,
        'first_name': firstName,
        'last_name': lastName,
        'email': email,
        'phone_number': phoneNumber,
        'address': address,
        'next_of_kin': nextOfKin,
        'next_of_kin_phone': nextOfKinPhone,
        'status': 'pending',
        'calculated_returns': roiResult.totalReturns,
      };

      await _supabase.from('investment_proposals').insert(proposalData);
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    }
  }

  Future<void> fetchUserProposals(String userId) async {
    try {
      final response = await _supabase
          .from('investment_proposals')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      _proposals = (response as List).map((json) => InvestmentProposal.fromJson(json)).toList();
    } catch (e) {
      _error = e.toString();
      _proposals = [];
    }
    notifyListeners();
  }
}
