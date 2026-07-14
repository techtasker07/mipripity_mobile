class Consultant {
  final String id;
  final String userId;
  final String firstName;
  final String lastName;
  final String email;
  final String phoneNumber;
  final String specialization;
  final String bio;
  final String? profileImage;
  final double rating;
  final int totalConsultations;
  final double hourlyRate;
  final List<String> expertise;
  final bool isAvailable;
  final DateTime createdAt;

  Consultant({
    required this.id,
    required this.userId,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phoneNumber,
    required this.specialization,
    required this.bio,
    this.profileImage,
    required this.rating,
    required this.totalConsultations,
    required this.hourlyRate,
    required this.expertise,
    required this.isAvailable,
    required this.createdAt,
  });

  String get fullName => '$firstName $lastName';

  factory Consultant.fromJson(Map<String, dynamic> json) {
    return Consultant(
      id: (json['id'] ?? '').toString(),
      userId: (json['user_id'] ?? '').toString(),
      firstName: json['first_name'] ?? '',
      lastName: json['last_name'] ?? '',
      email: json['email'] ?? '',
      phoneNumber: json['phone_number'] ?? '',
      specialization: json['specialization'] ?? '',
      bio: json['bio'] ?? '',
      profileImage: json['profile_image'],
      rating: (json['rating'] ?? 0).toDouble(),
      totalConsultations: json['total_consultations'] ?? 0,
      hourlyRate: (json['hourly_rate'] ?? 0).toDouble(),
      expertise: json['expertise'] != null ? List<String>.from(json['expertise']) : [],
      isAvailable: json['is_available'] ?? true,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
    );
  }
}
