import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:medkerala/core/config/firebase_env_options.dart';
import 'package:medkerala/core/utils/app_logger.dart';

class FirebaseAuthOutcome {
  const FirebaseAuthOutcome({
    required this.user,
    required this.idToken,
    required this.upgradedInPlace,
    this.previousGuestUid,
  });

  final User user;
  final String idToken;
  final bool upgradedInPlace;
  final String? previousGuestUid;
}

class FirebaseAuthService {
  bool _googleInitialized = false;

  bool get isReady => !kIsWeb && Firebase.apps.isNotEmpty;

  FirebaseAuth? get _auth => isReady ? FirebaseAuth.instance : null;

  User? get currentUser => _auth?.currentUser;

  String? get currentUid => currentUser?.uid;

  bool get isAnonymous => currentUser?.isAnonymous ?? true;

  Stream<User?> authStateChanges() {
    final auth = _auth;
    if (auth == null) return const Stream<User?>.empty();
    return auth.authStateChanges();
  }

  /// Creates or resumes an anonymous Firebase Auth guest user on first launch
  /// so Cloud Firestore and FCM bindings are authenticated immediately.
  Future<User?> ensureAnonymousGuest() async {
    final auth = _auth;
    if (auth == null) return null;
    if (auth.currentUser != null) return auth.currentUser;
    try {
      final credential = await auth.signInAnonymously();
      return credential.user;
    } catch (err) {
      AppLogger.w('Anonymous Firebase sign-in failed', err);
      return null;
    }
  }

  Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized || kIsWeb) return;
    final serverClientId = FirebaseEnvOptions.googleServerClientId;
    final iosClientId = FirebaseEnvOptions.iosClientId;
    await GoogleSignIn.instance.initialize(
      clientId: iosClientId.isNotEmpty ? iosClientId : null,
      serverClientId: serverClientId.isNotEmpty ? serverClientId : null,
    );
    _googleInitialized = true;
  }

  /// Registers with Email & Password. When the current session is an anonymous
  /// guest user, upgrades that guest account in-place via `linkWithCredential`
  /// so its Firebase UID and history are preserved.
  Future<FirebaseAuthOutcome> registerWithEmailPassword({
    required String email,
    required String password,
    String? fullName,
    Future<void> Function()? onBeforeSwitchFromGuest,
  }) async {
    final auth = _auth;
    if (auth == null) {
      throw StateError('Firebase is not initialized on this device.');
    }
    final cleanEmail = email.trim();
    final current = auth.currentUser;
    final emailCredential = EmailAuthProvider.credential(
      email: cleanEmail,
      password: password,
    );

    UserCredential result;
    var upgradedInPlace = false;
    String? previousGuestUid;

    if (current != null && current.isAnonymous) {
      previousGuestUid = current.uid;
      try {
        result = await current.linkWithCredential(emailCredential);
        upgradedInPlace = true;
      } on FirebaseAuthException catch (e) {
        if (e.code == 'provider-already-linked' ||
            e.code == 'credential-already-in-use') {
          if (onBeforeSwitchFromGuest != null) {
            await onBeforeSwitchFromGuest();
          }
          result = await auth.signInWithEmailAndPassword(
            email: cleanEmail,
            password: password,
          );
        } else {
          rethrow;
        }
      }
    } else {
      result = await auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
    }

    final user = result.user;
    if (user == null) {
      throw StateError('Firebase user was null after registration.');
    }
    if (fullName != null && fullName.trim().isNotEmpty) {
      await user.updateDisplayName(fullName.trim());
    }
    final idToken = await user.getIdToken(true) ?? '';
    return FirebaseAuthOutcome(
      user: user,
      idToken: idToken,
      upgradedInPlace: upgradedInPlace,
      previousGuestUid: previousGuestUid,
    );
  }

  /// Signs into an existing Email & Password Firebase account.
  Future<FirebaseAuthOutcome> signInWithEmailPassword({
    required String email,
    required String password,
    Future<void> Function()? onBeforeSwitchFromGuest,
  }) async {
    final auth = _auth;
    if (auth == null) {
      throw StateError('Firebase is not initialized on this device.');
    }
    final current = auth.currentUser;
    final previousGuestUid =
        (current != null && current.isAnonymous) ? current.uid : null;
    if (previousGuestUid != null && onBeforeSwitchFromGuest != null) {
      await onBeforeSwitchFromGuest();
    }
    final result = await auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = result.user;
    if (user == null) {
      throw StateError('Firebase user was null after sign-in.');
    }
    final idToken = await user.getIdToken(true) ?? '';
    return FirebaseAuthOutcome(
      user: user,
      idToken: idToken,
      upgradedInPlace: false,
      previousGuestUid: previousGuestUid,
    );
  }

  /// Signs in with Google on Android / iOS (`google_sign_in` 7.x+ API).
  /// Upgrades an anonymous guest in-place via `linkWithCredential` whenever
  /// possible, falling back cleanly to `signInWithCredential` if the Google
  /// account already exists in Firebase.
  Future<FirebaseAuthOutcome> signInWithGoogle({
    Future<void> Function()? onBeforeSwitchFromGuest,
  }) async {
    final auth = _auth;
    if (auth == null || kIsWeb) {
      throw StateError('Google Sign-In is only available on mobile builds.');
    }
    await _ensureGoogleInitialized();
    final googleUser = await GoogleSignIn.instance.authenticate();
    final googleAuth = googleUser.authentication;
    final idTokenFromGoogle = googleAuth.idToken;
    if (idTokenFromGoogle == null || idTokenFromGoogle.isEmpty) {
      throw StateError('Google Sign-In did not return an ID token.');
    }

    final credential = GoogleAuthProvider.credential(
      idToken: idTokenFromGoogle,
    );

    final current = auth.currentUser;
    UserCredential result;
    var upgradedInPlace = false;
    String? previousGuestUid;

    if (current != null && current.isAnonymous) {
      previousGuestUid = current.uid;
      try {
        result = await current.linkWithCredential(credential);
        upgradedInPlace = true;
      } on FirebaseAuthException catch (e) {
        if (e.code == 'credential-already-in-use' ||
            e.code == 'email-already-in-use' ||
            e.code == 'provider-already-linked') {
          if (onBeforeSwitchFromGuest != null) {
            await onBeforeSwitchFromGuest();
          }
          result = await auth.signInWithCredential(credential);
        } else {
          rethrow;
        }
      }
    } else {
      result = await auth.signInWithCredential(credential);
    }

    final user = result.user;
    if (user == null) {
      throw StateError('Firebase user was null after Google Sign-In.');
    }
    final firebaseIdToken = await user.getIdToken(true) ?? '';
    return FirebaseAuthOutcome(
      user: user,
      idToken: firebaseIdToken,
      upgradedInPlace: upgradedInPlace,
      previousGuestUid: previousGuestUid,
    );
  }

  Future<void> sendPasswordResetEmail(String email) async {
    final auth = _auth;
    if (auth == null) return;
    await auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> signOut() async {
    if (!kIsWeb && _googleInitialized) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
    final auth = _auth;
    if (auth != null) {
      try {
        await auth.signOut();
      } catch (err) {
        AppLogger.w('Firebase signOut error', err);
      }
    }
  }
}

final firebaseAuthServiceProvider = Provider<FirebaseAuthService>((ref) {
  return FirebaseAuthService();
});
