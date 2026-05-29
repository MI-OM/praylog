import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/auth_service.dart';
import '../services/prayer_service.dart';
import '../services/group_service.dart';
import '../models/prayer_model.dart';
import '../models/group_model.dart';

class UserProfile {
  final bool hasOnboarded;
  final int reminderHour;
  final int reminderMinute;

  const UserProfile({required this.hasOnboarded, required this.reminderHour, required this.reminderMinute});
}

// ─── Services ─────────────────────────────────────────────────────────────────
final authServiceProvider = Provider<AuthService>((ref) => AuthService());
final prayerServiceProvider = Provider<PrayerService>((ref) => PrayerService());
final groupServiceProvider = Provider<GroupService>((ref) => GroupService());

// ─── Auth ─────────────────────────────────────────────────────────────────────
final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authServiceProvider).authStateChanges;
});

final currentUserProvider = Provider<User?>((ref) {
  return ref.watch(authStateProvider).valueOrNull;
});

final currentUserProfileProvider = StreamProvider<UserProfile?>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const Stream.empty();

  return FirebaseFirestore.instance
      .collection('users')
      .doc(user.uid)
      .snapshots()
      .map((snapshot) {
        if (!snapshot.exists) return null;
        final data = snapshot.data() ?? {};
        return UserProfile(
          hasOnboarded: data['hasOnboarded'] as bool? ?? false,
          reminderHour: data['reminderHour'] as int? ?? 8,
          reminderMinute: data['reminderMinute'] as int? ?? 0,
        );
      });
});

// ─── Prayer Streams ───────────────────────────────────────────────────────────
final myPrayersProvider = StreamProvider<List<Prayer>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const Stream.empty();
  return ref.watch(prayerServiceProvider).watchMyPrayers(user.uid);
});

final publicBoardProvider = StreamProvider<List<Prayer>>((ref) {
  return ref.watch(prayerServiceProvider).watchPublicPrayers();
});

final selectedGroupIdProvider = StateProvider<String?>((_) => null);

final myGroupsProvider = StreamProvider<List<Group>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const Stream.empty();
  return ref.watch(groupServiceProvider).watchMyGroups(user.uid);
});

final groupBoardProvider = StreamProvider.family<List<Prayer>, String>((ref, groupId) {
  return ref.watch(groupServiceProvider).watchGroupPrayers(groupId);
});

final chainPrayersProvider = StreamProvider.family<List<Prayer>, String>((ref, chainId) {
  return ref.watch(prayerServiceProvider).watchChainPrayers(chainId);
});

final testimoniesProvider = StreamProvider<List<Prayer>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const Stream.empty();
  return ref.watch(prayerServiceProvider).watchTestimonies(user.uid);
});

// ─── Filtered Prayers ─────────────────────────────────────────────────────────
enum PrayerFilter { all, open, ongoing, answered }

final prayerFilterProvider = StateProvider<PrayerFilter>((_) => PrayerFilter.all);
final prayerSearchQueryProvider = StateProvider<String>((_) => '');

final filteredPrayersProvider = Provider<List<Prayer>>((ref) {
  final filter = ref.watch(prayerFilterProvider);
  final query = ref.watch(prayerSearchQueryProvider).toLowerCase();
  final prayers = ref.watch(myPrayersProvider).valueOrNull ?? [];

  final filtered = switch (filter) {
    PrayerFilter.all      => prayers,
    PrayerFilter.open     => prayers.where((p) => p.status == PrayerStatus.open).toList(),
    PrayerFilter.ongoing  => prayers.where((p) => p.status == PrayerStatus.ongoing).toList(),
    PrayerFilter.answered => prayers.where((p) => p.status == PrayerStatus.answered).toList(),
  };

  if (query.isEmpty) return filtered;
  return filtered.where((p) {
    final text = '${p.title} ${p.personName} ${p.note}'.toLowerCase();
    return text.contains(query);
  }).toList();
});

// ─── Stats Provider ───────────────────────────────────────────────────────────
final prayerStatsProvider = Provider<PrayerStats>((ref) {
  final prayers = ref.watch(myPrayersProvider).valueOrNull ?? [];
  final uniquePrayDates = <DateTime>{};
  for (final prayer in prayers) {
    for (final entry in prayer.prayerLog) {
      final date = DateTime(entry.date.year, entry.date.month, entry.date.day);
      uniquePrayDates.add(date);
    }
  }

  var streak = 0;
  var cursor = DateTime.now();
  cursor = DateTime(cursor.year, cursor.month, cursor.day);
  while (uniquePrayDates.contains(cursor)) {
    streak += 1;
    cursor = cursor.subtract(const Duration(days: 1));
  }

  return PrayerStats(
    total: prayers.length,
    open: prayers.where((p) => p.status == PrayerStatus.open).length,
    ongoing: prayers.where((p) => p.status == PrayerStatus.ongoing).length,
    answered: prayers.where((p) => p.status == PrayerStatus.answered).length,
    totalPrayedCount: prayers.fold(0, (sum, p) => sum + p.prayerLog.length),
    streak: streak,
  );
});

class PrayerStats {
  final int total, open, ongoing, answered, totalPrayedCount, streak;
  const PrayerStats({
    required this.total, required this.open, required this.ongoing,
    required this.answered, required this.totalPrayedCount, required this.streak,
  });
  double get answeredRate => total == 0 ? 0 : answered / total;
}

class AnsweredDay {
  final DateTime date;
  final int answered;
  final int total;
  const AnsweredDay({required this.date, required this.answered, required this.total});

  double get answeredRate => total == 0 ? 0 : answered / total;
}

final answeredHistoryProvider = Provider<List<AnsweredDay>>((ref) {
  final prayers = ref.watch(myPrayersProvider).valueOrNull ?? [];
  final now = DateTime.now();
  final days = List.generate(7, (index) {
    final dt = DateTime(now.year, now.month, now.day).subtract(Duration(days: 6 - index));
    return dt;
  });

  return days.map((day) {
    final dayPrayers = prayers.where((p) {
      final created = p.createdAt;
      return created.year == day.year && created.month == day.month && created.day == day.day;
    }).toList();
    final answered = dayPrayers.where((p) => p.status == PrayerStatus.answered).length;
    return AnsweredDay(date: day, answered: answered, total: dayPrayers.length);
  }).toList();
});

// ─── Add Prayer State ─────────────────────────────────────────────────────────
class AddPrayerState {
  final String title, personName, note, location;
  final PrayerTag tag;
  final PrayerCategory category;
  final String customCategory;
  final String? groupId;
  final String groupName;
  final String? chainId;
  final String chainTitle;
  final PrayerDuration duration;
  final int customDays;
  final Visibility visibility;
  final bool isLoading;
  final String? error;

  const AddPrayerState({
    this.title = '', this.personName = '', this.note = '', this.location = '',
    this.tag = PrayerTag.personal, this.category = PrayerCategory.intercession,
    this.customCategory = '', this.groupId = null, this.groupName = '',
    this.chainId = null, this.chainTitle = '',
    this.duration = PrayerDuration.oneTime, this.customDays = 7,
    this.visibility = Visibility.private, this.isLoading = false, this.error,
  });

  AddPrayerState copyWith({
    String? title, String? personName, String? note, String? location,
    PrayerTag? tag, PrayerCategory? category, String? customCategory, String? groupId,
    String? groupName, String? chainId, String? chainTitle,
    PrayerDuration? duration, int? customDays,
    Visibility? visibility, bool? isLoading, String? error,
  }) => AddPrayerState(
    title: title ?? this.title,
    personName: personName ?? this.personName,
    note: note ?? this.note,
    location: location ?? this.location,
    tag: tag ?? this.tag,
    category: category ?? this.category,
    customCategory: customCategory ?? this.customCategory,
    groupId: groupId ?? this.groupId,
    groupName: groupName ?? this.groupName,
    chainId: chainId ?? this.chainId,
    chainTitle: chainTitle ?? this.chainTitle,
    duration: duration ?? this.duration,
    customDays: customDays ?? this.customDays,
    visibility: visibility ?? this.visibility,
    isLoading: isLoading ?? this.isLoading,
    error: error,
  );

  bool get isValid => title.trim().isNotEmpty && personName.trim().isNotEmpty;
}

class AddPrayerNotifier extends StateNotifier<AddPrayerState> {
  AddPrayerNotifier(this._prayerService, this._userId)
      : super(const AddPrayerState());

  final PrayerService _prayerService;
  final String _userId;

  void updateState(AddPrayerState Function(AddPrayerState) updater) {
    state = updater(state);
  }

  Future<Prayer?> save() async {
    if (!state.isValid) return null;
    state = state.copyWith(isLoading: true);
    try {
      final prayer = await _prayerService.createPrayer(
        userId: _userId,
        title: state.title,
        personName: state.personName,
        note: state.note,
        tag: state.tag,
        category: state.category,
        customCategory: state.customCategory,
        duration: state.duration,
        customDays: state.customDays,
        visibility: state.visibility,
        location: state.location,
        groupId: state.groupId,
        chainId: state.chainId,
        chainTitle: state.chainTitle.isNotEmpty ? state.chainTitle : null,
      );
      state = const AddPrayerState(); // reset
      return prayer;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return null;
    }
  }

  Future<Prayer?> updatePrayer(String prayerId) async {
    if (!state.isValid) return null;
    state = state.copyWith(isLoading: true);
    try {
      final prayer = await _prayerService.updatePrayer(
        prayerId: prayerId,
        title: state.title,
        personName: state.personName,
        note: state.note,
        tag: state.tag,
        category: state.category,
        customCategory: state.customCategory,
        duration: state.duration,
        customDays: state.customDays,
        visibility: state.visibility,
        location: state.location,
        groupId: state.groupId,
        chainId: state.chainId,
        chainTitle: state.chainTitle.isNotEmpty ? state.chainTitle : null,
      );
      state = const AddPrayerState();
      return prayer;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return null;
    }
  }
}

final addPrayerProvider = StateNotifierProvider.autoDispose<AddPrayerNotifier, AddPrayerState>((ref) {
  final user = ref.watch(currentUserProvider);
  final service = ref.watch(prayerServiceProvider);
  return AddPrayerNotifier(service, user?.uid ?? '');
});
