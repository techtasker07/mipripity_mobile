class MarketplaceListing {
  final String id;
  final String title;
  final String description;
  final String location;
  final String? city;
  final String? state;
  final String listingTypeId;
  final String? listingTypeName;
  final String propertyTypeId;
  final String? propertyTypeName;
  final String categoryId;
  final String? categoryName;
  final double price;
  final String currency;
  final String? pricePeriod;
  final int? bedrooms;
  final int? bathrooms;
  final int? areaSqft;
  final String? furnishingStatus;
  final List<String> amenities;
  final bool isFeatured;
  final bool isActive;
  final String? contactPhone;
  final String? contactName;
  final String? contactEmail;
  final String userId;
  final List<MarketplaceImage> images;
  final String? videoUrl;
  final DateTime createdAt;
  final bool urgencyTimerEnabled;
  final DateTime? urgencyEndsAt;
  final String? urgencyLabel;
  final DateTime? availableTo;
  final Map<String, dynamic> rawData;

  MarketplaceListing({
    required this.id,
    required this.title,
    required this.description,
    required this.location,
    this.city,
    this.state,
    required this.listingTypeId,
    this.listingTypeName,
    required this.propertyTypeId,
    this.propertyTypeName,
    required this.categoryId,
    this.categoryName,
    required this.price,
    this.currency = 'NGN',
    this.pricePeriod,
    this.bedrooms,
    this.bathrooms,
    this.areaSqft,
    this.furnishingStatus,
    this.amenities = const [],
    this.isFeatured = false,
    this.isActive = true,
    this.contactPhone,
    this.contactName,
    this.contactEmail,
    required this.userId,
    this.images = const [],
    this.videoUrl,
    required this.createdAt,
    this.urgencyTimerEnabled = false,
    this.urgencyEndsAt,
    this.urgencyLabel,
    this.availableTo,
    this.rawData = const {},
  });

  /// Returns the primary image URL, falling back to first image.
  String get primaryImage {
    if (images.isNotEmpty) {
      final primary = images.where((i) => i.isPrimary).firstOrNull;
      return primary?.imageUrl ?? images.first.imageUrl;
    }
    return '';
  }

  bool get hasActiveUrgencyTimer =>
      countdownEndsAt != null && countdownEndsAt!.isAfter(DateTime.now());

  bool get allowCoLivingOffers =>
      _parseBool(rawData['allow_co_living_offers']) || isSharedApartment;

  bool get isSharedApartment {
    final type = (propertyTypeName ?? '').toLowerCase();
    return type.contains('shared') && type.contains('apartment');
  }

  int? get minCoLivers => _parseInt(rawData['min_co_livers']);
  int? get maxCoLivers => _parseInt(rawData['max_co_livers']);
  double? get inspectionFee => _parseDouble(rawData['inspection_fee']);
  String? get inspectionPeriod => rawData['inspection_period']?.toString();
  String? get listerTerms => rawData['lister_terms']?.toString();
  String? get targetClientClass => rawData['target_client_class']?.toString();
  String? get targetClientCategory =>
      rawData['target_client_category']?.toString();
  String? get targetClientEthnicity =>
      rawData['target_client_ethnicity']?.toString();
  String? get targetClientAgeRange =>
      rawData['target_client_age_range']?.toString();
  String? get targetClientReligion =>
      rawData['target_client_religion']?.toString();

  DateTime? get countdownEndsAt {
    if (availableTo != null) return availableTo;
    if (urgencyTimerEnabled) return urgencyEndsAt;
    return null;
  }

  factory MarketplaceListing.fromJson(Map<String, dynamic> json) {
    final rawImages = json['marketplace_images'] as List? ?? [];

    return MarketplaceListing(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      location: json['location'] as String? ?? '',
      city: json['city'] as String?,
      state: json['state'] as String?,
      listingTypeId: json['listing_type_id'] as String? ?? '',
      listingTypeName:
          (json['listing_type'] as Map<String, dynamic>?)?['name'] as String?,
      propertyTypeId: json['property_type_id'] as String? ?? '',
      propertyTypeName:
          (json['property_type'] as Map<String, dynamic>?)?['name'] as String?,
      categoryId: json['category_id'] as String? ?? '',
      categoryName:
          (json['category'] as Map<String, dynamic>?)?['name'] as String?,
      price: json['price'] != null ? (json['price'] as num).toDouble() : 0.0,
      currency: json['currency'] as String? ?? 'NGN',
      pricePeriod: json['price_period'] as String?,
      bedrooms: json['bedrooms'] as int?,
      bathrooms: json['bathrooms'] as int?,
      areaSqft: json['area_sqft'] as int?,
      furnishingStatus: json['furnishing_status'] as String?,
      amenities: _parseStringList(json['amenities']),
      isFeatured: json['is_featured'] as bool? ?? false,
      isActive: json['is_active'] as bool? ?? true,
      contactPhone: json['contact_phone'] as String?,
      contactName: json['contact_name'] as String?,
      contactEmail: json['contact_email'] as String?,
      userId: json['user_id'] as String? ?? '',
      images: rawImages
          .map((e) => MarketplaceImage.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      videoUrl: json['video_url'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      urgencyTimerEnabled: _parseBool(
        json['urgency_timer_enabled'] ??
            json['urgency_enabled'] ??
            json['has_urgency_timer'] ??
            json['timer_enabled'] ??
            json['is_urgent'],
      ),
      urgencyEndsAt: _parseDate(
        json['urgency_ends_at'] ??
            json['urgency_end_at'] ??
            json['urgency_end_time'] ??
            json['timer_ends_at'] ??
            json['countdown_ends_at'] ??
            json['offer_ends_at'],
      ),
      urgencyLabel: (json['urgency_label'] ??
          json['timer_label'] ??
          json['countdown_label']) as String?,
      availableTo: _parseEndOfDayDate(json['available_to']),
      rawData: json,
    );
  }
}

List<String> _parseStringList(dynamic value) {
  if (value == null) return const [];
  if (value is List) return value.map((e) => e.toString()).toList();
  return const [];
}

bool _parseBool(dynamic value) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final normalized = value.toLowerCase().trim();
    return normalized == 'true' ||
        normalized == '1' ||
        normalized == 'yes' ||
        normalized == 'enabled';
  }
  return false;
}

int? _parseInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

double? _parseDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

DateTime? _parseDate(dynamic value) {
  if (value is DateTime) return value;
  if (value is String && value.trim().isNotEmpty) {
    return DateTime.tryParse(value);
  }
  return null;
}

DateTime? _parseEndOfDayDate(dynamic value) {
  final parsed = _parseDate(value);
  if (parsed == null) return null;
  return DateTime(parsed.year, parsed.month, parsed.day, 23, 59, 59);
}

class MarketplaceImage {
  final String id;
  final String marketplaceListingId;
  final String imageUrl;
  final bool isPrimary;
  final int displayOrder;

  MarketplaceImage({
    required this.id,
    required this.marketplaceListingId,
    required this.imageUrl,
    required this.isPrimary,
    this.displayOrder = 0,
  });

  factory MarketplaceImage.fromJson(Map<String, dynamic> json) {
    return MarketplaceImage(
      id: json['id'] as String? ?? '',
      marketplaceListingId: json['marketplace_listing_id'] as String? ?? '',
      imageUrl: json['image_url'] as String? ?? '',
      isPrimary: json['is_primary'] as bool? ?? false,
      displayOrder: json['display_order'] as int? ?? 0,
    );
  }
}
