import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/purchase.dart';
import '../models/ticket.dart';
import '../models/ticket_type.dart';
import 'ticket_service.dart';
import 'staff_performance_service.dart';

class PurchaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TicketService _ticketService = TicketService();
  final StaffPerformanceService _performanceService = StaffPerformanceService();
  static const String _collection = 'purchases';

  // Create a new purchase with multiple tickets
  Future<Purchase> createPurchase({
    required String customerName,
    String? customerPhone,
    required Map<TicketType, int> ticketSelections, // TicketType -> quantity
    DateTime? eventDate,
    String? eventTime,
    String? staffId, // ID of the staff member making the sale
    String? staffName, // Name of the staff member making the sale
  }) async {
    try {
      final tickets = <Ticket>[];
      double totalAmount = 0.0;

      // Create individual tickets for each type and quantity
      for (final entry in ticketSelections.entries) {
        final ticketType = entry.key;
        final quantity = entry.value;

        if (quantity > 0) {
          final ticket = await _ticketService.createTicket(
            userName: customerName,
            userPhone: customerPhone,
            ticketType: ticketType,
            quantity: quantity,
            eventDate: eventDate,
            eventTime: eventTime,
          );
          tickets.add(ticket);
          totalAmount += ticket.price * ticket.quantity;
        }
      }

      final purchase = Purchase(
        id: '', // Will be set by Firestore
        customerName: customerName,
        customerPhone: customerPhone,
        tickets: tickets,
        purchaseDate: DateTime.now(),
        totalAmount: totalAmount,
        staffId: staffId,
      );

      final docRef = await _firestore.collection(_collection).add(purchase.toFirestore());
      final createdPurchase = purchase.copyWith(id: docRef.id);

      // Update staff performance if staffId is provided
      if (staffId != null && staffName != null) {
        try {
          final now = DateTime.now();
          final periodStart = DateTime(now.year, now.month, 1);
          final periodEnd = DateTime(now.year, now.month + 1, 1).subtract(const Duration(days: 1));

          await _performanceService.updateStaffPerformance(
            staffId: staffId,
            staffName: staffName,
            periodStart: periodStart,
            periodEnd: periodEnd,
            ticketsSold: tickets.length,
            revenueGenerated: totalAmount,
            customerInteractions: 1, // Each purchase counts as one interaction
          );
        } catch (e) {
          // Don't fail the purchase if performance update fails
          print('Warning: Failed to update staff performance: $e');
        }
      }

      return createdPurchase;
    } catch (e) {
      throw Exception('Failed to create purchase: $e');
    }
  }

  // Get purchase by ID
  Future<Purchase?> getPurchase(String purchaseId) async {
    try {
      final doc = await _firestore.collection(_collection).doc(purchaseId).get();
      if (!doc.exists) {
        return null;
      }
      return Purchase.fromFirestore(doc);
    } catch (e) {
      throw Exception('Failed to get purchase: $e');
    }
  }

  // Get all purchases (for admin/staff)
  Future<List<Purchase>> getAllPurchases() async {
    try {
      final querySnapshot = await _firestore
          .collection(_collection)
          .orderBy('purchaseDate', descending: true)
          .get();

      return querySnapshot.docs.map((doc) => Purchase.fromFirestore(doc)).toList();
    } catch (e) {
      throw Exception('Failed to get purchases: $e');
    }
  }

  // Get purchases by customer name
  Future<List<Purchase>> getPurchasesByCustomer(String customerName) async {
    try {
      final querySnapshot = await _firestore
          .collection(_collection)
          .where('customerName', isEqualTo: customerName)
          .orderBy('purchaseDate', descending: true)
          .get();

      return querySnapshot.docs.map((doc) => Purchase.fromFirestore(doc)).toList();
    } catch (e) {
      throw Exception('Failed to get customer purchases: $e');
    }
  }

  // Stream purchases for real-time updates
  Stream<List<Purchase>> getPurchasesStream() {
    return _firestore
        .collection(_collection)
        .orderBy('purchaseDate', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => Purchase.fromFirestore(doc)).toList());
  }
}