import 'package:cloud_firestore/cloud_firestore.dart';
import 'ticket_type.dart';

class TicketSettings {
  final List<TicketType> ticketTypes;
  final int capacityLimit;
  final DateTime? defaultEventDate;
  final String? defaultEventTime;

  const TicketSettings({
    required this.ticketTypes,
    required this.capacityLimit,
    this.defaultEventDate,
    this.defaultEventTime,
  });

  // Create TicketSettings from Firestore document
  factory TicketSettings.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final typesData = data['ticketTypes'] as List<dynamic>? ?? [];
    final ticketTypes = typesData.map((typeData) {
      final typeMap = typeData as Map<String, dynamic>;
      final id = typeMap['id'] as String? ?? '';
      return TicketType.fromFirestore(typeMap, id);
    }).toList();

    return TicketSettings(
      ticketTypes: ticketTypes,
      capacityLimit: data['capacityLimit'] as int? ?? 0,
      defaultEventDate: data['defaultEventDate'] != null
          ? (data['defaultEventDate'] as Timestamp).toDate()
          : null,
      defaultEventTime: data['defaultEventTime'] as String?,
    );
  }

  // Convert TicketSettings to Firestore data
  Map<String, dynamic> toFirestore() {
    return {
      'ticketTypes': ticketTypes.map((type) => {
        'id': type.id,
        'name': type.name,
        'price': type.price,
      }).toList(),
      'capacityLimit': capacityLimit,
      'defaultEventDate': defaultEventDate != null ? Timestamp.fromDate(defaultEventDate!) : null,
      'defaultEventTime': defaultEventTime,
    };
  }

  // Copy with
  TicketSettings copyWith({
    List<TicketType>? ticketTypes,
    int? capacityLimit,
    DateTime? defaultEventDate,
    String? defaultEventTime,
  }) {
    return TicketSettings(
      ticketTypes: ticketTypes ?? this.ticketTypes,
      capacityLimit: capacityLimit ?? this.capacityLimit,
      defaultEventDate: defaultEventDate ?? this.defaultEventDate,
      defaultEventTime: defaultEventTime ?? this.defaultEventTime,
    );
  }
}