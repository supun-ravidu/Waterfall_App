import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/ticket_settings.dart';

class TicketSettingsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collection = 'settings';
  static const String _documentId = 'ticketSettings';

  // Get ticket settings
  Future<TicketSettings?> getTicketSettings() async {
    try {
      final doc = await _firestore.collection(_collection).doc(_documentId).get();
      if (doc.exists) {
        return TicketSettings.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get ticket settings: $e');
    }
  }

  // Update ticket settings
  Future<void> updateTicketSettings(TicketSettings settings) async {
    try {
      await _firestore.collection(_collection).doc(_documentId).set(settings.toFirestore());
    } catch (e) {
      throw Exception('Failed to update ticket settings: $e');
    }
  }

  // Stream ticket settings for real-time updates
  Stream<TicketSettings?> getTicketSettingsStream() {
    return _firestore.collection(_collection).doc(_documentId).snapshots().map((doc) {
      if (doc.exists) {
        return TicketSettings.fromFirestore(doc);
      }
      return null;
    });
  }
}