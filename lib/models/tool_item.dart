import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

enum ToolStatus {
  available, // На місці
  loaned, // Видано
  inRepair, // Ремонт
}

/// Модель інструмента для роботи з Cloud Firestore та локальним UI (Варіант 22).
class ToolItem extends Equatable {
  final String id;
  final String name;
  final String category;
  final String location;
  final String condition;
  final ToolStatus status;
  final String? loanedTo;
  final String? loanedDate;
  final String? expectedReturnDate;
  final String description;
  final String? serialNumber;
  final String? purchaseDate;
  final String? notes;
  final String? photoUrl;

  const ToolItem({
    required this.id,
    required this.name,
    required this.category,
    required this.location,
    required this.condition,
    required this.status,
    this.loanedTo,
    this.loanedDate,
    this.expectedReturnDate,
    required this.description,
    this.serialNumber,
    this.purchaseDate,
    this.notes,
    this.photoUrl,
  });

  String get statusTitle {
    switch (status) {
      case ToolStatus.available:
        return 'На місці';
      case ToolStatus.loaned:
        return 'Видано';
      case ToolStatus.inRepair:
        return 'Ремонт';
    }
  }

  ToolItem copyWith({
    String? name,
    String? category,
    String? location,
    String? condition,
    ToolStatus? status,
    String? loanedTo,
    String? loanedDate,
    String? expectedReturnDate,
    String? description,
    String? serialNumber,
    String? purchaseDate,
    String? notes,
    String? photoUrl,
    bool clearLoan = false,
    bool clearPhoto = false,
  }) {
    return ToolItem(
      id: id,
      name: name ?? this.name,
      category: category ?? this.category,
      location: location ?? this.location,
      condition: condition ?? this.condition,
      status: status ?? this.status,
      loanedTo: clearLoan ? null : (loanedTo ?? this.loanedTo),
      loanedDate: clearLoan ? null : (loanedDate ?? this.loanedDate),
      expectedReturnDate:
          clearLoan ? null : (expectedReturnDate ?? this.expectedReturnDate),
      description: description ?? this.description,
      serialNumber: serialNumber ?? this.serialNumber,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      notes: notes ?? this.notes,
      photoUrl: clearPhoto ? null : (photoUrl ?? this.photoUrl),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'location': location,
      'condition': condition,
      'status': status.name,
      'loanedTo': loanedTo,
      'loanedDate': loanedDate,
      'expectedReturnDate': expectedReturnDate,
      'description': description,
      'serialNumber': serialNumber,
      'purchaseDate': purchaseDate,
      'notes': notes,
      'photoUrl': photoUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  /// Серіалізація без FieldValue (зручно для тестів та кешування).
  Map<String, dynamic> toPlainMap() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'location': location,
      'condition': condition,
      'status': status.name,
      'loanedTo': loanedTo,
      'loanedDate': loanedDate,
      'expectedReturnDate': expectedReturnDate,
      'description': description,
      'serialNumber': serialNumber,
      'purchaseDate': purchaseDate,
      'notes': notes,
      'photoUrl': photoUrl,
    };
  }

  factory ToolItem.fromMap(Map<String, dynamic> map, {String? id}) {
    final statusName = map['status'] as String? ?? ToolStatus.available.name;
    final parsedStatus = ToolStatus.values.firstWhere(
      (s) => s.name == statusName,
      orElse: () => ToolStatus.available,
    );
    return ToolItem(
      id: id ?? (map['id'] as String? ?? ''),
      name: map['name'] as String? ?? '',
      category: map['category'] as String? ?? 'Інше',
      location: map['location'] as String? ?? '',
      condition: map['condition'] as String? ?? 'Добрий',
      status: parsedStatus,
      loanedTo: map['loanedTo'] as String?,
      loanedDate: map['loanedDate'] as String?,
      expectedReturnDate: map['expectedReturnDate'] as String?,
      description: map['description'] as String? ?? '',
      serialNumber: map['serialNumber'] as String?,
      purchaseDate: map['purchaseDate'] as String?,
      notes: map['notes'] as String?,
      photoUrl: map['photoUrl'] as String?,
    );
  }

  factory ToolItem.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return ToolItem.fromMap(data, id: doc.id);
  }

  @override
  List<Object?> get props => [
        id,
        name,
        category,
        location,
        condition,
        status,
        loanedTo,
        loanedDate,
        expectedReturnDate,
        description,
        serialNumber,
        purchaseDate,
        notes,
        photoUrl,
      ];
}
