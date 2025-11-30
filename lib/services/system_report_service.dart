import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user.dart';
import '../models/ticket.dart';
import '../models/purchase.dart';
import 'user_management_service.dart';
import 'ticket_service.dart';
import 'purchase_service.dart';

class SystemReportData {
  final int totalUsers;
  final int totalAdmins;
  final int totalStaff;
  final int totalCustomers;
  final int totalTickets;
  final int activeTickets;
  final int usedTickets;
  final int totalPurchases;
  final double totalRevenue;
  final DateTime generatedAt;

  SystemReportData({
    required this.totalUsers,
    required this.totalAdmins,
    required this.totalStaff,
    required this.totalCustomers,
    required this.totalTickets,
    required this.activeTickets,
    required this.usedTickets,
    required this.totalPurchases,
    required this.totalRevenue,
    required this.generatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'totalUsers': totalUsers,
      'totalAdmins': totalAdmins,
      'totalStaff': totalStaff,
      'totalCustomers': totalCustomers,
      'totalTickets': totalTickets,
      'activeTickets': activeTickets,
      'usedTickets': usedTickets,
      'totalPurchases': totalPurchases,
      'totalRevenue': totalRevenue,
      'generatedAt': generatedAt.toIso8601String(),
    };
  }
}

class SystemReportService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final UserManagementService _userService = UserManagementService();
  final TicketService _ticketService = TicketService();
  final PurchaseService _purchaseService = PurchaseService();

  Future<SystemReportData> generateSystemReport() async {
    try {
      // Get all users
      final allUsers = await _userService.getAllUsers();

      // Categorize users by role
      final admins = allUsers
          .where((user) => user.role == UserRole.admin)
          .length;
      final staff = allUsers
          .where((user) => user.role == UserRole.staff)
          .length;
      // Customers are users who have made purchases but don't have admin/staff roles
      // For now, we'll count all non-admin non-staff as customers, but this might need refinement
      final customers = allUsers
          .where(
            (user) =>
                user.role != UserRole.admin && user.role != UserRole.staff,
          )
          .length;

      // Get ticket statistics
      final ticketCounts = await _ticketService.getTicketCounts();
      final totalTickets = ticketCounts.values.fold(
        0,
        (sum, count) => sum + count,
      );
      final activeTickets = ticketCounts[TicketStatus.active] ?? 0;
      final usedTickets = ticketCounts[TicketStatus.used] ?? 0;

      // Get purchase statistics
      final allPurchases = await _purchaseService.getAllPurchases();
      final totalPurchases = allPurchases.length;
      final totalRevenue = allPurchases.fold(
        0.0,
        (sum, purchase) => sum + purchase.totalAmount,
      );

      return SystemReportData(
        totalUsers: allUsers.length,
        totalAdmins: admins,
        totalStaff: staff,
        totalCustomers: customers,
        totalTickets: totalTickets,
        activeTickets: activeTickets,
        usedTickets: usedTickets,
        totalPurchases: totalPurchases,
        totalRevenue: totalRevenue,
        generatedAt: DateTime.now(),
      );
    } catch (e) {
      throw Exception('Failed to generate system report: $e');
    }
  }

  // Get collection counts for system health
  Future<Map<String, int>> getCollectionCounts() async {
    try {
      final results = await Future.wait([
        _firestore.collection('users').count().get(),
        _firestore.collection('tickets').count().get(),
        _firestore.collection('purchases').count().get(),
        _firestore.collection('ticket_types').count().get(),
        _firestore.collection('staff_performance').count().get(),
      ]);

      return {
        'users': results[0].count ?? 0,
        'tickets': results[1].count ?? 0,
        'purchases': results[2].count ?? 0,
        'ticket_types': results[3].count ?? 0,
        'staff_performance': results[4].count ?? 0,
      };
    } catch (e) {
      throw Exception('Failed to get collection counts: $e');
    }
  }

  // Get recent activity (last 30 days)
  Future<Map<String, dynamic>> getRecentActivity() async {
    try {
      final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));

      // Recent purchases
      final recentPurchasesQuery = await _firestore
          .collection('purchases')
          .where(
            'purchaseDate',
            isGreaterThan: Timestamp.fromDate(thirtyDaysAgo),
          )
          .orderBy('purchaseDate', descending: true)
          .get();

      final recentPurchases = recentPurchasesQuery.docs
          .map((doc) => Purchase.fromFirestore(doc))
          .toList();

      // Recent tickets
      final recentTicketsQuery = await _firestore
          .collection('tickets')
          .where(
            'purchaseDate',
            isGreaterThan: Timestamp.fromDate(thirtyDaysAgo),
          )
          .orderBy('purchaseDate', descending: true)
          .get();

      final recentTickets = recentTicketsQuery.docs
          .map((doc) => Ticket.fromFirestore(doc))
          .toList();

      // Calculate metrics
      final recentRevenue = recentPurchases.fold(
        0.0,
        (sum, purchase) => sum + purchase.totalAmount,
      );
      final recentTicketsSold = recentTickets.length;

      return {
        'recentPurchases': recentPurchases.length,
        'recentTicketsSold': recentTicketsSold,
        'recentRevenue': recentRevenue,
        'period': 'Last 30 days',
      };
    } catch (e) {
      throw Exception('Failed to get recent activity: $e');
    }
  }
}
