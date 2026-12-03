import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/storage_location.dart';
import '../../repositories/tools_repository.dart';
import '../load_status.dart';

enum LocationMutationStatus { idle, submitting, success, failure }

class LocationsState extends Equatable {
  final LoadStatus status;
  final LocationMutationStatus mutationStatus;
  final List<StorageLocation> locations;
  final String? message;

  const LocationsState({
    this.status = LoadStatus.loading,
    this.mutationStatus = LocationMutationStatus.idle,
    this.locations = const [],
    this.message,
  });

  LocationsState copyWith({
    LoadStatus? status,
    LocationMutationStatus? mutationStatus,
    List<StorageLocation>? locations,
    String? message,
  }) {
    return LocationsState(
      status: status ?? this.status,
      mutationStatus: mutationStatus ?? LocationMutationStatus.idle,
      locations: locations ?? this.locations,
      message: message,
    );
  }

  @override
  List<Object?> get props => [status, mutationStatus, locations, message];
}

/// Менеджер стану місць зберігання із реактивною синхронізацією Cloud Firestore.
class LocationsCubit extends Cubit<LocationsState> {
  LocationsCubit(this._repository) : super(const LocationsState());

  final ToolsRepository _repository;
  StreamSubscription<List<StorageLocation>>? _locsSub;

  Future<void> load() async {
    emit(state.copyWith(status: LoadStatus.loading));
    await _locsSub?.cancel();
    try {
      final initial = await _repository.fetchLocations();
      emit(state.copyWith(status: LoadStatus.loaded, locations: initial));

      _locsSub = _repository.watchLocations().listen(
        (locations) {
          if (!isClosed) {
            emit(state.copyWith(
                status: LoadStatus.loaded, locations: locations));
          }
        },
        onError: (_) {
          if (!isClosed) {
            emit(state.copyWith(
              status: LoadStatus.failure,
              mutationStatus: LocationMutationStatus.failure,
              message: 'Помилка синхронізації місць зберігання',
            ));
          }
        },
      );
    } catch (_) {
      emit(state.copyWith(
        status: LoadStatus.failure,
        mutationStatus: LocationMutationStatus.failure,
        message: 'Не вдалося завантажити місця',
      ));
    }
  }

  Future<void> save(StorageLocation location, {required bool isNew}) async {
    emit(state.copyWith(mutationStatus: LocationMutationStatus.submitting));
    try {
      await _repository.saveLocation(location);
      final list = await _repository.fetchLocations();
      emit(state.copyWith(
        status: LoadStatus.loaded,
        mutationStatus: LocationMutationStatus.success,
        locations: list,
        message: isNew ? 'Місце «${location.title}» додано' : 'Зміни збережено',
      ));
    } catch (_) {
      emit(state.copyWith(
        status: LoadStatus.loaded,
        mutationStatus: LocationMutationStatus.failure,
        message: 'Не вдалося зберегти місце зберігання',
      ));
    }
  }

  Future<void> delete(StorageLocation location) async {
    emit(state.copyWith(mutationStatus: LocationMutationStatus.submitting));
    try {
      await _repository.deleteLocation(location.id);
      final list = await _repository.fetchLocations();
      emit(state.copyWith(
        status: LoadStatus.loaded,
        mutationStatus: LocationMutationStatus.success,
        locations: list,
        message: 'Місце «${location.title}» видалено',
      ));
    } catch (_) {
      emit(state.copyWith(
        status: LoadStatus.loaded,
        mutationStatus: LocationMutationStatus.failure,
        message: 'Не вдалося видалити місце зберігання',
      ));
    }
  }

  @override
  Future<void> close() async {
    await _locsSub?.cancel();
    return super.close();
  }
}
