class UserModel {
  final String uid;
  final String role; // 'patient' | 'doctor' | 'admin'
  final String name;
  final String email;
  final String phone;
  final String profilePic;
  final String city;
  final int age;
  final String gender; // 'Male' | 'Female' | 'Other'
  final bool isSubscriptionActive;
  final String status; // 'active' | 'blocked'

  UserModel({
    required this.uid,
    required this.role,
    required this.name,
    required this.email,
    required this.phone,
    required this.profilePic,
    required this.city,
    required this.age,
    required this.gender,
    this.isSubscriptionActive = false,
    this.status = 'active',
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'role': role,
      'name': name,
      'email': email,
      'phone': phone,
      'profile_pic': profilePic,
      'city': city,
      'age': age,
      'gender': gender,
      'is_subscription_active': isSubscriptionActive,
      'status': status,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] ?? '',
      role: map['role'] ?? 'patient',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      phone: map['phone'] ?? '',
      profilePic: map['profile_pic'] ?? '',
      city: map['city'] ?? '',
      age: map['age']?.toInt() ?? 0,
      gender: map['gender'] ?? '',
      isSubscriptionActive: map['is_subscription_active'] ?? false,
      status: map['status'] ?? 'active',
    );
  }

  UserModel copyWith({
    String? uid,
    String? role,
    String? name,
    String? email,
    String? phone,
    String? profilePic,
    String? city,
    int? age,
    String? gender,
    bool? isSubscriptionActive,
    String? status,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      role: role ?? this.role,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      profilePic: profilePic ?? this.profilePic,
      city: city ?? this.city,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      isSubscriptionActive: isSubscriptionActive ?? this.isSubscriptionActive,
      status: status ?? this.status,
    );
  }
}

