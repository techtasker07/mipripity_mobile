class VerificationRequest {
  final String id;
  final String userId;
  final String verificationType;
  final String propertyAddress;
  final String propertyTitle;
  final String ownerName;
  final String description;
  final List<String> documentUrls;
  final String? caseReference;
  final String? serviceId;
  final String? serviceType;
  final Map<String, dynamic> requestData;
  final Map<String, dynamic> feeEstimate;
  final Map<String, dynamic> processingResult;
  final String? officialReference;
  final List<String> resultDocumentUrls;
  final String status;
  final String? verifierNotes;
  final String? verifiedBy;
  final DateTime? verifiedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  VerificationRequest({
    required this.id,
    required this.userId,
    required this.verificationType,
    required this.propertyAddress,
    required this.propertyTitle,
    required this.ownerName,
    required this.description,
    required this.documentUrls,
    this.caseReference,
    this.serviceId,
    this.serviceType,
    this.requestData = const {},
    this.feeEstimate = const {},
    this.processingResult = const {},
    this.officialReference,
    this.resultDocumentUrls = const [],
    required this.status,
    this.verifierNotes,
    this.verifiedBy,
    this.verifiedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory VerificationRequest.fromJson(Map<String, dynamic> json) {
    return VerificationRequest(
      id: (json['id'] ?? '').toString(),
      userId: (json['user_id'] ?? '').toString(),
      verificationType: json['verification_type'] ?? '',
      propertyAddress: json['property_address'] ?? '',
      propertyTitle: json['property_title'] ?? '',
      ownerName: json['owner_name'] ?? '',
      description: json['description'] ?? '',
      documentUrls: json['document_urls'] != null
          ? List<String>.from(json['document_urls'])
          : [],
      caseReference: json['case_reference']?.toString(),
      serviceId: json['service_id']?.toString(),
      serviceType: json['service_type']?.toString(),
      requestData: _mapValue(json['request_data']),
      feeEstimate: _mapValue(json['fee_estimate']),
      processingResult: _mapValue(json['processing_result']),
      officialReference: json['official_reference']?.toString(),
      resultDocumentUrls: json['result_document_urls'] != null
          ? List<String>.from(json['result_document_urls'])
          : [],
      status: json['status'] ?? 'pending',
      verifierNotes: json['verifier_notes'],
      verifiedBy: json['verified_by'],
      verifiedAt: json['verified_at'] != null
          ? DateTime.parse(json['verified_at'])
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'])
          : DateTime.now(),
    );
  }

  static Map<String, dynamic> _mapValue(dynamic value) {
    if (value is Map) return Map<String, dynamic>.from(value);
    return const {};
  }

  String get statusDisplay {
    switch (status) {
      case 'pending':
        return 'Pending Review';
      case 'in_progress':
        return 'In Progress';
      case 'verified':
        return 'Verified';
      case 'rejected':
        return 'Rejected';
      default:
        return status;
    }
  }
}
