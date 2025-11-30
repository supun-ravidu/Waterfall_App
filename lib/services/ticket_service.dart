import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/ticket.dart';
import '../models/ticket_type.dart';
import 'ticket_settings_service.dart';

class TicketService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TicketSettingsService _settingsService = TicketSettingsService();
  static const String _collection = 'tickets';

  // Generate next ticket ID
  Future<String> _generateTicketId() async {
    final querySnapshot = await _firestore.collection(_collection).get();
    final count = querySnapshot.docs.length + 1;
    return 'TICKET-${count.toString().padLeft(3, '0')}';
  }

  // Create a new ticket
  Future<Ticket> createTicket({
    required String userName,
    String? userPhone,
    required TicketType ticketType,
    required int quantity,
    DateTime? eventDate,
    String? eventTime,
  }) async {
    try {
      // Get settings for defaults
      final settings = await _settingsService.getTicketSettings();
      final defaultEventDate = eventDate ?? settings?.defaultEventDate ?? DateTime.now().add(const Duration(days: 1));
      final defaultEventTime = eventTime ?? settings?.defaultEventTime ?? '19:00';

      final ticketId = await _generateTicketId();
      final qrCodeData = Ticket.generateQrCodeData(ticketId, userName, defaultEventDate, defaultEventTime);

      final ticket = Ticket(
        id: '', // Will be set by Firestore
        ticketId: ticketId,
        userName: userName,
        userPhone: userPhone,
        ticketTypeId: ticketType.id,
        ticketTypeName: ticketType.name,
        price: ticketType.price,
        quantity: quantity,
        purchaseDate: DateTime.now(),
        eventDate: defaultEventDate,
        eventTime: defaultEventTime,
        qrCodeData: qrCodeData,
        status: TicketStatus.active,
      );

      final docRef = await _firestore.collection(_collection).add(ticket.toFirestore());
      return ticket.copyWith(id: docRef.id);
    } catch (e) {
      throw Exception('Failed to create ticket: $e');
    }
  }

  // Get ticket by ID
  Future<Ticket?> getTicket(String ticketId) async {
    try {
      final querySnapshot = await _firestore
          .collection(_collection)
          .where('ticketId', isEqualTo: ticketId)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        return null;
      }

      return Ticket.fromFirestore(querySnapshot.docs.first);
    } catch (e) {
      throw Exception('Failed to get ticket: $e');
    }
  }

  // Get tickets by user name
  Future<List<Ticket>> getTicketsByUser(String userName) async {
    try {
      final querySnapshot = await _firestore
          .collection(_collection)
          .where('userName', isEqualTo: userName)
          .orderBy('purchaseDate', descending: true)
          .get();

      return querySnapshot.docs.map((doc) => Ticket.fromFirestore(doc)).toList();
    } catch (e) {
      throw Exception('Failed to get user tickets: $e');
    }
  }

  // Update ticket status
  Future<void> updateTicketStatus(String ticketId, TicketStatus status) async {
    try {
      final querySnapshot = await _firestore
          .collection(_collection)
          .where('ticketId', isEqualTo: ticketId)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        throw Exception('Ticket not found');
      }

      final Map<String, dynamic> updateData = {
        'status': status.name,
      };

      if (status == TicketStatus.used) {
        updateData['usedDate'] = Timestamp.now();
      }

      await querySnapshot.docs.first.reference.update(updateData);
    } catch (e) {
      throw Exception('Failed to update ticket status: $e');
    }
  }

  // Get all tickets (for admin/staff)
  Future<List<Ticket>> getAllTickets() async {
    try {
      final querySnapshot = await _firestore
          .collection(_collection)
          .orderBy('purchaseDate', descending: true)
          .get();

      return querySnapshot.docs.map((doc) => Ticket.fromFirestore(doc)).toList();
    } catch (e) {
      throw Exception('Failed to get tickets: $e');
    }
  }

  // Get tickets by status
  Future<List<Ticket>> getTicketsByStatus(TicketStatus status) async {
    try {
      final querySnapshot = await _firestore
          .collection(_collection)
          .where('status', isEqualTo: status.name)
          .orderBy('purchaseDate', descending: true)
          .get();

      return querySnapshot.docs.map((doc) => Ticket.fromFirestore(doc)).toList();
    } catch (e) {
      throw Exception('Failed to get tickets by status: $e');
    }
  }

  // Stream tickets for real-time updates
  Stream<List<Ticket>> getTicketsStream() {
    return _firestore
        .collection(_collection)
        .orderBy('purchaseDate', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => Ticket.fromFirestore(doc)).toList());
  }

  // Get ticket count by status
  Future<Map<TicketStatus, int>> getTicketCounts() async {
    try {
      final allTickets = await getAllTickets();
      final counts = <TicketStatus, int>{};

      for (final status in TicketStatus.values) {
        counts[status] = allTickets.where((ticket) => ticket.status == status).length;
      }

      return counts;
    } catch (e) {
      throw Exception('Failed to get ticket counts: $e');
    }
  }
}