class InvestmentProposal {
  final String id;
  final String userId;
  final String investmentPlanId;
  final int units;
  final double capitalAmount;
  final int termYears;
  final String firstName;
  final String lastName;
  final String email;
  final String phoneNumber;
  final String address;
  final String nextOfKin;
  final String nextOfKinPhone;
  final String status;
  final double? calculatedReturns;
  final DateTime createdAt;
  final DateTime updatedAt;

  InvestmentProposal({
    required this.id,
    required this.userId,
    required this.investmentPlanId,
    required this.units,
    required this.capitalAmount,
    required this.termYears,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phoneNumber,
    required this.address,
    required this.nextOfKin,
    required this.nextOfKinPhone,
    required this.status,
    this.calculatedReturns,
    required this.createdAt,
    required this.updatedAt,
  });

  factory InvestmentProposal.fromJson(Map<String, dynamic> json) {
    return InvestmentProposal(
      id: (json['id'] ?? '').toString(),
      userId: (json['user_id'] ?? '').toString(),
      investmentPlanId: (json['investment_plan_id'] ?? '').toString(),
      units: json['units'] ?? 1,
      capitalAmount: (json['capital_amount'] ?? 0).toDouble(),
      termYears: json['term_years'] ?? 1,
      firstName: json['first_name'] ?? '',
      lastName: json['last_name'] ?? '',
      email: json['email'] ?? '',
      phoneNumber: json['phone_number'] ?? '',
      address: json['address'] ?? '',
      nextOfKin: json['next_of_kin'] ?? '',
      nextOfKinPhone: json['next_of_kin_phone'] ?? '',
      status: json['status'] ?? 'pending',
      calculatedReturns: json['calculated_returns']?.toDouble(),
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'])
          : DateTime.now(),
    );
  }
}
