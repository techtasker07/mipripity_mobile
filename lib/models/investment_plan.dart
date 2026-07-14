class InvestmentPlan {
  final String id;
  final String name;
  final String description;
  final String vendorId;
  final String vendorName;
  final double minUnitPrice;
  final int minUnits;
  final double vendorRateMargin;
  final int termYearsMin;
  final int termYearsMax;
  final List<String> images;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  InvestmentPlan({
    required this.id,
    required this.name,
    required this.description,
    required this.vendorId,
    required this.vendorName,
    required this.minUnitPrice,
    required this.minUnits,
    required this.vendorRateMargin,
    required this.termYearsMin,
    required this.termYearsMax,
    required this.images,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  factory InvestmentPlan.fromJson(Map<String, dynamic> json) {
    return InvestmentPlan(
      id: (json['id'] ?? '').toString(),
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      vendorId: (json['vendor_id'] ?? '').toString(),
      vendorName: json['vendor_name'] ?? '',
      minUnitPrice: (json['min_unit_price'] ?? 0).toDouble(),
      minUnits: json['min_units'] ?? 1,
      vendorRateMargin: (json['vendor_rate_margin'] ?? 0).toDouble(),
      termYearsMin: json['term_years_min'] ?? 1,
      termYearsMax: json['term_years_max'] ?? 1,
      images: json['images'] != null ? List<String>.from(json['images']) : [],
      isActive: json['is_active'] ?? true,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'])
          : DateTime.now(),
    );
  }
}
