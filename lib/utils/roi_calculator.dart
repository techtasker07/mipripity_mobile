import 'dart:math' as math;

class ROICalculatorResult {
  final double principalAmount;
  final double totalReturns;
  final double netProfit;
  final double monthlyReturns;
  final double yearlyROI;
  final double effectiveAnnualRate;
  final int termYears;
  final int units;

  ROICalculatorResult({
    required this.principalAmount,
    required this.totalReturns,
    required this.netProfit,
    required this.monthlyReturns,
    required this.yearlyROI,
    required this.effectiveAnnualRate,
    required this.termYears,
    required this.units,
  });
}

class ROICalculator {
  static ROICalculatorResult calculateROI({
    required double minUnitPrice,
    required int units,
    required double vendorRateMargin,
    required int termYears,
    int compoundingFrequency = 12,
  }) {
    final double principalAmount = minUnitPrice * units;
    final double totalReturns = principalAmount *
        math.pow(1 + (vendorRateMargin / compoundingFrequency),
            compoundingFrequency * termYears);
    final double netProfit = totalReturns - principalAmount;
    final double monthlyReturns = netProfit / (termYears * 12);
    final double yearlyROI = (netProfit / principalAmount) / termYears;
    final double effectiveAnnualRate =
        math.pow(1 + (vendorRateMargin / compoundingFrequency), compoundingFrequency) - 1;

    return ROICalculatorResult(
      principalAmount: principalAmount,
      totalReturns: totalReturns,
      netProfit: netProfit,
      monthlyReturns: monthlyReturns,
      yearlyROI: yearlyROI,
      effectiveAnnualRate: effectiveAnnualRate,
      termYears: termYears,
      units: units,
    );
  }

  static String formatCurrency(double amount) {
    return '₦${amount.toStringAsFixed(2).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    )}';
  }

  static String formatPercentage(double percentage) {
    return '${(percentage * 100).toStringAsFixed(2)}%';
  }
}
