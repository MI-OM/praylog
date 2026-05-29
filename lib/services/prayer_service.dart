import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../models/prayer_model.dart';

class PrayerService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final _uuid = const Uuid();

  CollectionReference get _prayers => _db.collection('prayers');

  // ── Create ─────────────────────────────────────────────────────────────────
  Future<Prayer> createPrayer({
    required String userId,
    required String title,
    required String personName,
    String note = '',
    required PrayerTag tag,
    required PrayerCategory category,
    String? customCategory,
    required PrayerDuration duration,
    int? customDays,
    required Visibility visibility,
    String location = '',
    String? groupId,
    String? chainId,
    String? chainTitle,
  }) async {
    final now = DateTime.now();
    final effectiveChainId = chainTitle != null && chainTitle.isNotEmpty
      ? (chainId ?? _uuid.v4())
      : null;
    final prayer = Prayer(
      id: _uuid.v4(),
      userId: userId,
      title: title,
      personName: personName,
      note: note,
      tag: tag,
      category: category,
      customCategory: customCategory,
      duration: duration,
      customDays: duration == PrayerDuration.custom ? customDays : null,
      visibility: visibility,
      location: location,
      groupId: groupId,
      chainId: effectiveChainId,
      chainTitle: chainTitle,
      createdAt: now,
      status: PrayerStatus.open,
      statusHistory: [
        StatusHistoryEntry(status: PrayerStatus.open, timestamp: now),
      ],
    );
    await _prayers.doc(prayer.id).set(prayer.toFirestore());
    if (groupId != null) {
      await _db.collection('groups').doc(groupId)
          .collection('prayers').doc(prayer.id)
          .set(prayer.toFirestore());
    }
    return prayer;
  }

  // ── Read ───────────────────────────────────────────────────────────────────
  Stream<List<Prayer>> watchMyPrayers(String userId) {
    return _prayers
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((d) => Prayer.fromFirestore(d)).toList());
  }

  Stream<List<Prayer>> watchPublicPrayers() {
    return _prayers
        .where('visibility', isEqualTo: 'public')
        .where('status', whereIn: ['open', 'ongoing'])
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snap) => snap.docs.map((d) => Prayer.fromFirestore(d)).toList());
  }

  Stream<List<Prayer>> watchTestimonies(String userId) {
    // Returns public answered prayers + user's own answered prayers
    return _prayers
        .where('status', isEqualTo: 'answered')
        .orderBy('answeredAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => Prayer.fromFirestore(d))
            .where((p) => p.userId == userId || p.visibility == Visibility.public)
            .toList());
  }

  Stream<List<Prayer>> watchChainPrayers(String chainId) {
    return _prayers
        .where('chainId', isEqualTo: chainId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((d) => Prayer.fromFirestore(d)).toList());
  }

  Future<Prayer?> getPrayer(String id) async {
    final doc = await _prayers.doc(id).get();
    if (!doc.exists) return null;
    return Prayer.fromFirestore(doc);
  }

  // ── Log Prayer ─────────────────────────────────────────────────────────────
  Future<void> logPrayed(String prayerId, PrayerLogEntry entry) async {
    final doc = await _prayers.doc(prayerId).get();
    final prayer = Prayer.fromFirestore(doc);

    final updates = <String, dynamic>{
      'prayerLog': FieldValue.arrayUnion([entry.toMap()]),
    };

    // Auto-advance from open → ongoing on first confirmation
    if (prayer.status == PrayerStatus.open) {
      final now = DateTime.now();
      updates['status'] = PrayerStatus.ongoing.name;
      updates['statusHistory'] = FieldValue.arrayUnion([
        StatusHistoryEntry(status: PrayerStatus.ongoing, timestamp: now).toMap(),
      ]);
    }
    await _prayers.doc(prayerId).update(updates);
  }

  // ── Mark Answered ──────────────────────────────────────────────────────────
  Future<void> markAnswered({
    required String prayerId,
    required String userId,
    required String testimonyText,
    required Visibility testimonyVisibility,
  }) async {
    final now = DateTime.now();
    final shareToken = const Uuid().v4().substring(0, 8);

    await _prayers.doc(prayerId).update({
      'status': PrayerStatus.answered.name,
      'answeredAt': Timestamp.fromDate(now),
      'statusHistory': FieldValue.arrayUnion([
        StatusHistoryEntry(status: PrayerStatus.answered, timestamp: now).toMap(),
      ]),
      'testimony': Testimony(
        text: testimonyText,
        visibility: testimonyVisibility,
        shareToken: shareToken,
      ).toMap(),
    });

    // Update user answered count
    await _db.collection('users').doc(userId).update({
      'answeredCount': FieldValue.increment(1),
    });

    // Notify subscribers via Cloud Function trigger (handled server-side)
  }

  // ── Like & Pray (Public Board) ─────────────────────────────────────────────
  Future<void> toggleLike(String prayerId, String userId) async {
    final doc = await _prayers.doc(prayerId).get();
    final prayer = Prayer.fromFirestore(doc);
    final hasLiked = prayer.likedBy.contains(userId);

    await _prayers.doc(prayerId).update({
      'likedBy': hasLiked
          ? FieldValue.arrayRemove([userId])
          : FieldValue.arrayUnion([userId]),
    });
  }

  Future<void> addToPrayerList(String prayerId, String userId) async {
    await _prayers.doc(prayerId).update({
      'prayedBy': FieldValue.arrayUnion([userId]),
      'subscribers': FieldValue.arrayUnion([userId]),
    });
  }

  // ── Status Update ──────────────────────────────────────────────────────────
  Future<Prayer> updatePrayer({
    required String prayerId,
    required String title,
    required String personName,
    required String note,
    required PrayerTag tag,
    required PrayerCategory category,
    String? customCategory,
    required PrayerDuration duration,
    int? customDays,
    required Visibility visibility,
    required String location,
    String? groupId,
    String? chainId,
    String? chainTitle,
  }) async {
    await _prayers.doc(prayerId).update({
      'title': title,
      'personName': personName,
      'note': note,
      'tag': tag.name,
      'category': category.name,
      'customCategory': customCategory,
      'duration': duration.name,
      'customDays': duration == PrayerDuration.custom ? customDays : null,
      'visibility': visibility.name,
      'location': location,
      'groupId': groupId,
      'chainId': chainId,
      'chainTitle': chainTitle,
    });
    final updated = await getPrayer(prayerId);
    if (groupId != null && updated != null) {
      await _db.collection('groups').doc(groupId)
          .collection('prayers').doc(prayerId)
          .set(updated.toFirestore());
    }
    if (updated == null) throw StateError('Prayer not found after update');
    return updated;
  }

  Future<void> updateStatus(String prayerId, PrayerStatus newStatus) async {
    final now = DateTime.now();
    await _prayers.doc(prayerId).update({
      'status': newStatus.name,
      'statusHistory': FieldValue.arrayUnion([
        StatusHistoryEntry(status: newStatus, timestamp: now).toMap(),
      ]),
    });
  }

  // ── Delete ─────────────────────────────────────────────────────────────────
  Future<void> deletePrayer(String prayerId) async {
    await _prayers.doc(prayerId).delete();
  }

  // ── Calendar Reminder ──────────────────────────────────────────────────────
  Future<void> saveReminderEventId(String prayerId, String eventId) async {
    await _prayers.doc(prayerId).update({'reminderEventId': eventId});
  }
}
