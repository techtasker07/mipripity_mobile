class Consultation {
  final String id;
  final String userId;
  final String consultantId;
  final String consultantName;
  final String? consultantImage;
  final String consultationType;
  final String topic;
  final String description;
  final DateTime scheduledDate;
  final String timeSlot;
  final int duration;
  final double fee;
  final String status;
  final String? meetingLink;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  Consultation({
    required this.id,
    required this.userId,
    required this.consultantId,
    required this.consultantName,
    this.consultantImage,
    required this.consultationType,
    required this.topic,
    required this.description,
    required this.scheduledDate,
    required this.timeSlot,
    required this.duration,
    required this.fee,
    required this.status,
    this.meetingLink,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Consultation.fromJson(Map<String, dynamic> json) {
    return Consultation(
      id: (json['id'] ?? '').toString(),
      userId: (json['user_id'] ?? '').toString(),
      consultantId: (json['consultant_id'] ?? '').toString(),
      consultantName: json['consultant_name'] ?? '',
      consultantImage: json['consultant_image'],
      consultationType: json['consultation_type'] ?? '',
      topic: json['topic'] ?? '',
      description: json['description'] ?? '',
      scheduledDate: json['scheduled_date'] != null
          ? DateTime.parse(json['scheduled_date'])
          : DateTime.now(),
      timeSlot: json['time_slot'] ?? '',
      duration: json['duration'] ?? 60,
      fee: (json['fee'] ?? 0).toDouble(),
      status: json['status'] ?? 'pending',
      meetingLink: json['meeting_link'],
      notes: json['notes'],
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'])
          : DateTime.now(),
    );
  }
}
