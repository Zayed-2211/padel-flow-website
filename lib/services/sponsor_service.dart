import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/sponsor_model.dart';

/// Service for managing sponsors in Firestore
class SponsorService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  CollectionReference<Map<String, dynamic>> get _sponsorsCollection =>
      _firestore.collection('sponsors');

  /// Stream of all active sponsors (not expired and isActive = true)
  Stream<List<Sponsor>> getActiveSponsors() {
    // Fetch all sponsors and filter client-side to avoid Firestore composite index requirement
    return _sponsorsCollection
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          final now = DateTime.now();
          return snapshot.docs
              .map((doc) => Sponsor.fromFirestore(doc))
              .where((sponsor) => 
                  sponsor.isActive && 
                  (sponsor.endDate == null || sponsor.endDate!.isAfter(now)))
              .toList();
        });
  }

  /// Stream of all sponsors (for admin management)
  Stream<List<Sponsor>> getAllSponsors() {
    return _sponsorsCollection
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Sponsor.fromFirestore(doc)).toList());
  }

  /// Create a new sponsor
  Future<String> createSponsor(Sponsor sponsor) async {
    final docRef = await _sponsorsCollection.add(sponsor.toFirestore());
    return docRef.id;
  }

  /// Update an existing sponsor
  Future<void> updateSponsor(Sponsor sponsor) async {
    await _sponsorsCollection.doc(sponsor.id).update(sponsor.toFirestore());
  }

  /// Delete a sponsor
  Future<void> deleteSponsor(String sponsorId) async {
    await _sponsorsCollection.doc(sponsorId).delete();
  }

  /// Toggle sponsor active status
  Future<void> toggleSponsorActive(String sponsorId, bool isActive) async {
    await _sponsorsCollection.doc(sponsorId).update({'isActive': isActive});
  }
}
