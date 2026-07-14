class PropertyModel {
  final String id;
  final String title;
  final String description;
  final String location;
  final String userId;
  final String categoryId;
  final String? categoryName;
  final double? currentWorth;
  final int? yearOfConstruction;
  final String? imageUrl;
  final List<PropertyImage> images;
  final String? ownerName;
  final String? ownerEmail;
  final int voteCount;
  final String? type;
  final DateTime createdAt;

  PropertyModel({
    required this.id,
    required this.title,
    required this.description,
    required this.location,
    required this.userId,
    required this.categoryId,
    this.categoryName,
    this.currentWorth,
    this.yearOfConstruction,
    this.imageUrl,
    this.images = const [],
    this.ownerName,
    this.ownerEmail,
    this.voteCount = 0,
    this.type,
    required this.createdAt,
  });

  /// To return the best available image URL — primary image first, then first image, then legacy column.
  String get primaryImage {
    if (images.isNotEmpty) {
      final primary = images.where((i) => i.isPrimary).firstOrNull;
      return primary?.imageUrl ?? images.first.imageUrl;
    }
    return imageUrl ?? '';
  }

  factory PropertyModel.fromJson(Map<String, dynamic> json) {
    final rawImages = json['images'] as List? ?? json['property_images'] as List? ?? [];
    return PropertyModel(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      location: json['location'] as String? ?? '',
      userId: json['user_id'] as String? ?? '',
      categoryId: json['category_id'] as String? ?? '',
      categoryName: json['category_name'] as String?,
      currentWorth: json['current_worth'] != null
          ? (json['current_worth'] as num).toDouble()
          : null,
      yearOfConstruction: json['year_of_construction'] as int?,
      imageUrl: json['image_url'] as String?,
      images: rawImages
          .map((e) => PropertyImage.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      ownerName: json['owner_name'] as String?,
      ownerEmail: json['owner_email'] as String?,
      voteCount: json['vote_count'] as int? ?? 0,
      type: json['type'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}

class PropertyImage {
  final String id;
  final String propertyId;
  final String imageUrl;
  final bool isPrimary;

  PropertyImage({
    required this.id,
    required this.propertyId,
    required this.imageUrl,
    required this.isPrimary,
  });

  factory PropertyImage.fromJson(Map<String, dynamic> json) {
    return PropertyImage(
      id: json['id'] as String? ?? '',
      propertyId: json['property_id'] as String? ?? '',
      imageUrl: json['image_url'] as String? ?? '',
      isPrimary: json['is_primary'] as bool? ?? false,
    );
  }
}
