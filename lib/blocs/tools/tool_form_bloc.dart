import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/tool_item.dart';
import '../../models/usage_record.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/media_storage_repository.dart';
import '../../repositories/tools_repository.dart';
import '../../services/analytics_service.dart';

// ---------- Події (Events) ----------
sealed class ToolFormEvent extends Equatable {
  const ToolFormEvent();
  @override
  List<Object?> get props => [];
}

class ToolFormPhotoSelected extends ToolFormEvent {
  final Uint8List bytes;
  final String fileName;
  final String? mimeType;

  const ToolFormPhotoSelected({
    required this.bytes,
    required this.fileName,
    this.mimeType,
  });

  @override
  List<Object?> get props => [fileName, mimeType, bytes.lengthInBytes];
}

class ToolFormPhotoCleared extends ToolFormEvent {
  const ToolFormPhotoCleared();
}

class ToolFormSubmitted extends ToolFormEvent {
  final ToolItem? existingTool;
  final String name;
  final String category;
  final String location;
  final String condition;
  final String description;
  final String? serialNumber;
  final String? purchaseDate;
  final String? notes;

  const ToolFormSubmitted({
    this.existingTool,
    required this.name,
    required this.category,
    required this.location,
    required this.condition,
    required this.description,
    this.serialNumber,
    this.purchaseDate,
    this.notes,
  });

  @override
  List<Object?> get props => [
        existingTool,
        name,
        category,
        location,
        condition,
        description,
        serialNumber,
        purchaseDate,
        notes,
      ];
}

// ---------- Стани (States) ----------
sealed class ToolFormState extends Equatable {
  const ToolFormState();
  @override
  List<Object?> get props => [];
}

class ToolFormEditing extends ToolFormState {
  final Uint8List? pickedBytes;
  final String? pickedFileName;
  final String? pickedMimeType;
  final String? remotePhotoUrl;
  final bool photoRemoved;

  const ToolFormEditing({
    this.pickedBytes,
    this.pickedFileName,
    this.pickedMimeType,
    this.remotePhotoUrl,
    this.photoRemoved = false,
  });

  @override
  List<Object?> get props => [
        pickedFileName,
        pickedMimeType,
        remotePhotoUrl,
        photoRemoved,
        pickedBytes?.lengthInBytes,
      ];
}

class ToolFormUploadingPhoto extends ToolFormState {
  final String fileName;
  const ToolFormUploadingPhoto(this.fileName);
  @override
  List<Object?> get props => [fileName];
}

class ToolFormSubmitting extends ToolFormState {
  const ToolFormSubmitting();
}

class ToolFormSuccess extends ToolFormState {
  final ToolItem savedTool;
  final bool isEdit;
  const ToolFormSuccess(this.savedTool, {required this.isEdit});
  @override
  List<Object?> get props => [savedTool, isEdit];
}

class ToolFormError extends ToolFormState {
  final String message;
  final Uint8List? pickedBytes;
  final String? pickedFileName;
  final String? pickedMimeType;
  final String? remotePhotoUrl;

  const ToolFormError(
    this.message, {
    this.pickedBytes,
    this.pickedFileName,
    this.pickedMimeType,
    this.remotePhotoUrl,
  });

  @override
  List<Object?> get props => [
        message,
        pickedFileName,
        remotePhotoUrl,
        pickedBytes?.lengthInBytes,
      ];
}

// ---------- BLoC ----------
/// Менеджер стану створення та редагування інструмента (завдання 7 і 8 ЛР №6).
/// Керує вибором фото, завантаженням у хмарне сховище та збереженням у Cloud Firestore.
class ToolFormBloc extends Bloc<ToolFormEvent, ToolFormState> {
  ToolFormBloc({
    required ToolsRepository toolsRepository,
    required MediaStorageRepository mediaStorage,
    required AuthRepository authRepository,
    String? initialPhotoUrl,
  })  : _toolsRepository = toolsRepository,
        _mediaStorage = mediaStorage,
        _authRepository = authRepository,
        _remotePhotoUrl = initialPhotoUrl,
        super(ToolFormEditing(remotePhotoUrl: initialPhotoUrl)) {
    on<ToolFormPhotoSelected>(_onPhotoSelected);
    on<ToolFormPhotoCleared>(_onPhotoCleared);
    on<ToolFormSubmitted>(_onSubmitted);
  }

  final ToolsRepository _toolsRepository;
  final MediaStorageRepository _mediaStorage;
  final AuthRepository _authRepository;

  Uint8List? _pickedBytes;
  String? _pickedFileName;
  String? _pickedMimeType;
  String? _remotePhotoUrl;
  bool _photoRemoved = false;

  void _onPhotoSelected(
    ToolFormPhotoSelected event,
    Emitter<ToolFormState> emit,
  ) {
    _pickedBytes = event.bytes;
    _pickedFileName = event.fileName;
    _pickedMimeType = event.mimeType;
    _photoRemoved = false;
    emit(ToolFormEditing(
      pickedBytes: _pickedBytes,
      pickedFileName: _pickedFileName,
      pickedMimeType: _pickedMimeType,
      remotePhotoUrl: _remotePhotoUrl,
    ));
  }

  void _onPhotoCleared(
    ToolFormPhotoCleared event,
    Emitter<ToolFormState> emit,
  ) {
    _pickedBytes = null;
    _pickedFileName = null;
    _pickedMimeType = null;
    _remotePhotoUrl = null;
    _photoRemoved = true;
    emit(const ToolFormEditing(photoRemoved: true));
  }

  Future<void> _onSubmitted(
    ToolFormSubmitted event,
    Emitter<ToolFormState> emit,
  ) async {
    final base = event.existingTool;
    final isEdit = base != null;
    final toolId = base?.id ?? 'tool_${DateTime.now().microsecondsSinceEpoch}';
    final userId = _authRepository.currentUser?.uid ?? 'demo_user';

    String? finalPhotoUrl = _photoRemoved ? null : _remotePhotoUrl;

    try {
      if (_pickedBytes != null && _pickedFileName != null) {
        emit(ToolFormUploadingPhoto(_pickedFileName!));
        finalPhotoUrl = await _mediaStorage.uploadToolPhoto(
          userId: userId,
          toolId: toolId,
          bytes: _pickedBytes!,
          fileName: _pickedFileName!,
          contentType: _pickedMimeType,
        );
        _remotePhotoUrl = finalPhotoUrl;
      }

      emit(const ToolFormSubmitting());

      final isRepair = event.condition.toLowerCase().contains('ремонт');
      final nextStatus = isRepair
          ? ToolStatus.inRepair
          : (base?.status == ToolStatus.inRepair
              ? ToolStatus.available
              : (base?.status ?? ToolStatus.available));

      final item = ToolItem(
        id: toolId,
        name: event.name.trim(),
        category: event.category,
        location: event.location,
        condition: event.condition,
        status: nextStatus,
        loanedTo: isRepair ? null : base?.loanedTo,
        loanedDate: isRepair ? null : base?.loanedDate,
        expectedReturnDate: isRepair ? null : base?.expectedReturnDate,
        description: event.description.trim(),
        serialNumber: event.serialNumber,
        purchaseDate: event.purchaseDate,
        notes: event.notes,
        photoUrl: finalPhotoUrl,
      );

      await _toolsRepository.saveTool(item);

      final action = isEdit ? UsageAction.edited : UsageAction.added;
      final details = isEdit
          ? (base.condition != item.condition
              ? 'Стан змінено: ${base.condition} → ${item.condition}'
              : 'Оновлено параметри (${item.location})')
          : 'Додано в каталог · місце: ${item.location}';

      await _toolsRepository.addHistory(
        UsageRecord.now(
          toolId: item.id,
          toolName: item.name,
          action: action,
          details: details,
          conditionAfter: item.condition,
        ),
      );

      await AnalyticsService().logToolAction(
        action: isEdit ? 'edited' : 'added',
        toolName: item.name,
        category: item.category,
      );

      emit(ToolFormSuccess(item, isEdit: isEdit));
    } on MediaStorageException catch (e) {
      emit(ToolFormError(
        e.message,
        pickedBytes: _pickedBytes,
        pickedFileName: _pickedFileName,
        pickedMimeType: _pickedMimeType,
        remotePhotoUrl: _remotePhotoUrl,
      ));
    } on DataRepositoryException catch (e) {
      emit(ToolFormError(
        e.message,
        pickedBytes: _pickedBytes,
        pickedFileName: _pickedFileName,
        pickedMimeType: _pickedMimeType,
        remotePhotoUrl: _remotePhotoUrl,
      ));
    } catch (e) {
      emit(ToolFormError(
        'Не вдалося зберегти інструмент: $e',
        pickedBytes: _pickedBytes,
        pickedFileName: _pickedFileName,
        pickedMimeType: _pickedMimeType,
        remotePhotoUrl: _remotePhotoUrl,
      ));
    }
  }
}
