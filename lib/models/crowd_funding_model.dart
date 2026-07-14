class CrowdFundingProperty {
  final String id;
  final String title;
  final String description;
  final String location;
  final double price;
  final List<String> features;
  final String userId;
  final String categoryId;
  final String? categoryName;
  final String status;
  final double targetAmount;
  final double currentAmount;
  final double minContribution;
  final double? maxContribution;
  final DateTime? deadline;
  final List<CrowdFundingMedia> media;
  final List<CrowdFundingInvitation> invitations;
  final List<CrowdFundingContribution> contributions;
  final DateTime createdAt;

  CrowdFundingProperty({
    required this.id,
    required this.title,
    required this.description,
    required this.location,
    required this.price,
    this.features = const [],
    required this.userId,
    required this.categoryId,
    this.categoryName,
    this.status = 'draft',
    required this.targetAmount,
    this.currentAmount = 0,
    this.minContribution = 1000,
    this.maxContribution,
    this.deadline,
    this.media = const [],
    this.invitations = const [],
    this.contributions = const [],
    required this.createdAt,
  });

  String get primaryImage {
    if (media.isNotEmpty) {
      final primary = media.where((m) => m.isPrimary).firstOrNull;
      return primary?.mediaUrl ?? media.first.mediaUrl;
    }
    return '';
  }

  int get fundingPercentage {
    if (targetAmount == 0) return 0;
    return ((currentAmount / targetAmount) * 100).round();
  }

  factory CrowdFundingProperty.fromJson(Map<String, dynamic> json) {
    final rawMedia = json['media'] as List? ?? json['crowd_funding_media'] as List? ?? [];
    final rawInvitations = json['invitations'] as List? ?? json['crowd_funding_invitations'] as List? ?? [];
    final rawContributions = json['contributions'] as List? ?? json['crowd_funding_contributions'] as List? ?? [];

    return CrowdFundingProperty(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      location: json['location'] as String? ?? '',
      price: json['price'] != null ? (json['price'] as num).toDouble() : 0.0,
      features: _parseStringList(json['features']),
      userId: json['user_id'] as String? ?? '',
      categoryId: json['category_id'] as String? ?? '',
      categoryName: (json['category'] as Map<String, dynamic>?)?['name'] as String?,
      status: json['status'] as String? ?? 'draft',
      targetAmount: json['target_amount'] != null ? (json['target_amount'] as num).toDouble() : 0.0,
      currentAmount: json['current_amount'] != null ? (json['current_amount'] as num).toDouble() : 0.0,
      minContribution: json['min_contribution'] != null ? (json['min_contribution'] as num).toDouble() : 1000.0,
      maxContribution: json['max_contribution'] != null ? (json['max_contribution'] as num).toDouble() : null,
      deadline: json['deadline'] != null ? DateTime.parse(json['deadline'] as String) : null,
      media: rawMedia.map((e) => CrowdFundingMedia.fromJson(Map<String, dynamic>.from(e))).toList(),
      invitations: rawInvitations.map((e) => CrowdFundingInvitation.fromJson(Map<String, dynamic>.from(e))).toList(),
      contributions: rawContributions.map((e) => CrowdFundingContribution.fromJson(Map<String, dynamic>.from(e))).toList(),
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}

List<String> _parseStringList(dynamic value) {
  if (value == null) return const [];
  if (value is List) return value.map((e) => e.toString()).toList();
  return const [];
}

class CrowdFundingMedia {
  final String id;
  final String propertyId;
  final String mediaUrl;
  final String mediaType;
  final bool isPrimary;

  CrowdFundingMedia({
    required this.id,
    required this.propertyId,
    required this.mediaUrl,
    required this.mediaType,
    this.isPrimary = false,
  });

  factory CrowdFundingMedia.fromJson(Map<String, dynamic> json) {
    return CrowdFundingMedia(
      id: json['id'] as String? ?? '',
      propertyId: json['property_id'] as String? ?? '',
      mediaUrl: json['media_url'] as String? ?? '',
      mediaType: json['media_type'] as String? ?? 'image',
      isPrimary: json['is_primary'] as bool? ?? false,
    );
  }
}

class CrowdFundingInvitation {
  final String id;
  final String propertyId;
  final String inviterId;
  final String? inviteeId;
  final String? inviteeEmail;
  final String? inviteePhone;
  final String status;
  final DateTime invitedAt;

  CrowdFundingInvitation({
    required this.id,
    required this.propertyId,
    required this.inviterId,
    this.inviteeId,
    this.inviteeEmail,
    this.inviteePhone,
    this.status = 'pending',
    required this.invitedAt,
  });

  factory CrowdFundingInvitation.fromJson(Map<String, dynamic> json) {
    return CrowdFundingInvitation(
      id: json['id'] as String? ?? '',
      propertyId: json['property_id'] as String? ?? '',
      inviterId: json['inviter_id'] as String? ?? '',
      inviteeId: json['invitee_id'] as String?,
      inviteeEmail: json['invitee_email'] as String?,
      inviteePhone: json['invitee_phone'] as String?,
      status: json['status'] as String? ?? 'pending',
      invitedAt: DateTime.parse(json['invited_at'] as String),
    );
  }
}

class CrowdFundingContribution {
  final String id;
  final String propertyId;
  final String contributorId;
  final String? invitationId;
  final double amount;
  final double? contributionPercentage;
  final String paymentStatus;
  final String? paymentReference;
  final DateTime contributedAt;

  CrowdFundingContribution({
    required this.id,
    required this.propertyId,
    required this.contributorId,
    this.invitationId,
    required this.amount,
    this.contributionPercentage,
    this.paymentStatus = 'pending',
    this.paymentReference,
    required this.contributedAt,
  });

  factory CrowdFundingContribution.fromJson(Map<String, dynamic> json) {
    return CrowdFundingContribution(
      id: json['id'] as String? ?? '',
      propertyId: json['property_id'] as String? ?? '',
      contributorId: json['contributor_id'] as String? ?? '',
      invitationId: json['invitation_id'] as String?,
      amount: json['amount'] != null ? (json['amount'] as num).toDouble() : 0.0,
      contributionPercentage: json['contribution_percentage'] != null ? (json['contribution_percentage'] as num).toDouble() : null,
      paymentStatus: json['payment_status'] as String? ?? 'pending',
      paymentReference: json['payment_reference'] as String?,
      contributedAt: DateTime.parse(json['contributed_at'] as String),
    );
  }
}
