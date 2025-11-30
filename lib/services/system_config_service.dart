import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/system_config.dart';

class SystemConfigService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collection = 'settings';
  static const String _documentId = 'systemConfig';

  // Get system configuration
  Future<SystemConfig?> getSystemConfig() async {
    try {
      final doc = await _firestore
          .collection(_collection)
          .doc(_documentId)
          .get();
      if (doc.exists) {
        return SystemConfig.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get system configuration: $e');
    }
  }

  // Update system configuration
  Future<void> updateSystemConfig(SystemConfig config) async {
    try {
      await _firestore
          .collection(_collection)
          .doc(_documentId)
          .set(config.toFirestore());
    } catch (e) {
      throw Exception('Failed to update system configuration: $e');
    }
  }

  // Stream system configuration for real-time updates
  Stream<SystemConfig?> getSystemConfigStream() {
    return _firestore.collection(_collection).doc(_documentId).snapshots().map((
      doc,
    ) {
      if (doc.exists) {
        return SystemConfig.fromFirestore(doc);
      }
      return null;
    });
  }
}
