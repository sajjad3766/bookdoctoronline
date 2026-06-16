import 'package:cloud_firestore/cloud_firestore.dart';

class AdminModel {
  final String uid;
  final String name;
  final String email;
  final String role; // 'super_admin' | 'moderator' | 'finance_admin'
  final List<String> permissions;
  final DateTime createdAt;
  final String createdBy;

  AdminModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    required this.permissions,
    required this.createdAt,
    required this.createdBy,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'role': role,
      'permissions': permissions,
      'created_at': Timestamp.fromDate(createdAt),
      'created_by': createdBy,
    };
  }

  factory AdminModel.fromMap(Map<String, dynamic> map) {
    DateTime parsedCreatedAt;
    var dt = map['created_at'];
    if (dt is Timestamp) {
      parsedCreatedAt = dt.toDate();
    } else if (dt is String) {
      parsedCreatedAt = DateTime.parse(dt);
    } else {
      parsedCreatedAt = DateTime.now();
    }

    return AdminModel(
      uid: map['uid'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      role: map['role'] ?? 'moderator',
      permissions: List<String>.from(map['permissions'] ?? []),
      createdAt: parsedCreatedAt,
      createdBy: map['created_by'] ?? '',
    );
  }

  AdminModel copyWith({
    String? uid,
    String? name,
    String? email,
    String? role,
    List<String>? permissions,
    DateTime? createdAt,
    String? createdBy,
  }) {
    return AdminModel(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      permissions: permissions ?? this.permissions,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
    );
  }
}
