import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole {
  staff,
  admin,
}

class User {
  final String id;
  final String email;
  final UserRole role;
  final String name;
  final DateTime? createdAt;

  const User({
    required this.id,
    required this.email,
    required this.role,
    required this.name,
    this.createdAt,
  });

  // Create User from Firestore document
  factory User.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return User(
      id: doc.id,
      email: data['email'] ?? '',
      role: UserRole.values.firstWhere(
        (role) => role.name == data['role'],
        orElse: () => UserRole.staff,
      ),
      name: data['name'] ?? '',
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : null,
    );
  }

  // Convert User to Firestore data
  Map<String, dynamic> toFirestore() {
    return {
      'email': email,
      'role': role.name,
      'name': name,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  // Create User from Firebase Auth user (for current user)
  factory User.fromAuth(String uid, String email, String name, UserRole role) {
    return User(
      id: uid,
      email: email,
      role: role,
      name: name,
    );
  }
}