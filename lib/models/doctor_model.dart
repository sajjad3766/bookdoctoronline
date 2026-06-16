class DoctorModel {
  final String doctorId;
  final String name; // Linked user name
  final String specialty;
  final String qualification;
  final int experienceYears;
  final double consultationFee;
  final double rating;
  final int totalReviews;
  final List<String> availableSlots; // ISO DateTime strings
  final String gender; // 'Male' | 'Female'
  final String profilePic;
  final String status; // 'pending' | 'active' | 'suspended' | 'blocked'
  final bool isVerified;

  DoctorModel({
    required this.doctorId,
    required this.name,
    required this.specialty,
    required this.qualification,
    required this.experienceYears,
    required this.consultationFee,
    required this.rating,
    required this.totalReviews,
    required this.availableSlots,
    required this.gender,
    required this.profilePic,
    this.status = 'active',
    this.isVerified = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'doctor_id': doctorId,
      'name': name,
      'specialty': specialty,
      'qualification': qualification,
      'experience_years': experienceYears,
      'consultation_fee': consultationFee,
      'rating': rating,
      'total_reviews': totalReviews,
      'available_slots': availableSlots,
      'gender': gender,
      'profile_pic': profilePic,
      'status': status,
      'is_verified': isVerified,
    };
  }

  factory DoctorModel.fromMap(Map<String, dynamic> map) {
    return DoctorModel(
      doctorId: map['doctor_id'] ?? '',
      name: map['name'] ?? '',
      specialty: map['specialty'] ?? '',
      qualification: map['qualification'] ?? '',
      experienceYears: map['experience_years']?.toInt() ?? 0,
      consultationFee: (map['consultation_fee'] as num?)?.toDouble() ?? 0.0,
      rating: (map['rating'] as num?)?.toDouble() ?? 0.0,
      totalReviews: map['total_reviews']?.toInt() ?? 0,
      availableSlots: List<String>.from(map['available_slots'] ?? []),
      gender: map['gender'] ?? 'Male',
      profilePic: map['profile_pic'] ?? '',
      status: map['status'] ?? 'active',
      isVerified: map['is_verified'] ?? true,
    );
  }

  DoctorModel copyWith({
    String? doctorId,
    String? name,
    String? specialty,
    String? qualification,
    int? experienceYears,
    double? consultationFee,
    double? rating,
    int? totalReviews,
    List<String>? availableSlots,
    String? gender,
    String? profilePic,
    String? status,
    bool? isVerified,
  }) {
    return DoctorModel(
      doctorId: doctorId ?? this.doctorId,
      name: name ?? this.name,
      specialty: specialty ?? this.specialty,
      qualification: qualification ?? this.qualification,
      experienceYears: experienceYears ?? this.experienceYears,
      consultationFee: consultationFee ?? this.consultationFee,
      rating: rating ?? this.rating,
      totalReviews: totalReviews ?? this.totalReviews,
      availableSlots: availableSlots ?? this.availableSlots,
      gender: gender ?? this.gender,
      profilePic: profilePic ?? this.profilePic,
      status: status ?? this.status,
      isVerified: isVerified ?? this.isVerified,
    );
  }
}

