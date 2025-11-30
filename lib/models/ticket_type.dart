class TicketType {
  final String id;
  final String name;
  final double price; // in Rs. (Sri Lankan Rupee)

  const TicketType({
    required this.id,
    required this.name,
    required this.price,
  });

  // Create TicketType from Firestore document
  factory TicketType.fromFirestore(Map<String, dynamic> data, String id) {
    return TicketType(
      id: id,
      name: data['name'] ?? '',
      price: (data['price'] as num?)?.toDouble() ?? 0.0,
    );
  }

  // Convert TicketType to Firestore data
  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'price': price,
    };
  }

  // Copy with
  TicketType copyWith({
    String? id,
    String? name,
    double? price,
  }) {
    return TicketType(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
    );
  }
}