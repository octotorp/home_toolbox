import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/tool_item.dart';
import '../../models/usage_record.dart';
import '../../repositories/media_storage_repository.dart';
import '../../repositories/settings_repository.dart';
import '../../repositories/tools_repository.dart';
import '../../services/analytics_service.dart';
import '../load_status.dart';

enum ToolSort { nameAsc, nameDesc, status }

enum ToolMutationStatus { idle, submitting, success, failure }

class ToolsState extends Equatable {
  final LoadStatus status;
  final ToolMutationStatus mutationStatus;
  final List<ToolItem> tools;
  final String category;
  final String query;
  final ToolSort sort;
  final ToolStatus? statusFilter;
  final String? message;

  const ToolsState({
    this.status = LoadStatus.loading,
    this.mutationStatus = ToolMutationStatus.idle,
    this.tools = const [],
    this.category = 'Усі',
    this.query = '',
    this.sort = ToolSort.nameAsc,
    this.statusFilter,
    this.message,
  });

  ToolsState copyWith({
    LoadStatus? status,
    ToolMutationStatus? mutationStatus,
    List<ToolItem>? tools,
    String? category,
    String? query,
    ToolSort? sort,
    ToolStatus? statusFilter,
    bool clearStatusFilter = false,
    String? message,
  }) {
    return ToolsState(
      status: status ?? this.status,
      mutationStatus: mutationStatus ?? ToolMutationStatus.idle,
      tools: tools ?? this.tools,
      category: category ?? this.category,
      query: query ?? this.query,
      sort: sort ?? this.sort,
      statusFilter:
          clearStatusFilter ? null : (statusFilter ?? this.statusFilter),
      message: message,
    );
  }

  /// Список після фільтрації (категорія, статус, пошук) та сортування.
  List<ToolItem> get visibleTools {
    final q = query.trim().toLowerCase();
    final result = tools.where((t) {
      if (statusFilter != null && t.status != statusFilter) return false;
      if (category == 'Електро' && !t.category.contains('Електро')) {
        return false;
      }
      if (category == 'Ручні' && !t.category.contains('Руч')) return false;
      if (category == 'Інше' &&
          (t.category.contains('Електро') || t.category.contains('Руч'))) {
        return false;
      }
      if (q.isNotEmpty) {
        return t.name.toLowerCase().contains(q) ||
            t.location.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    switch (sort) {
      case ToolSort.nameAsc:
        result.sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      case ToolSort.nameDesc:
        result.sort(
            (a, b) => b.name.toLowerCase().compareTo(a.name.toLowerCase()));
      case ToolSort.status:
        result.sort((a, b) => a.status.index.compareTo(b.status.index));
    }
    return result;
  }

  int countByStatus(ToolStatus s) => tools.where((t) => t.status == s).length;

  @override
  List<Object?> get props => [
        status,
        mutationStatus,
        tools,
        category,
        query,
        sort,
        statusFilter,
        message,
      ];
}

/// Менеджер стану каталогу інструментів із синхронізацією в реальному часі (Cloud Firestore).
class ToolsCubit extends Cubit<ToolsState> {
  ToolsCubit(
    this._repository,
    this._settings, [
    MediaStorageRepository? mediaStorage,
  ])  : _mediaStorage = mediaStorage,
        super(const ToolsState());

  final ToolsRepository _repository;
  final SettingsRepository _settings;
  final MediaStorageRepository? _mediaStorage;
  StreamSubscription<List<ToolItem>>? _toolsSub;

  /// Підписка на потік інструментів із Cloud Firestore + відновлення фільтрів із SharedPreferences.
  Future<void> load() async {
    emit(state.copyWith(status: LoadStatus.loading));
    await _toolsSub?.cancel();

    final savedCategory = _settings.toolsCategory;
    final savedSort = ToolSort.values.firstWhere(
      (s) => s.name == _settings.toolsSort,
      orElse: () => ToolSort.nameAsc,
    );

    try {
      final initial = await _repository.fetchTools();
      emit(state.copyWith(
        status: LoadStatus.loaded,
        tools: initial,
        category: savedCategory,
        sort: savedSort,
      ));

      _toolsSub = _repository.watchTools().listen(
        (tools) {
          if (!isClosed) {
            emit(state.copyWith(
              status: LoadStatus.loaded,
              tools: tools,
            ));
          }
        },
        onError: (_) {
          if (!isClosed) {
            emit(state.copyWith(
              status: LoadStatus.failure,
              mutationStatus: ToolMutationStatus.failure,
              message: 'Помилка синхронізації каталогу з Firestore',
            ));
          }
        },
      );
    } catch (_) {
      emit(state.copyWith(
        status: LoadStatus.failure,
        mutationStatus: ToolMutationStatus.failure,
        message: 'Не вдалося завантажити інструменти',
      ));
    }
  }

  /// Мʼяке оновлення списку з репозиторію без скидання екрана у стан завантаження.
  Future<void> refresh() async {
    try {
      final tools = await _repository.fetchTools();
      if (!isClosed) {
        emit(state.copyWith(status: LoadStatus.loaded, tools: tools));
      }
    } catch (_) {}
  }

  // ----- фільтрація та сортування -----
  void setQuery(String q) => emit(state.copyWith(query: q));

  void setStatusFilter(ToolStatus? s) => emit(s == null
      ? state.copyWith(clearStatusFilter: true)
      : state.copyWith(statusFilter: s));

  Future<void> setCategory(String c) async {
    emit(state.copyWith(category: c));
    await _settings.setToolsCategory(c);
  }

  Future<void> setSort(ToolSort s) async {
    emit(state.copyWith(sort: s));
    await _settings.setToolsSort(s.name);
  }

  // ----- CRUD та операції видачі/повернення -----
  Future<void> addTool(ToolItem tool) => _mutate(
        'Інструмент «${tool.name}» додано',
        () async {
          await _repository.saveTool(tool);
          await _log(tool, UsageAction.added, 'Додано до каталогу', tool.condition);
        },
      );

  Future<void> updateTool(ToolItem tool) => _mutate(
        'Зміни збережено',
        () async {
          await _repository.saveTool(tool);
          await _log(tool, UsageAction.edited, 'Оновлено параметри', tool.condition);
        },
      );

  Future<void> deleteTool(ToolItem tool) => _mutate(
        'Інструмент «${tool.name}» видалено',
        () async {
          if (tool.photoUrl != null && tool.photoUrl!.isNotEmpty) {
            await _mediaStorage?.deleteByUrl(tool.photoUrl!);
          }
          await _repository.deleteTool(tool.id);
          await AnalyticsService().logToolAction(
            action: 'deleted',
            toolName: tool.name,
            category: tool.category,
          );
        },
      );

  Future<void> loanTool(
    ToolItem tool,
    String person,
    String days, [
    String? note,
  ]) =>
      _mutate(
        'Інструмент видано: $person',
        () async {
          final updated = tool.copyWith(
            status: ToolStatus.loaned,
            loanedTo: person,
            loanedDate: 'сьогодні',
            expectedReturnDate: '$days днів',
          );
          await _repository.saveTool(updated);
          final details = (note != null && note.trim().isNotEmpty)
              ? '$person ($days дн.) · ${note.trim()}'
              : '$person (термін: $days дн.)';
          await _log(updated, UsageAction.loaned, details, updated.condition);
          await AnalyticsService().logToolAction(
            action: 'loaned',
            toolName: updated.name,
            category: updated.category,
          );
        },
      );

  Future<void> returnTool(ToolItem tool, {String? conditionAfter}) => _mutate(
        'Повернення зафіксовано',
        () async {
          final nextCondition = conditionAfter ?? tool.condition;
          final isRepair = nextCondition.toLowerCase().contains('ремонт');
          final updated = tool.copyWith(
            condition: nextCondition,
            status: isRepair ? ToolStatus.inRepair : ToolStatus.available,
            clearLoan: true,
          );
          await _repository.saveTool(updated);
          final details = tool.loanedTo != null
              ? 'Повернув ${tool.loanedTo} · стан: $nextCondition'
              : 'Повернено · стан: $nextCondition';
          await _log(updated, UsageAction.returned, details, nextCondition);
          await AnalyticsService().logToolAction(
            action: 'returned',
            toolName: updated.name,
            category: updated.category,
          );
        },
      );

  Future<void> changeCondition(ToolItem tool, String newCondition) => _mutate(
        'Стан оновлено: $newCondition',
        () async {
          final isRepair = newCondition.toLowerCase().contains('ремонт');
          final updated = tool.copyWith(
            condition: newCondition,
            status: isRepair
                ? ToolStatus.inRepair
                : (tool.status == ToolStatus.inRepair
                    ? ToolStatus.available
                    : tool.status),
          );
          await _repository.saveTool(updated);
          await _log(
            updated,
            UsageAction.edited,
            'Зміна стану: ${tool.condition} → $newCondition',
            newCondition,
          );
        },
      );

  Future<void> _log(
    ToolItem t,
    UsageAction a, [
    String? details,
    String? conditionAfter,
  ]) =>
      _repository.addHistory(
        UsageRecord.now(
          toolId: t.id,
          toolName: t.name,
          action: a,
          details: details,
          conditionAfter: conditionAfter,
        ),
      );

  Future<void> _mutate(String okMessage, Future<void> Function() action) async {
    emit(state.copyWith(mutationStatus: ToolMutationStatus.submitting));
    try {
      await action();
      final tools = await _repository.fetchTools();
      emit(state.copyWith(
        status: LoadStatus.loaded,
        mutationStatus: ToolMutationStatus.success,
        tools: tools,
        message: okMessage,
      ));
    } catch (_) {
      emit(state.copyWith(
        status: LoadStatus.loaded,
        mutationStatus: ToolMutationStatus.failure,
        message: 'Операція не виконана. Перевірте зʼєднання або права доступу.',
      ));
    }
  }

  @override
  Future<void> close() async {
    await _toolsSub?.cancel();
    return super.close();
  }
}
