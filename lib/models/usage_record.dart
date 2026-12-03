import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

enum UsageAction { added, loaned, returned, edited, deleted }

extension UsageActionX on UsageAction {
  String get title {
    switch (this) {
      case UsageAction.added:
        return 'Додано';
      case UsageAction.loaned:
        return 'Видано';
      case UsageAction.returned:
        return 'Повернено';
      case UsageAction.edited:
        return 'Змінено';
      case UsageAction.deleted:
        return 'Видалено';
    }
  }
}

/// Запис історії використання інструмента (у Cloud Firestore не редагується).
class UsageRecord extends Equatable {
  final String id;
  final String toolId;
  final String toolName;
  final UsageAction action;
  final String? details;
  final String? conditionAfter;
  final DateTime timestamp;

  const UsageRecord({
    required this.id,
    required this.toolId,
    required this.toolName,
    required this.action,
    this.details,
    this.conditionAfter,
    required this.timestamp,
  });

  factory UsageRecord.now({
    required String toolId,
    required String toolName,
    required UsageAction action,
    String? details,
    String? conditionAfter,
  }) {
    final now = DateTime.now();
    return UsageRecord(
      id: 'h_${now.microsecondsSinceEpoch}',
      toolId: toolId,
      toolName: toolName,
      action: action,
      details: details,
      conditionAfter: conditionAfter,
      timestamp: now,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'toolId': toolId,
      'toolName': toolName,
      'action': action.name,
      'details': details,
      'conditionAfter': conditionAfter,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }

  Map<String, dynamic> toPlainMap() {
    return {
      'id': id,
      'toolId': toolId,
      'toolName': toolName,
      'action': action.name,
      'details': details,
      'conditionAfter': conditionAfter,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory UsageRecord.fromMap(Map<String, dynamic> map, {String? id}) {
    final actionName = map['action'] as String? ?? UsageAction.edited.name;
    final parsedAction = UsageAction.values.firstWhere(
      (a) => a.name == actionName,
      orElse: () => UsageAction.edited,
    );

    final rawTs = map['timestamp'];
    DateTime parsedTime;
    if (rawTs is Timestamp) {
      parsedTime = rawTs.toDate();
    } else if (rawTs is DateTime) {
      parsedTime = rawTs;
    } else if (rawTs is int) {
      parsedTime = DateTime.fromMillisecondsSinceEpoch(rawTs);
    } else if (rawTs is String) {
      parsedTime = DateTime.tryParse(rawTs) ?? DateTime.now();
    } else {
      parsedTime = DateTime.now();
    }

    return UsageRecord(
      id: id ?? (map['id'] as String? ?? ''),
      toolId: map['toolId'] as String? ?? '',
      toolName: map['toolName'] as String? ?? '',
      action: parsedAction,
      details: map['details'] as String?,
      conditionAfter: map['conditionAfter'] as String?,
      timestamp: parsedTime,
    );
  }

  factory UsageRecord.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return UsageRecord.fromMap(data, id: doc.id);
  }

  @override
  List<Object?> get props => [
        id,
        toolId,
        toolName,
        action,
        details,
        conditionAfter,
        timestamp,
      ];
}
