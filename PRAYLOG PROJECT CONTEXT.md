# PRAYLOG — AI PROJECT CONTEXT
> Feed this file to any AI session to continue building without losing context.
> Last updated: MVP complete, ready for V2 features.

---

## WHAT IS THIS
Mobile app (Flutter + Firebase) for logging prayer requests, tracking status lifecycle, and sharing answered-prayer testimonies with an optional public community board. Target users: Christians who want to track intercession and celebrate answered prayers.

---

## TECH STACK
- **Frontend**: Flutter 3.x — single codebase for iOS, Android, Web
- **Auth**: Firebase Auth — Google Sign-In, Apple Sign-In, Magic Email Link
- **Database**: Cloud Firestore — real-time streams
- **Push**: Firebase Cloud Messaging (FCM) + flutter_local_notifications
- **Background logic**: Firebase Cloud Functions (Node.js 18)
- **State**: Riverpod 2 (StateNotifier + StreamProvider pattern)
- **Navigation**: GoRouter with auth redirect guard + deep links
- **Calendar**: add_2_calendar package (Google Calendar / iCal)
- **Fonts**: Cormorant Garamond (headings/display) + DM Sans (body/UI)

---

## DESIGN SYSTEM
- **Background**: #0D0F1A (deep navy-black)
- **Surface**: #13162A / Card: #181C30 / Border: #252A42
- **Brand gold**: #C9A84C (primary CTA, accents) / Light: #E8C97A
- **Text**: #F5EDD8 (cream) / Dim: #B5A98A / Muted: #555A7A
- **Status colors**: Open=#3B5BDB, Ongoing=#E67700, Answered=#2F9E44
- **Tag colors**: personal=#748FFC, request=#E8C97A, general=#B5A98A
- **Typography pattern**: Cormorant for titles/display (italic for quotes), DM Sans for all UI labels/body
- **Card pattern**: dark card + 1px border + 2px gold gradient top accent
- **3-click rule enforced on all flows**

---

## DATA MODEL (Firestore)

### Collection: `prayers/{prayerId}`
```
id:             string (uuid)
userId:         string (owner uid)
title:          string
personName:     string (who is being prayed for)
note:           string (scripture, details)
tag:            enum  personal | request | general
category:       enum  intercession | supplication | petition | thanksgiving | custom
duration:       enum  oneTime | custom | push
customDays:     int?  (used when duration=custom)
visibility:     enum  private | public
status:         enum  open | ongoing | answered
location:       string
createdAt:      Timestamp
answeredAt:     Timestamp?
statusHistory:  [{status, timestamp}]     ← tracks time spent in each state
prayerLog:      [{date, comment, action}] ← each time user confirmed they prayed
testimony:      {text, visibility, shareToken}?
likedBy:        string[]  (userIds — public board)
prayedBy:       string[]  (userIds — public board)
subscribers:    string[]  (notified via FCM when answered)
reminderEventId: string?  (calendar event id)
```

### Collection: `users/{userId}`
```
uid, email, displayName, photoURL
prayerCount, answeredCount (incremented by Cloud Functions)
fcmToken (updated on login)
createdAt
```

---

## FILE MAP
```
lib/
├── main.dart                          Firebase init, FCM background handler, portrait lock
├── firebase_options.dart              TEMPLATE — replace with `flutterfire configure` output
├── models/
│   └── prayer_model.dart              Prayer, PrayerLogEntry, Testimony, StatusHistoryEntry + all enums
├── services/
│   ├── auth_service.dart              Google/Apple/MagicLink sign-in, _ensureUserProfile, signOut
│   ├── prayer_service.dart            Firestore CRUD: createPrayer, watchMyPrayers, watchPublicPrayers,
│   │                                  logPrayed, markAnswered, toggleLike, addToPrayerList
│   ├── calendar_service.dart          add_2_calendar wrapper — addPrayerReminder with recurrence logic
│   └── notification_service.dart      FCM init, local notifications, schedulePrayerReminder, getFcmToken
├── providers/
│   └── providers.dart                 authServiceProvider, prayerServiceProvider, authStateProvider,
│                                      currentUserProvider, myPrayersProvider, publicBoardProvider,
│                                      testimoniesProvider, prayerFilterProvider, filteredPrayersProvider,
│                                      prayerStatsProvider (PrayerStats), addPrayerProvider (AddPrayerNotifier)
├── theme/
│   └── app_theme.dart                 AppColors, AppText, AppTheme.dark, StatusExtension, TagExtension, CategoryExtension
├── widgets/
│   └── widgets.dart                   StatusPill, UserAvatar, PrayerCard, AppInput, ChipSelector,
│                                      SectionLabel, GoldCard, EmptyState, PrayerCardShimmer
├── screens/
│   ├── auth/auth_screen.dart          Google/Apple/MagicLink UI, email-sent confirmation state
│   ├── home/home_shell.dart           Bottom nav (4 tabs) + FAB, animated tab transitions, top app bar
│   ├── home/profile_screen.dart       Faith stats, progress bar, settings toggles, sign-out dialog
│   ├── prayers/prayers_screen.dart    My Prayers list, status filter chips, mini stats row
│   ├── prayers/add_prayer_screen.dart 3-step bottom sheet: [What+Who] → [Category+Duration] → [Privacy+Review]
│   ├── prayers/prayer_detail_screen.dart Full detail: header, stats, note card, timeline, prayer log,
│   │                                  "I Prayed This" form, "Mark Answered" + testimony form, calendar CTA
│   ├── board/board_screen.dart        Public board: stats strip, PrayerCard with like/pray actions
│   └── testimonies/testimonies_screen.dart Answered prayers gallery, testimony card, share button
└── utils/
    └── router.dart                    GoRouter: /auth, / (HomeShell), /prayer/:id (deep link loader)

functions/
├── index.js                           onPrayerAnswered (FCM multicast), dailyPushReminder (scheduled),
│                                      onPrayerCreated (increment prayerCount)
└── package.json                       Node 18, firebase-admin ^12, firebase-functions ^4

firestore.rules                        Owner CRUD, public read for public prayers, like/pray update restriction
firestore.indexes.json                 4 composite indexes: userId+createdAt, visibility+status+createdAt,
                                       status+answeredAt, duration+status
firebase.json                          Firestore, Functions, Hosting (build/web), Emulators config
.firebaserc                            Project alias — replace YOUR_FIREBASE_PROJECT_ID
```

---

## KEY PATTERNS & CONVENTIONS

### Provider pattern
```dart
// Services are plain Provider (no state)
final authServiceProvider = Provider<AuthService>((ref) => AuthService());

// Streams use StreamProvider — auto-rebuilds UI
final myPrayersProvider = StreamProvider<List<Prayer>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const Stream.empty();
  return ref.watch(prayerServiceProvider).watchMyPrayers(user.uid);
});

// Derived state uses Provider
final filteredPrayersProvider = Provider<List<Prayer>>((ref) { ... });

// Complex form state uses StateNotifier
final addPrayerProvider = StateNotifierProvider.autoDispose<AddPrayerNotifier, AddPrayerState>(...);
```

### Firestore stream pattern
All list screens use `.when(loading, error, data)` on StreamProvider — never FutureBuilder.

### Status lifecycle
open → (first prayerLog entry auto-advances to) → ongoing → (markAnswered) → answered
Each transition writes a StatusHistoryEntry so time-in-status can be calculated.

### Navigation
- Bottom-sheet modals (AddPrayerSheet.show) return Prayer? so caller can show toast
- Detail screens pushed via Navigator.push (not GoRouter) from list screens
- GoRouter handles auth redirect and deep links only

### Theming
- Never use hardcoded colors — always reference AppColors
- Never use hardcoded TextStyle — always reference AppText.cormorant() or AppText.dm()
- StatusExtension on String gives .statusColor and .statusBg
- CategoryExtension on String gives .categoryEmoji

---

## WHAT IS COMPLETE (MVP)
- [x] Auth: Google, Apple, Magic Email Link
- [x] Add Prayer: 3-step form (title/person/note → category/tag/duration → privacy)
- [x] Prayer durations: One-time, Custom days, PUSH (Pray Until Something Happens)
- [x] My Prayers list with Open/Ongoing/Answered filter chips
- [x] Prayer detail: stats, status timeline, prayer log
- [x] "I Prayed This" — logs entry with comment + impressed action
- [x] Mark as Answered — writes testimony + visibility + shareToken
- [x] Public Prayer Board — community can like and "add to prayer list"
- [x] Subscribers notified via FCM when prayer is answered
- [x] Testimonies gallery with share via share_plus
- [x] Calendar reminder via add_2_calendar (Google/iCal)
- [x] Profile screen: faith stats, progress bar, settings, sign-out
- [x] GoRouter with auth guard and /prayer/:id deep link
- [x] Firestore security rules + 4 composite indexes
- [x] Cloud Functions: answered notification, PUSH daily reminder, prayerCount increment

---

## WHAT IS NOT BUILT YET (V2 ROADMAP)

### High priority
- [ ] **Onboarding flow** — 3-screen intro after first sign-in (value prop, set reminder time, enable notifications)
- [ ] **Prayer reminder time picker** — saved per-user preference, used by Cloud Function scheduler
- [ ] **Edit prayer** — update title, note, category, visibility after creation
- [ ] **Delete prayer** — with confirmation dialog, soft-delete recommended
- [ ] **Search** — full-text search within My Prayers (Firestore doesn't support this natively → use Algolia or client-side filter)
- [ ] **Notification deep link wiring** — GoRouter navigatorKey in NotificationService._onNotificationTap

### Medium priority
- [ ] **Prayer groups** — invite friends, shared private board (new Firestore collection: groups/{groupId}/prayers)
- [ ] **Custom categories** — user-defined category beyond the 4 defaults
- [ ] **Prayer chains** — link related prayers together
- [ ] **Export prayers** — PDF or CSV download of full prayer history
- [ ] **Streak tracking** — consecutive days of confirmed prayer
- [ ] **Answered rate over time** — chart on Profile screen (use fl_chart package)

### Low priority / polish
- [ ] **Haptic feedback** — already using HapticFeedback.selectionClick on tab switch; add on mark-answered
- [ ] **Skeleton shimmer** — PrayerCardShimmer exists but needs shimmer package animation wired
- [ ] **Swipe to delete** — Dismissible wrapper on PrayerCard
- [ ] **Dark/light mode toggle** — AppTheme.light needs to be written; currently dark only
- [ ] **Web PWA** — firebase.json hosting config already present; `flutter build web` works

---

## SETUP SEQUENCE (for new developer)
1. `flutter pub get`
2. Create Firebase project at console.firebase.google.com
3. Enable Auth (Google, Apple, Email/passwordless), Firestore, FCM, Functions
4. `dart pub global activate flutterfire_cli && flutterfire configure --project=YOUR_ID`
   → Overwrites `lib/firebase_options.dart` with real values
5. Update `.firebaserc` with your project ID
6. Update magic link domain in `auth_service.dart` → `sendMagicLink()`
7. `firebase deploy --only firestore` (rules + indexes)
8. `cd functions && npm install && cd .. && firebase deploy --only functions`
9. `flutter run`

---

## KNOWN ISSUES / GOTCHAS
- `firebase_options.dart` is a placeholder template — app will crash until replaced via FlutterFire CLI
- Apple Sign-In requires Apple Developer account + "Sign In with Apple" capability in Xcode
- Magic link deep-link handling on Android requires intent-filter in AndroidManifest.xml (documented in README)
- Cloud Functions `dailyPushReminder` uses `every day 08:00` UTC — adjust timezone for target audience
- `add_2_calendar` opens the native calendar app — it cannot confirm whether user saved the event; always returns true on iOS
- Firestore `visibility` field uses string enum names (lowercase) — match exactly when querying
- `CalendarService` is in `lib/services/calendar_service.dart` (NOT notification_service.dart — they were previously conflated)