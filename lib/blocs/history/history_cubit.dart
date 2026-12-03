import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/usage_record.dart';
import '../../repositories/tools_repository.dart';
import '../load_status.dart';

class HistoryState extends Equatable {
  final LoadStatus status;
  final List<UsageRecord> records;
  final UsageAction? filter;

  const HistoryState({
    this.status = LoadStatus.loading,
    this.records = const [],
    this.filter,
  });

  List<UsageRecord> get visible =>
      filter == null ? records : records.where((r) => r.action == filter).toList();

  @override
  List<Object?> get props => [status, records, filter];
}

class HistoryCubit extends Cubit<HistoryState> {
  HistoryCubit(this._repository) : super(const HistoryState());

  final ToolsRepository _repository;
  StreamSubscription<List<UsageRecord>>? _sub;

  Future<void> load() async {
    emit(HistoryState(status: LoadStatus.loading, filter: state.filter));
    await _sub?.cancel();
    try {
      final initial = await _repository.fetchHistory();
      emit(HistoryState(
        status: LoadStatus.loaded,
        records: initial,
        filter: state.filter,
      ));
      _sub = _repository.watchHistory().listen(
        (records) {
          if (!isClosed) {
            emit(HistoryState(
              status: LoadStatus.loaded,
              records: records,
              filter: state.filter,
            ));
          }
        },
      );
    } catch (_) {
      emit(HistoryState(status: LoadStatus.failure, filter: state.filter));
    }
  }

  void setFilter(UsageAction? action) => emit(HistoryState(
      status: state.status, records: state.records, filter: action));

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}
