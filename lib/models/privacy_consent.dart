class PrivacyConsent {
  final String id;
  final String userId;
  final bool privacyPolicyAccepted;
  final bool termsOfUseAccepted;
  final bool dataProcessingConsent;
  final bool trackingConsent;
  final DateTime consentDate;
  final String? consentIpAddress;
  final String consentVersion;
  final DateTime updatedAt;

  PrivacyConsent({
    required this.id,
    required this.userId,
    required this.privacyPolicyAccepted,
    required this.termsOfUseAccepted,
    required this.dataProcessingConsent,
    required this.trackingConsent,
    required this.consentDate,
    this.consentIpAddress,
    required this.consentVersion,
    required this.updatedAt,
  });

  factory PrivacyConsent.fromJson(Map<String, dynamic> json) {
    return PrivacyConsent(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      privacyPolicyAccepted: json['privacy_policy_accepted'] as bool? ?? false,
      termsOfUseAccepted: json['terms_of_use_accepted'] as bool? ?? false,
      dataProcessingConsent: json['data_processing_consent'] as bool? ?? false,
      trackingConsent: json['tracking_consent'] as bool? ?? false,
      consentDate: DateTime.parse(json['consent_date'] as String),
      consentIpAddress: json['consent_ip_address'] as String?,
      consentVersion: json['consent_version'] as String? ?? '1.0',
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'privacy_policy_accepted': privacyPolicyAccepted,
      'terms_of_use_accepted': termsOfUseAccepted,
      'data_processing_consent': dataProcessingConsent,
      'tracking_consent': trackingConsent,
      'consent_date': consentDate.toIso8601String(),
      'consent_ip_address': consentIpAddress,
      'consent_version': consentVersion,
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}
