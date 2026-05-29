# Android Device Testing Plan

## Purpose

This document defines the configuration and manual testing plan for Praylog on Android devices. It is intended for QA engineers and developers to verify the app's Android behavior, Firebase integration, notifications, and Android-specific flows.

---

## 1. Environment Setup

### 1.1 Prerequisites

- Flutter SDK `>= 3.19.0`
- Android SDK and platform tools
- Android Studio or VS Code with Flutter plugin
- Physical Android device or Android emulator
- Firebase project configured with Android app
- `flutterfire_cli` installed

### 1.2 Device / Emulator Configuration

Recommended test devices:

- Pixel 5 / Android 13
- Pixel 4a / Android 12
- Samsung Galaxy device or similar Android 12+ device

Emulator setup:

- Create an AVD with API level 31 or 33
- Enable Google Play services
- Enable network access
- Set device orientation as Portrait for consistent UI testing

### 1.3 Project Configuration

1. Install dependencies:

```bash
cd /home/olalekan/Documents/praylog
flutter pub get
```

2. Configure Firebase for Android:

- Run `flutterfire configure --project=<your-firebase-project-id>`
- Verify `lib/firebase_options.dart` is generated
- Confirm `android/app/google-services.json` is present

3. Confirm Android manifest settings:

- `android/app/src/main/AndroidManifest.xml` includes the intent-filter for magic email deep links
- `minSdkVersion` in `android/app/build.gradle` is at least `21`

4. Confirm build settings:

```bash
flutter clean
flutter pub get
flutter build apk
```

---

## 2. Recommended Android Build Modes

- `flutter run` — Development mode for interactive testing
- `flutter build apk --release` — Production build validation
- `flutter build appbundle` — Google Play bundle test if distributing through Play Store

---

## 3. Android-Specific Configuration Checklist

### 3.1 Firebase Auth

- Google Sign-In enabled in Firebase Console
- Apple Sign-In enabled only if Apple credentials are available
- Email link / passwordless authentication enabled
- App SHA-1 / SHA-256 fingerprints added to Firebase project if using Google sign-in

### 3.2 FCM and Notifications

- Firebase Cloud Messaging enabled
- Device is registered with FCM
- Notification permission allowed on Android 13+

### 3.3 Deep Links

- Confirm the configured domain is verified in Firebase Auth
- Verify `AndroidManifest.xml` declares correct `scheme` / `host` for magic link handling

### 3.4 Calendar Integration

- Confirm device has a calendar app installed
- Validate `add_2_calendar` works and opens the calendar event UI

---

## 4. Testing Plan

### 4.1 Smoke Tests

1. Install the app on the device or emulator.
2. Launch the app and wait for the initial splash/auth screen.
3. Sign in with a Google account.
4. Confirm the home screen appears with the user name and email.
5. Tap the My Prayers tab and verify the current prayer list renders.
6. Return to the home screen and confirm no crash occurred.

### 4.2 Authentication

#### Google sign-in
1. Open the app and tap the Google sign-in button.
2. Choose a Google account and complete the flow.
3. Confirm the app returns to the main screen signed in.
4. Verify profile email and display name are visible.

#### Apple sign-in (if supported)
1. Tap the Apple sign-in button.
2. Complete the Apple auth flow.
3. Confirm login success and user profile display.

#### Magic email link
1. Enter a valid email address in the magic link flow.
2. Open the received email on the device.
3. Tap the magic link and confirm the app restores session.
4. Verify the app is signed in.

#### Sign-out and re-login
1. Open Profile → Sign out.
2. Confirm the app returns to the auth screen.
3. Sign back in using Google or email link.
4. Verify the session is restored successfully.

### 4.3 Add Prayer Flow

#### Step-by-step add prayer
1. Tap the FAB to start a new prayer.
2. Step 1: enter prayer title, person name, optional note, optional location.
3. Tap Continue.
4. Step 2: select a tag, choose a category, enter custom category if needed.
5. Optionally select a group and enter an optional chain title.
6. Choose a duration and configure custom days if selected.
7. Tap Continue.
8. Step 3: select privacy (private/public) and review summary.
9. Tap Save Prayer.
10. Confirm the prayer appears in My Prayers with the correct values.

### 4.4 Edit Prayer

1. Open an existing prayer from My Prayers.
2. Tap Edit.
3. Update the title, note, category, and visibility.
4. Save the prayer.
5. Confirm the updated values display in the detail view and list.

### 4.5 Prayer Lifecycle

1. Create a new prayer and confirm it starts as `open`.
2. Open the prayer detail and tap "I Prayed This."
3. Enter a short comment and action, then submit.
4. Confirm the status updates to `ongoing` and the prayer log grows.
5. Tap Mark Answered, provide testimony text and visibility, then save.
6. Confirm the prayer now shows as `answered`.
7. Verify the prayer appears in the testimonies gallery if public.

### 4.6 Public Board

1. Open the Public Board tab.
2. Confirm public prayers are listed.
3. Tap Like on a prayer and verify the like count increases.
4. Tap Add to Prayer List for a board prayer.
5. Confirm the prayer is added to your prayers and the `prayedBy` count changes.
6. Return to the board and verify the action persists.

### 4.7 Prayer Groups

1. In Add Prayer, enter a new group name and tap Create Group.
2. Select the created group from the list.
3. Complete prayer creation and confirm group name appears in the summary.
4. Open the saved prayer and confirm it still shows the group.
5. If group board support exists, open the group board and verify the prayer appears there.

### 4.8 Prayer Chains

1. In Add Prayer, enter a chain title in Step 2.
2. Save the prayer and confirm the prayer detail shows the chain title.
3. Create a second prayer using the same chain title.
4. Open one of the chain prayers and verify the chain section lists related prayers.
5. Tap a related prayer in the chain section to navigate to its detail.

### 4.9 Notifications

1. Ensure notification permission is granted on the Android device.
2. Mark a prayer as answered and wait for the notification to arrive.
3. Tap the notification and confirm the app opens to the expected screen.
4. Confirm the notification content relates to the answered prayer.

### 4.10 Calendar Reminder

1. Open a prayer detail.
2. Tap the calendar reminder action.
3. Select a time and confirm the calendar event UI opens.
4. Confirm the event title and date appear correctly in the calendar app.

### 4.11 Edge Cases

1. Open Add Prayer and try to continue without entering required fields.
2. Confirm validation prevents progression on missing title or person name.
3. Create a prayer with a custom category and confirm it saves correctly.
4. Select a group, then remove it before saving, and confirm the prayer does not keep the group.
5. Toggle visibility between private and public and confirm the saved prayer reflects the choice.
6. Put the app into the background and return to confirm data has refreshed correctly.

---

## 5. Regression Scenarios

- Existing prayer list refresh after new prayer creation
- Prayer detail updates after marking answered
- Chain section loads related prayers for same chain
- Group selection persists when editing a prayer
- Public board actions remain functional after auth state changes
- Firebase permissions and Firestore reads/writes operate correctly on Android

---

## 6. Acceptance Criteria

- App launches successfully on physical Android device and emulator
- Authentication flows complete without errors
- Add / edit / delete prayer actions work end-to-end
- Group and chain metadata are captured and displayed correctly
- Notifications and calendar reminder behavior work on Android devices
- No crash or runtime failure in the Android build

---

## 7. Known Android Notes

- Android 12+ may require explicit notification permission prompt
- `add_2_calendar` may behave differently depending on the installed calendar app
- Deep link behavior depends on correct `intent-filter` and Firebase domain verification
- Google sign-in may require SHA fingerprints to be registered in Firebase

---

## 8. How to Run on Android Device

```bash
flutter run
```

For release validation:

```bash
flutter build apk --release
```

If testing via emulator:

```bash
flutter emulators --launch <emulator_id>
flutter run
```

If using a physical device:

```bash
flutter devices
flutter run --device-id <device_id>
```
