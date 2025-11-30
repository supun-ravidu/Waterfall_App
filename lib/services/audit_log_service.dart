import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/audit_log.dart';
import '../models/user.dart';

class AuditLogService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Check Firebase connectivity
  Future<bool> isConnected() async {
    try {
      await _firestore.collection('audit_logs').limit(1).get();
      return true;
    } catch (e) {
      // Firebase connectivity check failed - will operate in offline mode
      return false;
    }
  }

  // Log an audit event
  Future<void> logEvent(AuditLog auditLog) async {
    try {
      await _firestore.collection('audit_logs').add(auditLog.toFirestore());
    } catch (e) {
      // Error logging audit event - rethrow to handle in calling code
      rethrow;
    }
  }

  // Log a login event for a user
  Future<void> logLogin(User user) async {
    final auditLog = AuditLog.createLoginLog(user);
    await logEvent(auditLog);
  }

  // Log a logout event for a user
  Future<void> logLogout(User user) async {
    final auditLog = AuditLog.createLogoutLog(user);
    await logEvent(auditLog);
  }

  // Get all audit logs (paginated, most recent first)
  Future<List<AuditLog>> getAuditLogs({
    int limit = 100,
    DocumentSnapshot? startAfter,
  }) async {
    try {
      Query query = _firestore
          .collection('audit_logs')
          .orderBy('timestamp', descending: true)
          .limit(limit);

      if (startAfter != null) {
        query = query.startAfterDocument(startAfter);
      }

      final querySnapshot = await query.get();
      return querySnapshot.docs
          .map((doc) => AuditLog.fromFirestore(doc))
          .toList();
    } catch (e) {
      // Error getting audit logs - returning empty list
      return [];
    }
  }

  // Get audit logs for specific user roles (admin and staff)
  Future<List<AuditLog>> getAdminStaffAuditLogs({int limit = 200}) async {
    try {
      // Try using whereIn query first (may fail on some Firestore configurations)
      final querySnapshot = await _firestore
          .collection('audit_logs')
          .where(
            'userRole',
            whereIn: [UserRole.admin.name, UserRole.staff.name],
          )
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();

      return querySnapshot.docs
          .map((doc) => AuditLog.fromFirestore(doc))
          .toList();
    } catch (e) {
      // Error with whereIn query, falling back to client-side filtering
      try {
        final allLogs = await getAuditLogs(limit: limit);
        return allLogs
            .where(
              (log) =>
                  log.userRole == UserRole.admin ||
                  log.userRole == UserRole.staff,
            )
            .toList();
      } catch (fallbackError) {
        // Fallback also failed - returning empty list
        return [];
      }
    }
  }

  // Get audit logs for a specific user
  Future<List<AuditLog>> getUserAuditLogs(
    String userId, {
    int limit = 50,
  }) async {
    try {
      final querySnapshot = await _firestore
          .collection('audit_logs')
          .where('userId', isEqualTo: userId)
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();

      return querySnapshot.docs
          .map((doc) => AuditLog.fromFirestore(doc))
          .toList();
    } catch (e) {
      // Error getting user audit logs - returning empty list
      return [];
    }
  }

  // Get audit logs within a date range
  Future<List<AuditLog>> getAuditLogsInDateRange(
    DateTime startDate,
    DateTime endDate, {
    List<String>? userRoles,
    int limit = 500,
  }) async {
    try {
      Query query = _firestore
          .collection('audit_logs')
          .where(
            'timestamp',
            isGreaterThanOrEqualTo: Timestamp.fromDate(startDate),
          )
          .where('timestamp', isLessThanOrEqualTo: Timestamp.fromDate(endDate))
          .orderBy('timestamp', descending: true)
          .limit(limit);

      if (userRoles != null && userRoles.isNotEmpty) {
        query = query.where('userRole', whereIn: userRoles);
      }

      final querySnapshot = await query.get();
      return querySnapshot.docs
          .map((doc) => AuditLog.fromFirestore(doc))
          .toList();
    } catch (e) {
      // Error getting audit logs in date range - returning empty list
      return [];
    }
  }

  // Get recent login activity (last 30 days) for admin and staff
  Future<List<AuditLog>> getRecentLoginActivity({int days = 30}) async {
    final endDate = DateTime.now();
    final startDate = endDate.subtract(Duration(days: days));

    return getAuditLogsInDateRange(
      startDate,
      endDate,
      userRoles: [UserRole.admin.name, UserRole.staff.name],
      limit: 1000,
    );
  }

  // Get login statistics
  Future<Map<String, dynamic>> getLoginStatistics({int days = 30}) async {
    try {
      final recentLogs = await getRecentLoginActivity(days: days);

      final adminLogins = recentLogs
          .where(
            (log) =>
                log.eventType == AuditEventType.login &&
                log.userRole == UserRole.admin,
          )
          .length;

      final staffLogins = recentLogs
          .where(
            (log) =>
                log.eventType == AuditEventType.login &&
                log.userRole == UserRole.staff,
          )
          .length;

      // Get unique users who logged in
      final uniqueAdminUsers = recentLogs
          .where(
            (log) =>
                log.eventType == AuditEventType.login &&
                log.userRole == UserRole.admin,
          )
          .map((log) => log.userId)
          .toSet()
          .length;

      final uniqueStaffUsers = recentLogs
          .where(
            (log) =>
                log.eventType == AuditEventType.login &&
                log.userRole == UserRole.staff,
          )
          .map((log) => log.userId)
          .toSet()
          .length;

      return {
        'totalLogins': adminLogins + staffLogins,
        'adminLogins': adminLogins,
        'staffLogins': staffLogins,
        'uniqueAdminUsers': uniqueAdminUsers,
        'uniqueStaffUsers': uniqueStaffUsers,
        'period': 'Last $days days',
      };
    } catch (e) {
      // Error getting login statistics - returning default values
      return {
        'totalLogins': 0,
        'adminLogins': 0,
        'staffLogins': 0,
        'uniqueAdminUsers': 0,
        'uniqueStaffUsers': 0,
        'period': 'Last $days days',
      };
    }
  }
}
