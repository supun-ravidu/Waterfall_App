import 'package:cloud_firestore/cloud_firestore.dart';

class SystemConfig {
  final String systemName;
  final String contactEmail;
  final String supportPhone;
  final bool maintenanceMode;
  final int maxDailyUsers;
  final String systemVersion;
  final String? termsUrl;
  final String? privacyUrl;
  final DateTime? lastUpdated;

  const SystemConfig({
    required this.systemName,
    required this.contactEmail,
    required this.supportPhone,
    required this.maintenanceMode,
    required this.maxDailyUsers,
    required this.systemVersion,
    this.termsUrl,
    this.privacyUrl,
    this.lastUpdated,
  });

  // Create SystemConfig from Firestore document
  factory SystemConfig.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return SystemConfig(
      systemName: data['systemName'] as String? ?? 'Ticket System',
      contactEmail: data['contactEmail'] as String? ?? '',
      supportPhone: data['supportPhone'] as String? ?? '',
      maintenanceMode: data['maintenanceMode'] as bool? ?? false,
      maxDailyUsers: data['maxDailyUsers'] as int? ?? 1000,
      systemVersion: data['systemVersion'] as String? ?? '1.0.0',
      termsUrl: data['termsUrl'] as String?,
      privacyUrl: data['privacyUrl'] as String?,
      lastUpdated: data['lastUpdated'] != null
          ? (data['lastUpdated'] as Timestamp).toDate()
          : null,
    );
  }

  // Convert SystemConfig to Firestore data
  Map<String, dynamic> toFirestore() {
    return {
      'systemName': systemName,
      'contactEmail': contactEmail,
      'supportPhone': supportPhone,
      'maintenanceMode': maintenanceMode,
      'maxDailyUsers': maxDailyUsers,
      'systemVersion': systemVersion,
      'termsUrl': termsUrl,
      'privacyUrl': privacyUrl,
      'lastUpdated': FieldValue.serverTimestamp(),
    };
  }

  // Copy with
  SystemConfig copyWith({
    String? systemName,
    String? contactEmail,
    String? supportPhone,
    bool? maintenanceMode,
    int? maxDailyUsers,
    String? systemVersion,
    String? termsUrl,
    String? privacyUrl,
    DateTime? lastUpdated,
  }) {
    return SystemConfig(
      systemName: systemName ?? this.systemName,
      contactEmail: contactEmail ?? this.contactEmail,
      supportPhone: supportPhone ?? this.supportPhone,
      maintenanceMode: maintenanceMode ?? this.maintenanceMode,
      maxDailyUsers: maxDailyUsers ?? this.maxDailyUsers,
      systemVersion: systemVersion ?? this.systemVersion,
      termsUrl: termsUrl ?? this.termsUrl,
      privacyUrl: privacyUrl ?? this.privacyUrl,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}
