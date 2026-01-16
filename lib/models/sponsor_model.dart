import 'package:cloud_firestore/cloud_firestore.dart';

/// Model representing a sponsor in the app
class Sponsor {
  final String id;
  final String name;
  final String summary;
  final String? link;
  final String description;
  final String? promoCode;
  final String? phone;
  final DateTime? endDate;
  final DateTime createdAt;
  final bool isActive;

  Sponsor({
    required this.id,
    required this.name,
    required this.summary,
    this.link,
    required this.description,
    this.promoCode,
    this.phone,
    this.endDate,
    required this.createdAt,
    this.isActive = true,
  });

  /// Create from Firestore document
  factory Sponsor.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Sponsor(
      id: doc.id,
      name: data['name'] ?? '',
      summary: data['summary'] ?? '',
      link: data['link'],
      description: data['description'] ?? '',
      promoCode: data['promoCode'],
      phone: data['phone'],
      endDate: data['endDate'] != null 
          ? (data['endDate'] as Timestamp).toDate() 
          : null,
      createdAt: data['createdAt'] != null 
          ? (data['createdAt'] as Timestamp).toDate() 
          : DateTime.now(),
      isActive: data['isActive'] ?? true,
    );
  }

  /// Convert to Firestore map
  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'summary': summary,
      'link': link,
      'description': description,
      'promoCode': promoCode,
      'phone': phone,
      'endDate': endDate != null ? Timestamp.fromDate(endDate!) : null,
      'createdAt': Timestamp.fromDate(createdAt),
      'isActive': isActive,
    };
  }

  /// Create a copy with updated fields
  Sponsor copyWith({
    String? id,
    String? name,
    String? summary,
    String? link,
    String? description,
    String? promoCode,
    String? phone,
    DateTime? endDate,
    DateTime? createdAt,
    bool? isActive,
    bool clearPromoCode = false,
    bool clearPhone = false,
    bool clearLink = false,
    bool clearEndDate = false,
  }) {
    return Sponsor(
      id: id ?? this.id,
      name: name ?? this.name,
      summary: summary ?? this.summary,
      link: clearLink ? null : (link ?? this.link),
      description: description ?? this.description,
      promoCode: clearPromoCode ? null : (promoCode ?? this.promoCode),
      phone: clearPhone ? null : (phone ?? this.phone),
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      createdAt: createdAt ?? this.createdAt,
      isActive: isActive ?? this.isActive,
    );
  }

  /// Check if sponsor is currently active (not expired and isActive is true)
  bool get isCurrentlyActive {
    if (!isActive) return false;
    if (endDate == null) return true;
    return endDate!.isAfter(DateTime.now());
  }
}
