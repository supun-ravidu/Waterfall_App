import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/staff_performance.dart';
import '../models/purchase.dart';
import '../models/user.dart';

class StaffPerformanceService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collection = 'staff_performance';

  // Get all staff performance records
  Future<List<StaffPerformance>> getAllStaffPerformance() async {
    try {
      final querySnapshot = await _firestore
          .collection(_collection)
          .orderBy('lastUpdated', descending: true)
          .get();

      return querySnapshot.docs
          .map((doc) => StaffPerformance.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to get staff performance: $e');
    }
  }

  // Get staff performance for a specific period
  Future<List<StaffPerformance>> getStaffPerformanceForPeriod(
    DateTime start,
    DateTime end,
  ) async {
    try {
      final querySnapshot = await _firestore
          .collection(_collection)
          .where(
            'periodStart',
            isGreaterThanOrEqualTo: Timestamp.fromDate(start),
          )
          .where('periodStart', isLessThanOrEqualTo: Timestamp.fromDate(end))
          .orderBy('periodStart')
          .get();

      final performances = querySnapshot.docs
          .map((doc) => StaffPerformance.fromFirestore(doc))
          .toList();

      // Sort by performance score in memory to avoid composite index requirement
      performances.sort(
        (a, b) => b.performanceScore.compareTo(a.performanceScore),
      );

      return performances;
    } catch (e) {
      throw Exception('Failed to get staff performance for period: $e');
    }
  }

  // Get performance for a specific staff member
  Future<StaffPerformance?> getStaffPerformance(
    String staffId,
    DateTime periodStart,
    DateTime periodEnd,
  ) async {
    try {
      final querySnapshot = await _firestore
          .collection(_collection)
          .where('staffId', isEqualTo: staffId)
          .where('periodStart', isEqualTo: Timestamp.fromDate(periodStart))
          .where('periodEnd', isEqualTo: Timestamp.fromDate(periodEnd))
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        return null;
      }

      return StaffPerformance.fromFirestore(querySnapshot.docs.first);
    } catch (e) {
      throw Exception('Failed to get staff performance: $e');
    }
  }

  // Update or create staff performance record
  Future<void> updateStaffPerformance({
    required String staffId,
    required String staffName,
    required DateTime periodStart,
    required DateTime periodEnd,
    int ticketsSold = 0,
    double revenueGenerated = 0.0,
    int customerInteractions = 0,
  }) async {
    try {
      final existingPerformance = await getStaffPerformance(
        staffId,
        periodStart,
        periodEnd,
      );

      if (existingPerformance != null) {
        // Update existing record
        final updatedPerformance = existingPerformance.copyWith(
          ticketsSold: existingPerformance.ticketsSold + ticketsSold,
          revenueGenerated:
              existingPerformance.revenueGenerated + revenueGenerated,
          customerInteractions:
              existingPerformance.customerInteractions + customerInteractions,
          lastUpdated: DateTime.now(),
        );

        await _firestore
            .collection(_collection)
            .doc(existingPerformance.id)
            .update(updatedPerformance.toFirestore());
      } else {
        // Create new record
        final newPerformance = StaffPerformance(
          id: '', // Will be set by Firestore
          staffId: staffId,
          staffName: staffName,
          ticketsSold: ticketsSold,
          revenueGenerated: revenueGenerated,
          customerInteractions: customerInteractions,
          periodStart: periodStart,
          periodEnd: periodEnd,
          lastUpdated: DateTime.now(),
        );

        await _firestore
            .collection(_collection)
            .add(newPerformance.toFirestore());
      }
    } catch (e) {
      throw Exception('Failed to update staff performance: $e');
    }
  }

  // Calculate performance from purchases (for data migration or recalculation)
  Future<void> calculatePerformanceFromPurchases() async {
    try {
      // Get all users (staff)
      final usersSnapshot = await _firestore
          .collection('users')
          .where('role', isEqualTo: 'staff')
          .get();
      final staffMembers = usersSnapshot.docs
          .map((doc) => User.fromFirestore(doc))
          .toList();

      // Get all purchases
      final purchasesSnapshot = await _firestore.collection('purchases').get();
      final purchases = purchasesSnapshot.docs
          .map((doc) => Purchase.fromFirestore(doc))
          .toList();

      // Group purchases by staff and period (monthly)
      final Map<String, Map<String, dynamic>> performanceData = {};

      for (final purchase in purchases) {
        // Assuming purchases have a staffId field (we'll add this later)
        final staffId = purchase.staffId ?? 'unknown';
        final periodKey = _getMonthlyPeriodKey(purchase.purchaseDate);

        if (!performanceData.containsKey(staffId)) {
          performanceData[staffId] = {
            'periods': <String, Map<String, dynamic>>{},
          };
        }

        if (!performanceData[staffId]!['periods'].containsKey(periodKey)) {
          performanceData[staffId]!['periods'][periodKey] = {
            'ticketsSold': 0,
            'revenueGenerated': 0.0,
            'customerInteractions': 0,
            'periodStart': _getPeriodStart(purchase.purchaseDate),
            'periodEnd': _getPeriodEnd(purchase.purchaseDate),
          };
        }

        final periodData = performanceData[staffId]!['periods'][periodKey];
        periodData['ticketsSold'] += purchase.tickets.length;
        periodData['revenueGenerated'] += purchase.totalAmount;
        periodData['customerInteractions'] +=
            1; // Each purchase counts as an interaction
      }

      // Update performance records
      for (final staffEntry in performanceData.entries) {
        final staffId = staffEntry.key;
        final staff = staffMembers.firstWhere(
          (s) => s.id == staffId,
          orElse: () => User(
            id: staffId,
            email: 'unknown',
            role: UserRole.staff,
            name: 'Unknown Staff',
          ),
        );

        for (final periodEntry in staffEntry.value['periods'].entries) {
          final periodData = periodEntry.value;
          await updateStaffPerformance(
            staffId: staffId,
            staffName: staff.name,
            periodStart: periodData['periodStart'],
            periodEnd: periodData['periodEnd'],
            ticketsSold: periodData['ticketsSold'],
            revenueGenerated: periodData['revenueGenerated'],
            customerInteractions: periodData['customerInteractions'],
          );
        }
      }
    } catch (e) {
      throw Exception('Failed to calculate performance from purchases: $e');
    }
  }

  // Get leaderboard for a specific period
  Future<List<StaffPerformance>> getLeaderboard(
    DateTime periodStart,
    DateTime periodEnd,
  ) async {
    try {
      final performances = await getStaffPerformanceForPeriod(
        periodStart,
        periodEnd,
      );
      performances.sort(
        (a, b) => b.performanceScore.compareTo(a.performanceScore),
      );
      return performances;
    } catch (e) {
      throw Exception('Failed to get leaderboard: $e');
    }
  }

  // Get top performers
  Future<List<StaffPerformance>> getTopPerformers(
    int limit,
    DateTime periodStart,
    DateTime periodEnd,
  ) async {
    try {
      final leaderboard = await getLeaderboard(periodStart, periodEnd);
      return leaderboard.take(limit).toList();
    } catch (e) {
      throw Exception('Failed to get top performers: $e');
    }
  }

  // Helper methods
  String _getMonthlyPeriodKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}';
  }

  DateTime _getPeriodStart(DateTime date) {
    return DateTime(date.year, date.month, 1);
  }

  DateTime _getPeriodEnd(DateTime date) {
    final nextMonth = date.month == 12 ? 1 : date.month + 1;
    final nextYear = date.month == 12 ? date.year + 1 : date.year;
    return DateTime(nextYear, nextMonth, 1).subtract(const Duration(days: 1));
  }

  // Stream for real-time updates
  Stream<List<StaffPerformance>> getStaffPerformanceStream() {
    return _firestore
        .collection(_collection)
        .orderBy('lastUpdated', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => StaffPerformance.fromFirestore(doc))
              .toList(),
        );
  }
}
