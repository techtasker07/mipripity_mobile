class UserPreference {
  final String id;
  final String userId;
  final String discoverySource;
  final List<String> purposes;
  final List<String> interests;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserPreference({
    required this.id,
    required this.userId,
    required this.discoverySource,
    required this.purposes,
    required this.interests,
    required this.createdAt,
    required this.updatedAt,
  });

  factory UserPreference.fromJson(Map<String, dynamic> json) {
    return UserPreference(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      discoverySource: json['discovery_source'] as String? ?? '',
      purposes: (json['purposes'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      interests: (json['interests'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'discovery_source': discoverySource,
      'purposes': purposes,
      'interests': interests,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}
