import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

/// Місце зберігання інструментів (гараж, комора, балкон...) у Cloud Firestore.
class StorageLocation extends Equatable {
  final String id;
  final String title;
  final String subtitle;

  const StorageLocation({
    required this.id,
    required this.title,
    this.subtitle = '',
  });

  StorageLocation copyWith({String? title, String? subtitle}) {
    return StorageLocation(
      id: id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'subtitle': subtitle,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Map<String, dynamic> toPlainMap() {
    return {
      'id': id,
      'title': title,
      'subtitle': subtitle,
    };
  }

  factory StorageLocation.fromMap(Map<String, dynamic> map, {String? id}) {
    return StorageLocation(
      id: id ?? (map['id'] as String? ?? ''),
      title: map['title'] as String? ?? '',
      subtitle: map['subtitle'] as String? ?? '',
    );
  }

  factory StorageLocation.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return StorageLocation.fromMap(data, id: doc.id);
  }

  @override
  List<Object?> get props => [id, title, subtitle];
}
