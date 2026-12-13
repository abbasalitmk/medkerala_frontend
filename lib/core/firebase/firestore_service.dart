import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medkerala/core/firebase/firebase_auth_service.dart';
import 'package:medkerala/core/utils/app_logger.dart';

class FirestoreNotificationItem {
  const FirestoreNotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.priority,
    required this.isRead,
    required this.data,
    this.createdAt,
  });

  final String id;
  final String title;
  final String body;
  final String type;
  final String priority;
  final bool isRead;
  final Map<String, dynamic> data;
  final DateTime? createdAt;

  factory FirestoreNotificationItem.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final map = doc.data() ?? const <String, dynamic>{};
    final rawCreated = map['createdAt'];
    DateTime? createdAt;
    if (rawCreated is Timestamp) {
      createdAt = rawCreated.toDate();
    } else if (rawCreated is String) {
      createdAt = DateTime.tryParse(rawCreated);
    }
    final rawData = map['data'];
    return FirestoreNotificationItem(
      id: doc.id,
      title: (map['title'] ?? 'Med Kerala').toString(),
      body: (map['body'] ?? '').toString(),
      type: (map['type'] ?? 'general').toString(),
      priority: (map['priority'] ?? 'normal').toString(),
      isRead: map['isRead'] == true,
      data: rawData is Map<String, dynamic>
          ? rawData
          : const <String, dynamic>{},
      createdAt: createdAt,
    );
  }
}

/// Manages Cloud Firestore documents for:
/// - `users/{uid}` (guest profiles, upgraded real user profiles, FCM tokens, location)
/// - `devices/{deviceId}` (device-to-user binding & active FCM token)
/// - `users/{uid}/notifications/{notificationId}` (realtime push/in-app feed)
/// - `sos_live/{sosId}` (realtime SOS tracking mirror)
///
/// Every write conforms strictly to `firestore.rules` deployed on `medkerala-d7b4d`.
class FirestoreService {
  bool get isReady => !kIsWeb && Firebase.apps.isNotEmpty;

  FirebaseFirestore? get _db => isReady ? FirebaseFirestore.instance : null;

  CollectionReference<Map<String, dynamic>>? get _users =>
      _db?.collection('users');

  CollectionReference<Map<String, dynamic>>? get _devices =>
      _db?.collection('devices');

  CollectionReference<Map<String, dynamic>>? get _sosLive =>
      _db?.collection('sos_live');

  /// Creates or updates a guest user document in `users/{uid}` and its
  /// paired `devices/{deviceId}` record with the current FCM token & location.
  Future<void> upsertGuestUser({
    required String uid,
    required String deviceId,
    required String platform,
    String? fcmToken,
    String? deviceModel,
    String? preferredLanguage,
    double? lat,
    double? lng,
    String? address,
  }) async {
    final users = _users;
    if (users == null) return;
    try {
      final docRef = users.doc(uid);
      final snap = await docRef.get();
      final locationMap = (lat != null && lng != null)
          ? <String, dynamic>{
              'lat': lat,
              'lng': lng,
              if (address != null && address.isNotEmpty)
                'address': _truncate(address, 300),
              'updatedAt': FieldValue.serverTimestamp(),
            }
          : null;
      final cleanToken = (fcmToken ?? '').trim();
      final lang = (preferredLanguage == 'ml') ? 'ml' : 'en';

      if (!snap.exists) {
        await docRef.set(<String, dynamic>{
          'uid': uid,
          'deviceId': _truncate(deviceId, 128),
          'isGuest': true,
          'role': 'citizen',
          'fullName': 'Guest',
          'preferredLanguage': lang,
          if (cleanToken.isNotEmpty)
            'fcmTokens': <String>[_truncate(cleanToken, 512)],
          if (locationMap != null) 'lastLocation': locationMap,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        final update = <String, dynamic>{
          'deviceId': _truncate(deviceId, 128),
          'preferredLanguage': lang,
          'updatedAt': FieldValue.serverTimestamp(),
          if (cleanToken.isNotEmpty)
            'fcmTokens': FieldValue.arrayUnion(<String>[
              _truncate(cleanToken, 512),
            ]),
          if (locationMap != null) 'lastLocation': locationMap,
        };
        await docRef.update(update);
      }

      await upsertDeviceDoc(
        uid: uid,
        deviceId: deviceId,
        platform: platform,
        fcmToken: cleanToken.isNotEmpty ? cleanToken : null,
        deviceModel: deviceModel,
        lat: lat,
        lng: lng,
        address: address,
      );
    } catch (err) {
      AppLogger.w('Firestore upsertGuestUser skipped', err);
    }
  }

  /// Upgrades a guest user document (or upserts an existing real user) with
  /// verified profile fields, setting `isGuest: false`, `upgradedAt`, and
  /// preserving/binding the device ID and FCM token.
  Future<void> upgradeGuestToRealUser({
    required String uid,
    required String deviceId,
    required String platform,
    String? fullName,
    String? email,
    String? phone,
    String? photoUrl,
    String? districtCode,
    String? districtName,
    String? preferredLanguage,
    String? fcmToken,
    String? deviceModel,
    double? lat,
    double? lng,
    String? address,
  }) async {
    final users = _users;
    if (users == null) return;
    try {
      final docRef = users.doc(uid);
      final snap = await docRef.get();
      final cleanToken = (fcmToken ?? '').trim();
      final cleanEmail = (email ?? '').trim();
      final cleanPhone = (phone ?? '').trim();
      final cleanPhoto = (photoUrl ?? '').trim();
      final cleanName = (fullName ?? '').trim();
      final lang = (preferredLanguage == 'ml') ? 'ml' : 'en';
      final locationMap = (lat != null && lng != null)
          ? <String, dynamic>{
              'lat': lat,
              'lng': lng,
              if (address != null && address.isNotEmpty)
                'address': _truncate(address, 300),
              'updatedAt': FieldValue.serverTimestamp(),
            }
          : null;

      if (!snap.exists) {
        await docRef.set(<String, dynamic>{
          'uid': uid,
          'deviceId': _truncate(deviceId, 128),
          'isGuest': false,
          'role': 'citizen',
          if (cleanName.isNotEmpty) 'fullName': _truncate(cleanName, 120),
          if (cleanEmail.isNotEmpty) 'email': _truncate(cleanEmail, 254),
          if (cleanPhone.isNotEmpty) 'phone': _truncate(cleanPhone, 20),
          if (cleanPhoto.startsWith('http://') ||
              cleanPhoto.startsWith('https://'))
            'photoUrl': _truncate(cleanPhoto, 500),
          if (districtCode != null && districtCode.isNotEmpty)
            'districtCode': _truncate(districtCode, 10),
          if (districtName != null && districtName.isNotEmpty)
            'districtName': _truncate(districtName, 80),
          'preferredLanguage': lang,
          if (cleanToken.isNotEmpty)
            'fcmTokens': <String>[_truncate(cleanToken, 512)],
          if (locationMap != null) 'lastLocation': locationMap,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'upgradedAt': FieldValue.serverTimestamp(),
        });
      } else {
        final existing = snap.data() ?? const <String, dynamic>{};
        final update = <String, dynamic>{
          'deviceId': _truncate(deviceId, 128),
          'isGuest': false,
          'preferredLanguage': lang,
          'updatedAt': FieldValue.serverTimestamp(),
          if (existing['upgradedAt'] == null)
            'upgradedAt': FieldValue.serverTimestamp(),
          if (cleanName.isNotEmpty) 'fullName': _truncate(cleanName, 120),
          if (cleanEmail.isNotEmpty) 'email': _truncate(cleanEmail, 254),
          if (cleanPhone.isNotEmpty) 'phone': _truncate(cleanPhone, 20),
          if (cleanPhoto.startsWith('http://') ||
              cleanPhoto.startsWith('https://'))
            'photoUrl': _truncate(cleanPhoto, 500),
          if (districtCode != null && districtCode.isNotEmpty)
            'districtCode': _truncate(districtCode, 10),
          if (districtName != null && districtName.isNotEmpty)
            'districtName': _truncate(districtName, 80),
          if (cleanToken.isNotEmpty)
            'fcmTokens': FieldValue.arrayUnion(<String>[
              _truncate(cleanToken, 512),
            ]),
          if (locationMap != null) 'lastLocation': locationMap,
        };
        await docRef.update(update);
      }

      await upsertDeviceDoc(
        uid: uid,
        deviceId: deviceId,
        platform: platform,
        fcmToken: cleanToken.isNotEmpty ? cleanToken : null,
        deviceModel: deviceModel,
        lat: lat,
        lng: lng,
        address: address,
      );
    } catch (err) {
      AppLogger.w('Firestore upgradeGuestToRealUser skipped', err);
    }
  }

  /// Stores/updates `devices/{deviceId}` for the signed-in Firebase UID.
  Future<void> upsertDeviceDoc({
    required String uid,
    required String deviceId,
    required String platform,
    String? fcmToken,
    String? deviceModel,
    String? appVersion,
    double? lat,
    double? lng,
    String? address,
  }) async {
    final devices = _devices;
    if (devices == null || deviceId.isEmpty) return;
    try {
      final safePlatform =
          (platform == 'ios' || platform == 'android') ? platform : 'android';
      final cleanToken = (fcmToken ?? '').trim();
      final locationMap = (lat != null && lng != null)
          ? <String, dynamic>{
              'lat': lat,
              'lng': lng,
              if (address != null && address.isNotEmpty)
                'address': _truncate(address, 300),
              'updatedAt': FieldValue.serverTimestamp(),
            }
          : null;

      final docRef = devices.doc(_truncate(deviceId, 128));
      DocumentSnapshot<Map<String, dynamic>>? snap;
      try {
        snap = await docRef.get();
      } catch (_) {
        snap = null;
      }

      if (snap == null || !snap.exists) {
        await docRef.set(<String, dynamic>{
          'uid': uid,
          'deviceId': _truncate(deviceId, 128),
          'platform': safePlatform,
          'isActive': true,
          if (cleanToken.isNotEmpty) 'fcmToken': _truncate(cleanToken, 512),
          if (deviceModel != null && deviceModel.isNotEmpty)
            'deviceModel': _truncate(deviceModel, 120),
          if (appVersion != null && appVersion.isNotEmpty)
            'appVersion': _truncate(appVersion, 40),
          if (locationMap != null) 'lastLocation': locationMap,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        await docRef.update(<String, dynamic>{
          'platform': safePlatform,
          'isActive': true,
          if (cleanToken.isNotEmpty) 'fcmToken': _truncate(cleanToken, 512),
          if (deviceModel != null && deviceModel.isNotEmpty)
            'deviceModel': _truncate(deviceModel, 120),
          if (appVersion != null && appVersion.isNotEmpty)
            'appVersion': _truncate(appVersion, 40),
          if (locationMap != null) 'lastLocation': locationMap,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (err) {
      AppLogger.w('Firestore upsertDeviceDoc skipped', err);
    }
  }

  /// Releases the `devices/{deviceId}` doc owned by an anonymous guest right
  /// before switching Firebase Auth to an existing real user UID so the real
  /// user can cleanly claim the device doc under strict owner-only rules.
  Future<void> releaseDeviceDoc(String deviceId) async {
    final devices = _devices;
    if (devices == null || deviceId.isEmpty) return;
    try {
      await devices.doc(_truncate(deviceId, 128)).delete();
    } catch (err) {
      AppLogger.w('Firestore releaseDeviceDoc skipped', err);
    }
  }

  /// Persists a refreshed FCM token to both `users/{uid}` and `devices/{deviceId}`.
  Future<void> saveFcmToken({
    required String uid,
    required String deviceId,
    required String fcmToken,
    required String platform,
    String? deviceModel,
  }) async {
    final users = _users;
    if (users == null || fcmToken.trim().isEmpty) return;
    try {
      final token = _truncate(fcmToken.trim(), 512);
      final userRef = users.doc(uid);
      final snap = await userRef.get();
      if (snap.exists) {
        await userRef.update(<String, dynamic>{
          'fcmTokens': FieldValue.arrayUnion(<String>[token]),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      await upsertDeviceDoc(
        uid: uid,
        deviceId: deviceId,
        platform: platform,
        fcmToken: token,
        deviceModel: deviceModel,
      );
    } catch (err) {
      AppLogger.w('Firestore saveFcmToken skipped', err);
    }
  }

  /// Persists latest GPS location to `users/{uid}` and `devices/{deviceId}`.
  Future<void> updateLocation({
    required String uid,
    required String deviceId,
    required String platform,
    required double lat,
    required double lng,
    String? address,
  }) async {
    final users = _users;
    if (users == null) return;
    try {
      final locationMap = <String, dynamic>{
        'lat': lat,
        'lng': lng,
        if (address != null && address.isNotEmpty)
          'address': _truncate(address, 300),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      final userRef = users.doc(uid);
      final snap = await userRef.get();
      if (snap.exists) {
        await userRef.update(<String, dynamic>{
          'lastLocation': locationMap,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      await upsertDeviceDoc(
        uid: uid,
        deviceId: deviceId,
        platform: platform,
        lat: lat,
        lng: lng,
        address: address,
      );
    } catch (err) {
      AppLogger.w('Firestore updateLocation skipped', err);
    }
  }

  /// Streams realtime notifications from `users/{uid}/notifications`,
  /// sorted newest-first client-side.
  Stream<List<FirestoreNotificationItem>> streamNotifications(String uid) {
    final users = _users;
    if (users == null || uid.isEmpty) {
      return const Stream<List<FirestoreNotificationItem>>.empty();
    }
    return users
        .doc(uid)
        .collection('notifications')
        .snapshots()
        .map((snapshot) {
      final items = snapshot.docs
          .map(FirestoreNotificationItem.fromDoc)
          .toList(growable: false);
      items.sort((a, b) {
        final at = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bt = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bt.compareTo(at);
      });
      return items;
    });
  }

  /// Streams live unread notification count from Firestore.
  Stream<int> streamUnreadCount(String uid) {
    final users = _users;
    if (users == null || uid.isEmpty) {
      return const Stream<int>.empty();
    }
    return users
        .doc(uid)
        .collection('notifications')
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  /// Marks a single Firestore notification as read (only `isRead` & `readAt`).
  Future<void> markNotificationRead(String uid, String notificationId) async {
    final users = _users;
    if (users == null || uid.isEmpty || notificationId.isEmpty) return;
    try {
      await users
          .doc(uid)
          .collection('notifications')
          .doc(notificationId)
          .update(<String, dynamic>{
        'isRead': true,
        'readAt': FieldValue.serverTimestamp(),
      });
    } catch (err) {
      AppLogger.w('Firestore markNotificationRead skipped', err);
    }
  }

  /// Marks all unread Firestore notifications as read in a batch.
  Future<void> markAllNotificationsRead(String uid) async {
    final db = _db;
    final users = _users;
    if (db == null || users == null || uid.isEmpty) return;
    try {
      final unread = await users
          .doc(uid)
          .collection('notifications')
          .where('isRead', isEqualTo: false)
          .get();
      if (unread.docs.isEmpty) return;
      final batch = db.batch();
      for (final doc in unread.docs) {
        batch.update(doc.reference, <String, dynamic>{
          'isRead': true,
          'readAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    } catch (err) {
      AppLogger.w('Firestore markAllNotificationsRead skipped', err);
    }
  }

  /// Mirrors an active SOS into `sos_live/{sosId}` for realtime status updates.
  Future<void> upsertLiveSos({
    required String sosId,
    required String uid,
    required String emergencyTypeCode,
    required double lat,
    required double lng,
    String? address,
    String status = 'active',
  }) async {
    final col = _sosLive;
    if (col == null || sosId.isEmpty || uid.isEmpty) return;
    try {
      final ref = col.doc(sosId);
      final snap = await ref.get();
      if (!snap.exists) {
        await ref.set(<String, dynamic>{
          'userId': uid,
          'status': 'active',
          'emergencyTypeCode': _truncate(emergencyTypeCode, 64),
          if (address != null && address.isNotEmpty)
            'address': _truncate(address, 300),
          'lat': lat,
          'lng': lng,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        await ref.update(<String, dynamic>{
          'status': status,
          'lat': lat,
          'lng': lng,
          if (address != null && address.isNotEmpty)
            'address': _truncate(address, 300),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (err) {
      AppLogger.w('Firestore upsertLiveSos skipped', err);
    }
  }

  Stream<Map<String, dynamic>?> streamLiveSos(String sosId) {
    final col = _sosLive;
    if (col == null || sosId.isEmpty) {
      return const Stream<Map<String, dynamic>?>.empty();
    }
    return col.doc(sosId).snapshots().map((snap) => snap.data());
  }

  static String _truncate(String input, int maxLen) {
    return input.length <= maxLen ? input : input.substring(0, maxLen);
  }
}

final firestoreServiceProvider = Provider<FirestoreService>((ref) {
  return FirestoreService();
});

/// Live Firestore unread notification count for the currently signed-in
/// Firebase user (anonymous guest or upgraded real user).
final firestoreUnreadCountProvider = StreamProvider<int>((ref) {
  final authService = ref.watch(firebaseAuthServiceProvider);
  final firestore = ref.watch(firestoreServiceProvider);
  if (!authService.isReady || !firestore.isReady) {
    return Stream<int>.value(0);
  }
  return authService.authStateChanges().asyncExpand((user) {
    if (user == null) return Stream<int>.value(0);
    return firestore.streamUnreadCount(user.uid);
  });
});

/// Live Firestore notifications stream for the currently signed-in Firebase user.
final firestoreNotificationsProvider =
    StreamProvider<List<FirestoreNotificationItem>>((ref) {
  final authService = ref.watch(firebaseAuthServiceProvider);
  final firestore = ref.watch(firestoreServiceProvider);
  if (!authService.isReady || !firestore.isReady) {
    return Stream<List<FirestoreNotificationItem>>.value(const []);
  }
  return authService.authStateChanges().asyncExpand((user) {
    if (user == null) {
      return Stream<List<FirestoreNotificationItem>>.value(const []);
    }
    return firestore.streamNotifications(user.uid);
  });
});
