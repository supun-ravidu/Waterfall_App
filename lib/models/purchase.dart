import 'package:cloud_firestore/cloud_firestore.dart';
import 'ticket.dart';

class Purchase {
  final String id;
  final String customerName;
  final String? customerPhone;
  final List<Ticket> tickets;
  final DateTime purchaseDate;
  final double totalAmount;
  final String? staffId; // ID of the staff member who made the sale

  const Purchase({
    required this.id,
    required this.customerName,
    this.customerPhone,
    required this.tickets,
    required this.purchaseDate,
    required this.totalAmount,
    this.staffId,
  });

  // Create Purchase from Firestore document
  factory Purchase.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final ticketsData = data['tickets'] as List<dynamic>? ?? [];

    final tickets = ticketsData.map((ticketData) {
      final ticketMap = ticketData as Map<String, dynamic>;
      return Ticket(
        id: ticketMap['id'] ?? '',
        ticketId: ticketMap['ticketId'] ?? '',
        userName: ticketMap['userName'] ?? '',
        userPhone: ticketMap['userPhone'],
        ticketTypeId: ticketMap['ticketTypeId'] ?? '',
        ticketTypeName: ticketMap['ticketTypeName'] ?? '',
        price: (ticketMap['price'] as num?)?.toDouble() ?? 0.0,
        quantity: (ticketMap['quantity'] as num?)?.toInt() ?? 1,
        purchaseDate: (ticketMap['purchaseDate'] as Timestamp).toDate(),
        eventDate: (ticketMap['eventDate'] as Timestamp).toDate(),
        eventTime: ticketMap['eventTime'] ?? '',
        qrCodeData: ticketMap['qrCodeData'] ?? '',
        status: TicketStatus.values.firstWhere(
          (status) => status.name == ticketMap['status'],
          orElse: () => TicketStatus.active,
        ),
        usedDate: ticketMap['usedDate'] != null
            ? (ticketMap['usedDate'] as Timestamp).toDate()
            : null,
      );
    }).toList();

    return Purchase(
      id: doc.id,
      customerName: data['customerName'] ?? '',
      customerPhone: data['customerPhone'],
      tickets: tickets,
      purchaseDate: (data['purchaseDate'] as Timestamp).toDate(),
      totalAmount: (data['totalAmount'] as num?)?.toDouble() ?? 0.0,
      staffId: data['staffId'],
    );
  }

  // Convert Purchase to Firestore data
  Map<String, dynamic> toFirestore() {
    return {
      'customerName': customerName,
      'customerPhone': customerPhone,
      'tickets': tickets.map((ticket) => {
        'id': ticket.id,
        'ticketId': ticket.ticketId,
        'userName': ticket.userName,
        'userPhone': ticket.userPhone,
        'ticketTypeId': ticket.ticketTypeId,
        'ticketTypeName': ticket.ticketTypeName,
        'price': ticket.price,
        'quantity': ticket.quantity,
        'purchaseDate': Timestamp.fromDate(ticket.purchaseDate),
        'eventDate': Timestamp.fromDate(ticket.eventDate),
        'eventTime': ticket.eventTime,
        'qrCodeData': ticket.qrCodeData,
        'status': ticket.status.name,
        'usedDate': ticket.usedDate != null ? Timestamp.fromDate(ticket.usedDate!) : null,
      }).toList(),
      'purchaseDate': Timestamp.fromDate(purchaseDate),
      'totalAmount': totalAmount,
      'staffId': staffId,
    };
  }

  // Copy with
  Purchase copyWith({
    String? id,
    String? customerName,
    String? customerPhone,
    List<Ticket>? tickets,
    DateTime? purchaseDate,
    double? totalAmount,
    String? staffId,
  }) {
    return Purchase(
      id: id ?? this.id,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      tickets: tickets ?? this.tickets,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      totalAmount: totalAmount ?? this.totalAmount,
      staffId: staffId ?? this.staffId,
    );
  }
}