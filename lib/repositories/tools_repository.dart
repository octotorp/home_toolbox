import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../core/constants/app_constants.dart';
import '../models/storage_location.dart';
import '../models/tool_item.dart';
import '../models/usage_record.dart';

/// Виняток шару роботи з хмарною базою даних.
class DataRepositoryException implements Exception {
  final String message;
  const DataRepositoryException(this.message);

  @override
  String toString() => message;
}

/// Контракт доступу до даних каталогу (інструменти, місця зберігання, історія).
/// Підтримує як разові Future-запити, так і реактивні Stream-підписки з Cloud Firestore.
abstract interface class ToolsRepository {
  Stream<List<ToolItem>> watchTools();
  Future<List<ToolItem>> fetchTools();
  Future<void> saveTool(ToolItem tool);
  Future<void> deleteTool(String id);

  Stream<List<StorageLocation>> watchLocations();
  Future<List<StorageLocation>> fetchLocations();
  Future<void> saveLocation(StorageLocation location);
  Future<void> deleteLocation(String id);

  Stream<List<UsageRecord>> watchHistory();
  Future<List<UsageRecord>> fetchHistory();
  Future<void> addHistory(UsageRecord record);
  Future<void> deleteHistoryForTool(String toolId);
}

/// Реалізація репозиторію каталогу на базі Cloud Firestore.
/// Дані ізольовані за обліковим записом у підколекціях:
/// - `users/{uid}/tools/{toolId}`
/// - `users/{uid}/locations/{locationId}`
/// - `users/{uid}/history/{recordId}`
class FirestoreToolsRepository implements ToolsRepository {
  FirestoreToolsRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    ToolsRepository? fallback,
  })  : _explicitFirestore = firestore,
        _explicitAuth = auth,
        _fallback = fallback ?? InMemoryToolsRepository(latency: Duration.zero);

  final FirebaseFirestore? _explicitFirestore;
  final FirebaseAuth? _explicitAuth;
  final ToolsRepository _fallback;
  final Set<String> _seededUsers = <String>{};

  FirebaseFirestore? get _db {
    if (_explicitFirestore != null) return _explicitFirestore;
    if (Firebase.apps.isEmpty) return null;
    try {
      return FirebaseFirestore.instance;
    } catch (_) {
      return null;
    }
  }

  String get _uid {
    final explicitAuth = _explicitAuth;
    if (explicitAuth != null) {
      return explicitAuth.currentUser?.uid ?? 'demo_user';
    }
    if (Firebase.apps.isEmpty) return 'demo_user';
    try {
      return FirebaseAuth.instance.currentUser?.uid ?? 'demo_user';
    } catch (_) {
      return 'demo_user';
    }
  }

  DocumentReference<Map<String, dynamic>> _userDoc(FirebaseFirestore db) =>
      db.collection('users').doc(_uid);

  CollectionReference<Map<String, dynamic>> _toolsCol(FirebaseFirestore db) =>
      _userDoc(db).collection('tools');

  CollectionReference<Map<String, dynamic>> _locationsCol(
          FirebaseFirestore db) =>
      _userDoc(db).collection('locations');

  CollectionReference<Map<String, dynamic>> _historyCol(FirebaseFirestore db) =>
      _userDoc(db).collection('history');

  /// При першому підключенні нового користувача автоматично створює документ
  /// `users/{uid}` та стартові підколекції (`tools`, `locations`, `history`)
  /// за допомогою атомарного `WriteBatch`, щоб каталог не був порожнім.
  Future<void> ensureSeeded() async {
    final db = _db;
    if (db == null) return;
    final uid = _uid;
    if (_seededUsers.contains(uid)) return;

    try {
      final userRef = _userDoc(db);
      final userSnap = await userRef.get();
      if (userSnap.exists && (userSnap.data()?['seeded'] == true)) {
        _seededUsers.add(uid);
        return;
      }

      final existingTools = await _toolsCol(db).limit(1).get();
      if (existingTools.docs.isNotEmpty) {
        await userRef.set({'seeded': true}, SetOptions(merge: true));
        _seededUsers.add(uid);
        return;
      }

      final batch = db.batch();
      final authUser =
          Firebase.apps.isNotEmpty ? FirebaseAuth.instance.currentUser : null;
      final displayParts = (authUser?.displayName ?? 'Влад Прокопів')
          .trim()
          .split(RegExp(r'\s+'));

      batch.set(
        userRef,
        {
          'id': uid,
          'firstName': displayParts.isNotEmpty ? displayParts.first : 'Влад',
          'lastName':
              displayParts.length > 1 ? displayParts.sublist(1).join(' ') : '',
          'email': authUser?.email ?? AppConstants.currentUser.email,
          'avatarUrl': authUser?.photoURL,
          'pushEnabled': true,
          'seeded': true,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      for (final loc in InMemoryToolsRepository.defaultLocations) {
        batch.set(_locationsCol(db).doc(loc.id), loc.toMap());
      }
      for (final tool in AppConstants.mockTools) {
        batch.set(_toolsCol(db).doc(tool.id), tool.toMap());
      }
      for (final record in InMemoryToolsRepository.defaultHistory) {
        batch.set(_historyCol(db).doc(record.id), record.toMap());
      }

      await batch.commit();
      _seededUsers.add(uid);
    } catch (e) {
      debugPrint('[FirestoreToolsRepository] Помилка початкової ініціалізації: $e');
    }
  }

  @override
  Stream<List<ToolItem>> watchTools() async* {
    final db = _db;
    if (db == null) {
      yield* _fallback.watchTools();
      return;
    }
    await ensureSeeded();
    yield* _toolsCol(db).snapshots().map(
          (snap) => snap.docs.map(ToolItem.fromFirestore).toList(),
        );
  }

  @override
  Future<List<ToolItem>> fetchTools() async {
    final db = _db;
    if (db == null) return _fallback.fetchTools();
    try {
      await ensureSeeded();
      final snap = await _toolsCol(db).get();
      return snap.docs.map(ToolItem.fromFirestore).toList();
    } on FirebaseException catch (e) {
      throw DataRepositoryException(
          'Помилка завантаження інструментів із Firestore: ${e.message ?? e.code}');
    }
  }

  @override
  Future<void> saveTool(ToolItem tool) async {
    final db = _db;
    if (db == null) {
      await _fallback.saveTool(tool);
      return;
    }
    try {
      await _toolsCol(db).doc(tool.id).set(tool.toMap(), SetOptions(merge: true));
    } on FirebaseException catch (e) {
      throw DataRepositoryException(
          'Не вдалося зберегти інструмент у Firestore: ${e.message ?? e.code}');
    }
  }

  @override
  Future<void> deleteTool(String id) async {
    final db = _db;
    if (db == null) {
      await _fallback.deleteTool(id);
      return;
    }
    try {
      await _toolsCol(db).doc(id).delete();
      await deleteHistoryForTool(id);
    } on FirebaseException catch (e) {
      throw DataRepositoryException(
          'Не вдалося видалити інструмент із Firestore: ${e.message ?? e.code}');
    }
  }

  @override
  Stream<List<StorageLocation>> watchLocations() async* {
    final db = _db;
    if (db == null) {
      yield* _fallback.watchLocations();
      return;
    }
    await ensureSeeded();
    yield* _locationsCol(db).snapshots().map(
          (snap) => snap.docs.map(StorageLocation.fromFirestore).toList(),
        );
  }

  @override
  Future<List<StorageLocation>> fetchLocations() async {
    final db = _db;
    if (db == null) return _fallback.fetchLocations();
    try {
      await ensureSeeded();
      final snap = await _locationsCol(db).get();
      return snap.docs.map(StorageLocation.fromFirestore).toList();
    } on FirebaseException catch (e) {
      throw DataRepositoryException(
          'Помилка завантаження місць зберігання: ${e.message ?? e.code}');
    }
  }

  @override
  Future<void> saveLocation(StorageLocation location) async {
    final db = _db;
    if (db == null) {
      await _fallback.saveLocation(location);
      return;
    }
    try {
      await _locationsCol(db)
          .doc(location.id)
          .set(location.toMap(), SetOptions(merge: true));
    } on FirebaseException catch (e) {
      throw DataRepositoryException(
          'Не вдалося зберегти місце зберігання: ${e.message ?? e.code}');
    }
  }

  @override
  Future<void> deleteLocation(String id) async {
    final db = _db;
    if (db == null) {
      await _fallback.deleteLocation(id);
      return;
    }
    try {
      await _locationsCol(db).doc(id).delete();
    } on FirebaseException catch (e) {
      throw DataRepositoryException(
          'Не вдалося видалити місце зберігання: ${e.message ?? e.code}');
    }
  }

  @override
  Stream<List<UsageRecord>> watchHistory() async* {
    final db = _db;
    if (db == null) {
      yield* _fallback.watchHistory();
      return;
    }
    await ensureSeeded();
    yield* _historyCol(db)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(UsageRecord.fromFirestore).toList());
  }

  @override
  Future<List<UsageRecord>> fetchHistory() async {
    final db = _db;
    if (db == null) return _fallback.fetchHistory();
    try {
      await ensureSeeded();
      final snap =
          await _historyCol(db).orderBy('timestamp', descending: true).get();
      return snap.docs.map(UsageRecord.fromFirestore).toList();
    } on FirebaseException catch (e) {
      throw DataRepositoryException(
          'Помилка завантаження історії: ${e.message ?? e.code}');
    }
  }

  @override
  Future<void> addHistory(UsageRecord record) async {
    final db = _db;
    if (db == null) {
      await _fallback.addHistory(record);
      return;
    }
    try {
      await _historyCol(db).doc(record.id).set(record.toMap());
    } on FirebaseException catch (e) {
      throw DataRepositoryException(
          'Не вдалося записати подію в історію: ${e.message ?? e.code}');
    }
  }

  @override
  Future<void> deleteHistoryForTool(String toolId) async {
    final db = _db;
    if (db == null) {
      await _fallback.deleteHistoryForTool(toolId);
      return;
    }
    try {
      final snap =
          await _historyCol(db).where('toolId', isEqualTo: toolId).get();
      if (snap.docs.isEmpty) return;
      final batch = db.batch();
      for (final doc in snap.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    } on FirebaseException catch (e) {
      debugPrint('[FirestoreToolsRepository] Помилка очищення історії: $e');
    }
  }
}

/// Локальна In-Memory реалізація репозиторію (використовується у модульних/віджет-тестах
/// або при запуску без ініціалізованого Firebase).
class InMemoryToolsRepository implements ToolsRepository {
  InMemoryToolsRepository({this.latency = const Duration(milliseconds: 200)});

  final Duration latency;

  static const List<StorageLocation> defaultLocations = [
    StorageLocation(
        id: 'loc_1', title: 'Гараж', subtitle: 'Стелаж А, стелаж Б, верстак'),
    StorageLocation(id: 'loc_2', title: 'Комора', subtitle: 'Ящик 1, ящик 2'),
    StorageLocation(
        id: 'loc_3', title: 'Балкон', subtitle: 'Шафа біля вікна'),
    StorageLocation(id: 'loc_4', title: 'Підвал', subtitle: 'Металева шафа'),
  ];

  static final List<UsageRecord> defaultHistory = [
    UsageRecord(
      id: 'h_1',
      toolId: 'tool_2',
      toolName: 'Шуруповерт Makita',
      action: UsageAction.loaned,
      details: 'Сусід Андрій (термін повернення: 7 днів)',
      conditionAfter: 'Відмінний',
      timestamp: DateTime(2026, 11, 18, 14, 30),
    ),
    UsageRecord(
      id: 'h_2',
      toolId: 'tool_1',
      toolName: 'Дриль ударний Bosch GSB 13 RE',
      action: UsageAction.returned,
      details: 'Повернув Сергій Коваль · стан відмінний',
      conditionAfter: 'Відмінний',
      timestamp: DateTime(2026, 11, 15, 11, 10),
    ),
    UsageRecord(
      id: 'h_3',
      toolId: 'tool_6',
      toolName: 'Драбина алюмінієва',
      action: UsageAction.loaned,
      details: 'Брат Олег (для ремонту дачі, термін: 14 днів)',
      conditionAfter: 'Відмінний',
      timestamp: DateTime(2026, 11, 10, 16, 45),
    ),
    UsageRecord(
      id: 'h_4',
      toolId: 'tool_4',
      toolName: 'Рівень 60 см',
      action: UsageAction.added,
      details: 'Придбано в Епіцентрі · розміщено: Комора, ящик 2',
      conditionAfter: 'Відмінний',
      timestamp: DateTime(2026, 11, 5, 18, 20),
    ),
    UsageRecord(
      id: 'h_5',
      toolId: 'tool_5',
      toolName: 'Болгарка 125 мм',
      action: UsageAction.edited,
      details: 'Переведено у статус «Ремонт» (заміна щіток)',
      conditionAfter: 'Ремонт',
      timestamp: DateTime(2026, 10, 28, 13, 0),
    ),
  ];

  final List<ToolItem> _tools = List<ToolItem>.of(AppConstants.mockTools);
  final List<StorageLocation> _locations =
      List<StorageLocation>.of(defaultLocations);
  final List<UsageRecord> _history = List<UsageRecord>.of(defaultHistory);

  final _toolsCtrl = StreamController<List<ToolItem>>.broadcast();
  final _locsCtrl = StreamController<List<StorageLocation>>.broadcast();
  final _historyCtrl = StreamController<List<UsageRecord>>.broadcast();

  Future<void> _delay() => Future<void>.delayed(latency);

  void _emitTools() => _toolsCtrl.add(List<ToolItem>.of(_tools));
  void _emitLocations() => _locsCtrl.add(List<StorageLocation>.of(_locations));
  void _emitHistory() {
    final sorted = List<UsageRecord>.of(_history)
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    _historyCtrl.add(sorted);
  }

  @override
  Stream<List<ToolItem>> watchTools() async* {
    yield await fetchTools();
    yield* _toolsCtrl.stream;
  }

  @override
  Future<List<ToolItem>> fetchTools() async {
    await _delay();
    return List<ToolItem>.of(_tools);
  }

  @override
  Future<void> saveTool(ToolItem tool) async {
    await _delay();
    final i = _tools.indexWhere((t) => t.id == tool.id);
    if (i == -1) {
      _tools.insert(0, tool);
    } else {
      _tools[i] = tool;
    }
    _emitTools();
  }

  @override
  Future<void> deleteTool(String id) async {
    await _delay();
    _tools.removeWhere((t) => t.id == id);
    await deleteHistoryForTool(id);
    _emitTools();
  }

  @override
  Stream<List<StorageLocation>> watchLocations() async* {
    yield await fetchLocations();
    yield* _locsCtrl.stream;
  }

  @override
  Future<List<StorageLocation>> fetchLocations() async {
    await _delay();
    return List<StorageLocation>.of(_locations);
  }

  @override
  Future<void> saveLocation(StorageLocation location) async {
    await _delay();
    final i = _locations.indexWhere((l) => l.id == location.id);
    if (i == -1) {
      _locations.add(location);
    } else {
      _locations[i] = location;
    }
    _emitLocations();
  }

  @override
  Future<void> deleteLocation(String id) async {
    await _delay();
    _locations.removeWhere((l) => l.id == id);
    _emitLocations();
  }

  @override
  Stream<List<UsageRecord>> watchHistory() async* {
    yield await fetchHistory();
    yield* _historyCtrl.stream;
  }

  @override
  Future<List<UsageRecord>> fetchHistory() async {
    await _delay();
    final sorted = List<UsageRecord>.of(_history)
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return sorted;
  }

  @override
  Future<void> addHistory(UsageRecord record) async {
    _history.add(record);
    _emitHistory();
  }

  @override
  Future<void> deleteHistoryForTool(String toolId) async {
    _history.removeWhere((r) => r.toolId == toolId);
    _emitHistory();
  }
}
