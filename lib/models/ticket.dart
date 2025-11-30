import 'package:cloud_firestore/cloud_firestore.dart';

enum TicketStatus {
  active,
  used,
  cancelled,
}

class Ticket {
  final String id;
  final String ticketId; // Human readable ID like TICKET-001
  final String userName;
  final String? userPhone;
  final String ticketTypeId;
  final String ticketTypeName;
  final double price;
  final int quantity;
  final DateTime purchaseDate;
  final DateTime eventDate;
  final String eventTime; // Format: "HH:MM"
  final String qrCodeData;
  final TicketStatus status;
  final DateTime? usedDate;

  const Ticket({
    required this.id,
    required this.ticketId,
    required this.userName,
    this.userPhone,
    required this.ticketTypeId,
    required this.ticketTypeName,
    required this.price,
    required this.quantity,
    required this.purchaseDate,
    required this.eventDate,
    required this.eventTime,
    required this.qrCodeData,
    this.status = TicketStatus.active,
    this.usedDate,
  });

  // Create Ticket from Firestore document
  factory Ticket.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Ticket(
      id: doc.id,
      ticketId: data['ticketId'] ?? '',
      userName: data['userName'] ?? '',
      userPhone: data['userPhone'],
      ticketTypeId: data['ticketTypeId'] ?? '',
      ticketTypeName: data['ticketTypeName'] ?? '',
      price: (data['price'] as num?)?.toDouble() ?? 0.0,
      quantity: (data['quantity'] as num?)?.toInt() ?? 1,
      purchaseDate: (data['purchaseDate'] as Timestamp).toDate(),
      eventDate: (data['eventDate'] as Timestamp).toDate(),
      eventTime: data['eventTime'] ?? '',
      qrCodeData: data['qrCodeData'] ?? '',
      status: TicketStatus.values.firstWhere(
        (status) => status.name == data['status'],
        orElse: () => TicketStatus.active,
      ),
      usedDate: data['usedDate'] != null
          ? (data['usedDate'] as Timestamp).toDate()
          : null,
    );
  }

  // Convert Ticket to Firestore data
  Map<String, dynamic> toFirestore() {
    return {
      'ticketId': ticketId,
      'userName': userName,
      'userPhone': userPhone,
      'ticketTypeId': ticketTypeId,
      'ticketTypeName': ticketTypeName,
      'price': price,
      'quantity': quantity,
      'purchaseDate': Timestamp.fromDate(purchaseDate),
      'eventDate': Timestamp.fromDate(eventDate),
      'eventTime': eventTime,
      'qrCodeData': qrCodeData,
      'status': status.name,
      'usedDate': usedDate != null ? Timestamp.fromDate(usedDate!) : null,
    };
  }

  // Copy with
  Ticket copyWith({
    String? id,
    String? ticketId,
    String? userName,
    String? userPhone,
    String? ticketTypeId,
    String? ticketTypeName,
    double? price,
    int? quantity,
    DateTime? purchaseDate,
    DateTime? eventDate,
    String? eventTime,
    String? qrCodeData,
    TicketStatus? status,
    DateTime? usedDate,
  }) {
    return Ticket(
      id: id ?? this.id,
      ticketId: ticketId ?? this.ticketId,
      userName: userName ?? this.userName,
      userPhone: userPhone ?? this.userPhone,
      ticketTypeId: ticketTypeId ?? this.ticketTypeId,
      ticketTypeName: ticketTypeName ?? this.ticketTypeName,
      price: price ?? this.price,
      quantity: quantity ?? this.quantity,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      eventDate: eventDate ?? this.eventDate,
      eventTime: eventTime ?? this.eventTime,
      qrCodeData: qrCodeData ?? this.qrCodeData,
      status: status ?? this.status,
      usedDate: usedDate ?? this.usedDate,
    );
  }

  // Generate QR code data
  static String generateQrCodeData(String ticketId, String userName, DateTime eventDate, String eventTime) {
    return '$ticketId|$userName|${eventDate.toIso8601String()}|$eventTime';
  }
}