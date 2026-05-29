import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  // ── Stream ─────────────────────────────────────────────────────────────────
  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  // ── Google Sign-In ─────────────────────────────────────────────────────────
  Future<UserCredential?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null; // user cancelled

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      final result = await _auth.signInWithCredential(credential);
      await _ensureUserProfile(result.user!);
      return result;
    } catch (e) {
      throw AuthException('Google sign-in failed: $e');
    }
  }

  // ── Apple Sign-In ──────────────────────────────────────────────────────────
  Future<UserCredential?> signInWithApple() async {
    try {
      final appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [AppleIDAuthorizationScopes.email, AppleIDAuthorizationScopes.fullName],
      );
      final oauthCredential = OAuthProvider('apple.com').credential(
        idToken: appleCredential.identityToken,
        accessToken: appleCredential.authorizationCode,
      );
      final result = await _auth.signInWithCredential(oauthCredential);
      await _ensureUserProfile(result.user!);
      return result;
    } catch (e) {
      throw AuthException('Apple sign-in failed: $e');
    }
  }

  // ── Magic Email Link ───────────────────────────────────────────────────────
  Future<void> sendMagicLink(String email) async {
    final actionCodeSettings = ActionCodeSettings(
      url: 'https://praylog.app/auth',  // Update with your domain
      handleCodeInApp: true,
      iOSBundleId: 'com.praylog.app',
      androidPackageName: 'com.praylog.app',
      androidInstallApp: true,
      androidMinimumVersion: '12',
    );
    await _auth.sendSignInLinkToEmail(
      email: email,
      actionCodeSettings: actionCodeSettings,
    );
  }

  Future<UserCredential?> signInWithEmailLink(String email, String emailLink) async {
    if (!_auth.isSignInWithEmailLink(emailLink)) return null;
    final result = await _auth.signInWithEmailLink(email: email, emailLink: emailLink);
    await _ensureUserProfile(result.user!);
    return result;
  }

  // ── Sign Out ───────────────────────────────────────────────────────────────
  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }

  // ── User Profile ───────────────────────────────────────────────────────────
  Future<void> _ensureUserProfile(User user) async {
    final ref = _db.collection('users').doc(user.uid);
    final doc = await ref.get();
    if (!doc.exists) {
      await ref.set({
        'uid': user.uid,
        'email': user.email,
        'displayName': user.displayName ?? 'Prayer Warrior',
        'photoURL': user.photoURL,
        'createdAt': FieldValue.serverTimestamp(),
        'prayerCount': 0,
        'answeredCount': 0,
        'fcmToken': null,
        'hasOnboarded': false,
        'notificationsEnabled': true,
        'reminderHour': 8,
        'reminderMinute': 0,
      });
    }
  }

  Future<void> completeOnboarding({
    required String uid,
    required int reminderHour,
    required int reminderMinute,
    required bool notificationsEnabled,
  }) async {
    await _db.collection('users').doc(uid).update({
      'hasOnboarded': true,
      'reminderHour': reminderHour,
      'reminderMinute': reminderMinute,
      'notificationsEnabled': notificationsEnabled,
    });
  }

  Future<void> updateFcmToken(String token) async {
    final uid = currentUser?.uid;
    if (uid == null) return;
    await _db.collection('users').doc(uid).update({'fcmToken': token});
  }
}

class AuthException implements Exception {
  final String message;
  AuthException(this.message);
  @override String toString() => message;
}
