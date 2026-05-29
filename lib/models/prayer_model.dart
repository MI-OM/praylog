import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

// ─── Enums ────────────────────────────────────────────────────────────────────
enum PrayerTag { personal, request, general }
enum PrayerCategory { intercession, supplication, petition, thanksgiving, custom }
enum PrayerDuration { oneTime, custom, push }
enum PrayerStatus { open, ongoing, answered }
enum Visibility { private, public }

// ─── Status History Entry ─────────────────────────────────────────────────────
class StatusHistoryEntry extends Equatable {
  final PrayerStatus status;
  final DateTime timestamp;

  const StatusHistoryEntry({required this.status, required this.timestamp});

  factory StatusHistoryEntry.fromMap(Map<String, dynamic> map) => StatusHistoryEntry(
    status: PrayerStatus.values.firstWhere((e) => e.name == map['status'], orElse: () => PrayerStatus.open),
    timestamp: (map['timestamp'] as Timestamp).toDate(),
  );

  Map<String, dynamic> toMap() => {
    'status': status.name,
    'timestamp': Timestamp.fromDate(timestamp),
  };

  @override
  List<Object?> get props => [status, timestamp];
}

// ─── Confirmed Prayer Entry ───────────────────────────────────────────────────
class PrayerLogEntry extends Equatable {
  final DateTime date;
  final String comment;
  final String action; // Impressed action on heart

  const PrayerLogEntry({
    required this.date,
    this.comment = '',
    this.action = '',
  });

  factory PrayerLogEntry.fromMap(Map<String, dynamic> map) => PrayerLogEntry(
    date: (map['date'] as Timestamp).toDate(),
    comment: map['comment'] ?? '',
    action: map['action'] ?? '',
  );

  Map<String, dynamic> toMap() => {
    'date': Timestamp.fromDate(date),
    'comment': comment,
    'action': action,
  };

  @override
  List<Object?> get props => [date, comment, action];
}

// ─── Testimony ────────────────────────────────────────────────────────────────
class Testimony extends Equatable {
  final String text;
  final Visibility visibility;
  final String? shareToken;

  const Testimony({
    required this.text,
    required this.visibility,
    this.shareToken,
  });

  factory Testimony.fromMap(Map<String, dynamic> map) => Testimony(
    text: map['text'] ?? '',
    visibility: Visibility.values.firstWhere(
      (e) => e.name == map['visibility'], orElse: () => Visibility.private),
    shareToken: map['shareToken'],
  );

  Map<String, dynamic> toMap() => {
    'text': text,
    'visibility': visibility.name,
    'shareToken': shareToken,
  };

  @override
  List<Object?> get props => [text, visibility, shareToken];
}

// ─── Prayer Model ─────────────────────────────────────────────────────────────
class Prayer extends Equatable {
  final String id;
  final String userId;
  final String title;
  final String personName;
  final String note;
  final PrayerTag tag;
  final PrayerCategory category;
  final String? customCategory;
  final PrayerDuration duration;
  final int? customDays;        // used when duration == custom
  final Visibility visibility;
  final PrayerStatus status;
  final String location;
  final String? groupId;
  final String? chainId;
  final String? chainTitle;
  final DateTime createdAt;
  final DateTime? answeredAt;
  final List<StatusHistoryEntry> statusHistory;
  final List<PrayerLogEntry> prayerLog;
  final Testimony? testimony;
  final List<String> likedBy;
  final List<String> prayedBy;
  final List<String> subscribers; // notified when answered
  final String? reminderEventId;  // calendar event id

  const Prayer({
    required this.id,
    required this.userId,
    required this.title,
    required this.personName,
    this.note = '',
    this.tag = PrayerTag.personal,
    this.category = PrayerCategory.intercession,
    this.customCategory,
    this.duration = PrayerDuration.oneTime,
    this.customDays,
    this.visibility = Visibility.private,
    this.status = PrayerStatus.open,
    this.location = '',
    this.groupId,
    this.chainId,
    this.chainTitle,
    required this.createdAt,
    this.answeredAt,
    this.statusHistory = const [],
    this.prayerLog = const [],
    this.testimony,
    this.likedBy = const [],
    this.prayedBy = const [],
    this.subscribers = const [],
    this.reminderEventId,
  });

  // ── Derived ────────────────────────────────────────────────────────────────
  int get daysActive {
    final end = answeredAt ?? DateTime.now();
    return end.difference(createdAt).inDays;
  }

  int get timesConfirmedPrayed => prayerLog.length;

  bool get isPush => duration == PrayerDuration.push;

  String get durationLabel => switch (duration) {
    PrayerDuration.oneTime => 'One-time',
    PrayerDuration.custom  => '${customDays ?? 7}d',
    PrayerDuration.push    => 'PUSH 🔥',
  };

  Duration timeInStatus(PrayerStatus s) {
    final entries = statusHistory.where((e) => e.status == s).toList();
    if (entries.isEmpty) return Duration.zero;
    Duration total = Duration.zero;
    for (final entry in entries) {
      final idx = statusHistory.indexOf(entry);
      final nextEntry = idx + 1 < statusHistory.length ? statusHistory[idx + 1] : null;
      final end = nextEntry?.timestamp ?? DateTime.now();
      total += end.difference(entry.timestamp);
    }
    return total;
  }

  // ── Serialization ──────────────────────────────────────────────────────────
  factory Prayer.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Prayer(
      id: doc.id,
      userId: data['userId'] ?? '',
      title: data['title'] ?? '',
      personName: data['personName'] ?? '',
      note: data['note'] ?? '',
      tag: PrayerTag.values.firstWhere(
        (e) => e.name == data['tag'], orElse: () => PrayerTag.personal),
      category: PrayerCategory.values.firstWhere(
        (e) => e.name == data['category'], orElse: () => PrayerCategory.intercession),
      duration: PrayerDuration.values.firstWhere(
        (e) => e.name == data['duration'], orElse: () => PrayerDuration.oneTime),
      customDays: data['customDays'],
      visibility: Visibility.values.firstWhere(
        (e) => e.name == data['visibility'], orElse: () => Visibility.private),
      status: PrayerStatus.values.firstWhere(
        (e) => e.name == data['status'], orElse: () => PrayerStatus.open),
      location: data['location'] ?? '',
      groupId: data['groupId'] as String?,
      chainId: data['chainId'] as String?,
      chainTitle: data['chainTitle'] as String?,
      customCategory: data['customCategory'] as String?,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      answeredAt: data['answeredAt'] != null
          ? (data['answeredAt'] as Timestamp).toDate() : null,
      statusHistory: (data['statusHistory'] as List<dynamic>? ?? [])
          .map((e) => StatusHistoryEntry.fromMap(e as Map<String, dynamic>)).toList(),
      prayerLog: (data['prayerLog'] as List<dynamic>? ?? [])
          .map((e) => PrayerLogEntry.fromMap(e as Map<String, dynamic>)).toList(),
      testimony: data['testimony'] != null
          ? Testimony.fromMap(data['testimony'] as Map<String, dynamic>) : null,
      likedBy: List<String>.from(data['likedBy'] ?? []),
      prayedBy: List<String>.from(data['prayedBy'] ?? []),
      subscribers: List<String>.from(data['subscribers'] ?? []),
      reminderEventId: data['reminderEventId'],
    );
  }

  Map<String, dynamic> toFirestore() => {
    'userId': userId,
    'title': title,
    'personName': personName,
    'note': note,
    'tag': tag.name,
    'category': category.name,
    'customCategory': customCategory,
    'duration': duration.name,
    'customDays': customDays,
    'visibility': visibility.name,
    'status': status.name,
    'location': location,
    'groupId': groupId,
    'chainId': chainId,
    'chainTitle': chainTitle,
    'createdAt': Timestamp.fromDate(createdAt),
    'answeredAt': answeredAt != null ? Timestamp.fromDate(answeredAt!) : null,
    'statusHistory': statusHistory.map((e) => e.toMap()).toList(),
    'prayerLog': prayerLog.map((e) => e.toMap()).toList(),
    'testimony': testimony?.toMap(),
    'likedBy': likedBy,
    'prayedBy': prayedBy,
    'subscribers': subscribers,
    'reminderEventId': reminderEventId,
  };

  Prayer copyWith({
    String? id, String? userId, String? title, String? personName,
    String? note, PrayerTag? tag, PrayerCategory? category,
    String? customCategory, String? groupId, String? chainId, String? chainTitle,
    PrayerDuration? duration, int? customDays, Visibility? visibility,
    PrayerStatus? status, String? location, DateTime? createdAt,
    DateTime? answeredAt, List<StatusHistoryEntry>? statusHistory,
    List<PrayerLogEntry>? prayerLog, Testimony? testimony,
    List<String>? likedBy, List<String>? prayedBy,
    List<String>? subscribers, String? reminderEventId,
  }) => Prayer(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    title: title ?? this.title,
    personName: personName ?? this.personName,
    note: note ?? this.note,
    tag: tag ?? this.tag,
    category: category ?? this.category,
    customCategory: customCategory ?? this.customCategory,
    groupId: groupId ?? this.groupId,
    chainId: chainId ?? this.chainId,
    chainTitle: chainTitle ?? this.chainTitle,
    duration: duration ?? this.duration,
    customDays: customDays ?? this.customDays,
    visibility: visibility ?? this.visibility,
    status: status ?? this.status,
    location: location ?? this.location,
    createdAt: createdAt ?? this.createdAt,
    answeredAt: answeredAt ?? this.answeredAt,
    statusHistory: statusHistory ?? this.statusHistory,
    prayerLog: prayerLog ?? this.prayerLog,
    testimony: testimony ?? this.testimony,
    likedBy: likedBy ?? this.likedBy,
    prayedBy: prayedBy ?? this.prayedBy,
    subscribers: subscribers ?? this.subscribers,
    reminderEventId: reminderEventId ?? this.reminderEventId,
  );

  @override
  List<Object?> get props => [id, userId, title, status, customCategory, groupId, chainId, chainTitle, updatedAt];
  DateTime get updatedAt => statusHistory.isNotEmpty
      ? statusHistory.last.timestamp : createdAt;
}
