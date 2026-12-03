import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/user_profile.dart';

/// Контракт репозиторію для збереження та синхронізації профілю користувача у Cloud Firestore.
abstract interface class ProfileRepository {
  Future<UserProfile?> fetchProfile(String uid);
  Stream<UserProfile?> watchProfile(String uid);
  Future<void> saveProfile(UserProfile profile);
  Future<void> updateAvatarUrl(String uid, String avatarUrl);
  Future<void> updatePushEnabled(String uid, bool enabled);
}

/// Реалізація репозиторію профілю на базі колекції `users/{uid}` у Cloud Firestore.
class FirestoreProfileRepository implements ProfileRepository {
  FirestoreProfileRepository({
    FirebaseFirestore? firestore,
    ProfileRepository? fallback,
  })  : _explicitFirestore = firestore,
        _fallback = fallback ?? InMemoryProfileRepository();

  final FirebaseFirestore? _explicitFirestore;
  final ProfileRepository _fallback;

  FirebaseFirestore? get _db {
    if (_explicitFirestore != null) return _explicitFirestore;
    if (Firebase.apps.isEmpty) return null;
    try {
      return FirebaseFirestore.instance;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<UserProfile?> fetchProfile(String uid) async {
    final db = _db;
    if (db == null) return _fallback.fetchProfile(uid);
    final doc = await db.collection('users').doc(uid).get();
    if (!doc.exists) return null;
    return UserProfile.fromFirestore(doc);
  }

  @override
  Stream<UserProfile?> watchProfile(String uid) {
    final db = _db;
    if (db == null) return _fallback.watchProfile(uid);
    return db.collection('users').doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return UserProfile.fromFirestore(doc);
    });
  }

  @override
  Future<void> saveProfile(UserProfile profile) async {
    final db = _db;
    if (db == null) {
      await _fallback.saveProfile(profile);
      return;
    }
    await db
        .collection('users')
        .doc(profile.id)
        .set(profile.toMap(), SetOptions(merge: true));
  }

  @override
  Future<void> updateAvatarUrl(String uid, String avatarUrl) async {
    final db = _db;
    if (db == null) {
      await _fallback.updateAvatarUrl(uid, avatarUrl);
      return;
    }
    await db.collection('users').doc(uid).set(
      {
        'avatarUrl': avatarUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  @override
  Future<void> updatePushEnabled(String uid, bool enabled) async {
    final db = _db;
    if (db == null) {
      await _fallback.updatePushEnabled(uid, enabled);
      return;
    }
    await db.collection('users').doc(uid).set(
      {
        'pushEnabled': enabled,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }
}

/// Локальний fallback-репозиторій профілю для тестів та офлайн-середовища.
class InMemoryProfileRepository implements ProfileRepository {
  final Map<String, UserProfile> _profiles = {};
  final _ctrl = StreamController<UserProfile?>.broadcast();

  @override
  Future<UserProfile?> fetchProfile(String uid) async => _profiles[uid];

  @override
  Stream<UserProfile?> watchProfile(String uid) async* {
    yield _profiles[uid];
    yield* _ctrl.stream.where((p) => p == null || p.id == uid);
  }

  @override
  Future<void> saveProfile(UserProfile profile) async {
    _profiles[profile.id] = profile;
    _ctrl.add(profile);
  }

  @override
  Future<void> updateAvatarUrl(String uid, String avatarUrl) async {
    final current = _profiles[uid];
    if (current != null) {
      final updated = current.copyWith(avatarUrl: avatarUrl);
      _profiles[uid] = updated;
      _ctrl.add(updated);
    }
  }

  @override
  Future<void> updatePushEnabled(String uid, bool enabled) async {
    final current = _profiles[uid];
    if (current != null) {
      final updated = current.copyWith(pushEnabled: enabled);
      _profiles[uid] = updated;
      _ctrl.add(updated);
    }
  }
}
