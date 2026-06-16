import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  final String uid;
  final String name;
  final String email;
  final String role;
  final int coins;
  final bool emailVerified;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    this.role = 'user',
    this.coins = 0,
    this.emailVerified = false,
    this.createdAt,
    this.updatedAt,
  });

  bool get isAdmin => role == 'admin';

  AppUser copyWith({
    String? uid,
    String? name,
    String? email,
    String? role,
    int? coins,
    bool? emailVerified,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AppUser(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      coins: coins ?? this.coins,
      emailVerified: emailVerified ?? this.emailVerified,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap({bool isCreate = true}) {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'role': role,
      'coins': coins,
      'emailVerified': emailVerified,
      if (isCreate)
        'createdAt': createdAt == null ? FieldValue.serverTimestamp() : Timestamp.fromDate(createdAt!),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory AppUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return AppUser(
      uid: doc.id,
      name: data['name'] as String? ?? 'Người dùng',
      email: data['email'] as String? ?? '',
      role: data['role'] as String? ?? 'user',
      coins: (data['coins'] as num?)?.toInt() ?? 0,
      emailVerified: data['emailVerified'] as bool? ?? false,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}
