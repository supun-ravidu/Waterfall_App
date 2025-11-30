import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user.dart';
import 'audit_log_service.dart';

class AuthService {
  final firebase_auth.FirebaseAuth _auth = firebase_auth.FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuditLogService _auditLogService = AuditLogService();

  // Get current user
  User? get currentUser {
    final firebaseUser = _auth.currentUser;
    if (firebaseUser == null) return null;

    // We need to get the role from Firestore
    // This is async, so we'll handle it in the calling code
    return null; // Will be handled by getCurrentUser()
  }

  // Get current user with role from Firestore
  Future<User?> getCurrentUser() async {
    final firebaseUser = _auth.currentUser;
    if (firebaseUser == null) return null;

    try {
      final doc = await _firestore
          .collection('users')
          .doc(firebaseUser.uid)
          .get();
      if (doc.exists) {
        return User.fromFirestore(doc);
      }
    } catch (e) {
      print('Error getting current user: $e');
    }
    return null;
  }

  // Sign in with email and password
  Future<User?> signIn(String email, String password) async {
    try {
      final result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (result.user != null) {
        // Get user data from Firestore
        final doc = await _firestore
            .collection('users')
            .doc(result.user!.uid)
            .get();
        if (doc.exists) {
          final user = User.fromFirestore(doc);

          // Log login event for admin and staff users
          if (user.role == UserRole.admin || user.role == UserRole.staff) {
            try {
              await _auditLogService.logLogin(user);
            } catch (auditError) {
              print('Failed to log login event: $auditError');
              // Don't fail the login if audit logging fails
            }
          }

          return user;
        }
      }
    } catch (e) {
      print('Sign in error: $e');
      rethrow;
    }
    return null;
  }

  // Sign out
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // Create user account (for admin creating staff accounts)
  Future<firebase_auth.UserCredential> createUser(
    String email,
    String password,
  ) async {
    return await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  // Save user data to Firestore
  Future<void> saveUserData(
    String uid,
    String email,
    String name,
    UserRole role,
  ) async {
    await _firestore.collection('users').doc(uid).set({
      'email': email,
      'name': name,
      'role': role.name,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // Stream of auth state changes
  Stream<User?> get authStateChanges {
    return _auth.authStateChanges().asyncMap((firebaseUser) async {
      if (firebaseUser == null) return null;

      try {
        final doc = await _firestore
            .collection('users')
            .doc(firebaseUser.uid)
            .get();
        if (doc.exists) {
          return User.fromFirestore(doc);
        }
      } catch (e) {
        print('Error in auth state change: $e');
      }
      return null;
    });
  }
}
