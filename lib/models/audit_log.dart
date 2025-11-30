import 'package:cloud_firestore/cloud_firestore.dart';
import 'user.dart';

enum AuditEventType {
  login,
  logout,
  // Can be extended for other audit events in the future
}

class AuditLog {
  final String id;
  final String userId;
  final String userName;
  final UserRole userRole;
  final AuditEventType eventType;
  final DateTime timestamp;
  final String? ipAddress; // Optional for future use
  final String? userAgent; // Optional for future use

  const AuditLog({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userRole,
    required this.eventType,
    required this.timestamp,
    this.ipAddress,
    this.userAgent,
  });

  // Create AuditLog from Firestore document
  factory AuditLog.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AuditLog(
      id: doc.id,
      userId: data['userId'] ?? '',
      userName: data['userName'] ?? '',
      userRole: UserRole.values.firstWhere(
        (role) => role.name == data['userRole'],
        orElse: () => UserRole.staff,
      ),
      eventType: AuditEventType.values.firstWhere(
        (event) => event.name == data['eventType'],
        orElse: () => AuditEventType.login,
      ),
      timestamp: data['timestamp'] != null
          ? (data['timestamp'] as Timestamp).toDate()
          : DateTime.now(),
      ipAddress: data['ipAddress'],
      userAgent: data['userAgent'],
    );
  }

  // Convert AuditLog to Firestore data
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'userName': userName,
      'userRole': userRole.name,
      'eventType': eventType.name,
      'timestamp': FieldValue.serverTimestamp(),
      'ipAddress': ipAddress,
      'userAgent': userAgent,
    };
  }

  // Create a login audit log entry
  factory AuditLog.createLoginLog(User user) {
    return AuditLog(
      id: '', // Will be set by Firestore
      userId: user.id,
      userName: user.name,
      userRole: user.role,
      eventType: AuditEventType.login,
      timestamp: DateTime.now(),
    );
  }

  // Create a logout audit log entry
  factory AuditLog.createLogoutLog(User user) {
    return AuditLog(
      id: '', // Will be set by Firestore
      userId: user.id,
      userName: user.name,
      userRole: user.role,
      eventType: AuditEventType.logout,
      timestamp: DateTime.now(),
    );
  }
}
