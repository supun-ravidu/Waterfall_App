import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class StaffPerformance {
  final String id;
  final String staffId;
  final String staffName;
  final int ticketsSold;
  final double revenueGenerated;
  final int customerInteractions;
  final DateTime periodStart;
  final DateTime periodEnd;
  final DateTime lastUpdated;

  const StaffPerformance({
    required this.id,
    required this.staffId,
    required this.staffName,
    required this.ticketsSold,
    required this.revenueGenerated,
    required this.customerInteractions,
    required this.periodStart,
    required this.periodEnd,
    required this.lastUpdated,
  });

  // Create StaffPerformance from Firestore document
  factory StaffPerformance.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return StaffPerformance(
      id: doc.id,
      staffId: data['staffId'] ?? '',
      staffName: data['staffName'] ?? '',
      ticketsSold: data['ticketsSold'] ?? 0,
      revenueGenerated: (data['revenueGenerated'] ?? 0.0).toDouble(),
      customerInteractions: data['customerInteractions'] ?? 0,
      periodStart: (data['periodStart'] as Timestamp).toDate(),
      periodEnd: (data['periodEnd'] as Timestamp).toDate(),
      lastUpdated: (data['lastUpdated'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  // Convert StaffPerformance to Firestore data
  Map<String, dynamic> toFirestore() {
    return {
      'staffId': staffId,
      'staffName': staffName,
      'ticketsSold': ticketsSold,
      'revenueGenerated': revenueGenerated,
      'customerInteractions': customerInteractions,
      'periodStart': Timestamp.fromDate(periodStart),
      'periodEnd': Timestamp.fromDate(periodEnd),
      'lastUpdated': Timestamp.fromDate(lastUpdated),
    };
  }

  // Create a copy with updated values
  StaffPerformance copyWith({
    String? id,
    String? staffId,
    String? staffName,
    int? ticketsSold,
    double? revenueGenerated,
    int? customerInteractions,
    DateTime? periodStart,
    DateTime? periodEnd,
    DateTime? lastUpdated,
  }) {
    return StaffPerformance(
      id: id ?? this.id,
      staffId: staffId ?? this.staffId,
      staffName: staffName ?? this.staffName,
      ticketsSold: ticketsSold ?? this.ticketsSold,
      revenueGenerated: revenueGenerated ?? this.revenueGenerated,
      customerInteractions: customerInteractions ?? this.customerInteractions,
      periodStart: periodStart ?? this.periodStart,
      periodEnd: periodEnd ?? this.periodEnd,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }

  // Calculate performance score (custom algorithm)
  double get performanceScore {
    // Weighted score: 40% tickets, 50% revenue, 10% interactions
    const ticketWeight = 0.4;
    const revenueWeight = 0.5;
    const interactionWeight = 0.1;

    // Normalize values (assuming reasonable max values for scoring)
    final normalizedTickets = (ticketsSold / 50).clamp(0.0, 1.0); // Max 50 tickets
    final normalizedRevenue = (revenueGenerated / 5000).clamp(0.0, 1.0); // Max $5000
    final normalizedInteractions = (customerInteractions / 20).clamp(0.0, 1.0); // Max 20 interactions

    return (normalizedTickets * ticketWeight) +
           (normalizedRevenue * revenueWeight) +
           (normalizedInteractions * interactionWeight);
  }

  // Get performance level based on score
  String get performanceLevel {
    final score = performanceScore;
    if (score >= 0.8) return 'Excellent';
    if (score >= 0.6) return 'Good';
    if (score >= 0.4) return 'Average';
    if (score >= 0.2) return 'Below Average';
    return 'Needs Improvement';
  }

  // Get color for performance level
  static Color getPerformanceColor(String level) {
    switch (level) {
      case 'Excellent':
        return Colors.green;
      case 'Good':
        return Colors.blue;
      case 'Average':
        return Colors.orange;
      case 'Below Average':
        return Colors.redAccent;
      default:
        return Colors.grey;
    }
  }
}