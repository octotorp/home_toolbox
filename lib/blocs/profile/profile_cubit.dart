import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/constants/app_constants.dart';
import '../../models/user_profile.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/media_storage_repository.dart';
import '../../repositories/profile_repository.dart';
import '../../repositories/settings_repository.dart';

enum ProfileStatus {
  idle,
  uploadingAvatar,
  saving,
  success,
  failure,
  requiresRelogin,
}

class ProfileState extends Equatable {
  final ProfileStatus status;
  final String firstName;
  final String lastName;
  final String email;
  final String? photoUrl;
  final bool pushEnabled;
  final String? message;

  const ProfileState({
    this.status = ProfileStatus.idle,
    this.firstName = '',
    this.lastName = '',
    this.email = '',
    this.photoUrl,
    this.pushEnabled = true,
    this.message,
  });

  ProfileState copyWith({
    ProfileStatus? status,
    String? firstName,
    String? lastName,
    String? email,
    String? photoUrl,
    bool? pushEnabled,
    String? message,
  }) {
    return ProfileState(
      status: status ?? this.status,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      email: email ?? this.email,
      photoUrl: photoUrl ?? this.photoUrl,
      pushEnabled: pushEnabled ?? this.pushEnabled,
      message: message,
    );
  }

  @override
  List<Object?> get props => [
        status,
        firstName,
        lastName,
        email,
        photoUrl,
        pushEnabled,
        message,
      ];
}

/// Менеджер стану профілю: синхронізує Firebase Auth, Cloud Firestore (`users/{uid}`),
/// хмарне сховище аватарів (`MediaStorageRepository`) та локальні налаштування.
class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit(
    this._auth,
    this._settings, [
    ProfileRepository? profileRepo,
    MediaStorageRepository? mediaStorage,
  ])  : _profileRepo = profileRepo ?? FirestoreProfileRepository(),
        _mediaStorage = mediaStorage,
        super(const ProfileState());

  final AuthRepository _auth;
  final SettingsRepository _settings;
  final ProfileRepository _profileRepo;
  final MediaStorageRepository? _mediaStorage;

  Future<void> load() async {
    final user = _auth.currentUser;
    final uid = user?.uid ?? 'demo_user';
    final name = user?.displayName?.trim() ?? '';
    final parts = name.isNotEmpty
        ? name.split(RegExp(r'\s+'))
        : [AppConstants.currentUser.firstName, AppConstants.currentUser.lastName];

    final initialFirst = parts.isNotEmpty ? parts.first : '';
    final initialLast = parts.length > 1 ? parts.sublist(1).join(' ') : '';
    final initialEmail = user?.email ?? AppConstants.currentUser.email;
    final initialPhoto = user?.photoURL ?? AppConstants.presetAvatarUrls.first;

    emit(ProfileState(
      firstName: initialFirst,
      lastName: initialLast,
      email: initialEmail,
      photoUrl: initialPhoto,
      pushEnabled: _settings.pushEnabled,
    ));

    try {
      final remote = await _profileRepo.fetchProfile(uid);
      if (remote != null && !isClosed) {
        emit(state.copyWith(
          firstName: remote.firstName.isNotEmpty ? remote.firstName : initialFirst,
          lastName: remote.lastName.isNotEmpty ? remote.lastName : initialLast,
          email: remote.email.isNotEmpty ? remote.email : initialEmail,
          photoUrl: remote.avatarUrl ?? initialPhoto,
          pushEnabled: remote.pushEnabled,
        ));
      } else if (user != null) {
        await _profileRepo.saveProfile(UserProfile(
          id: uid,
          firstName: initialFirst,
          lastName: initialLast,
          email: initialEmail,
          avatarUrl: initialPhoto,
          pushEnabled: _settings.pushEnabled,
        ));
      }
    } catch (_) {
      // Зберігаємо дані з FirebaseAuth / локальних налаштувань
    }
  }

  Future<void> saveProfile({
    required String firstName,
    required String lastName,
    String? photoUrl,
  }) async {
    emit(state.copyWith(status: ProfileStatus.saving));
    final cleanFirst = firstName.trim();
    final cleanLast = lastName.trim();
    final nextPhoto = photoUrl ?? state.photoUrl;
    final user = _auth.currentUser;
    final uid = user?.uid ?? 'demo_user';

    try {
      await _auth.updateDisplayName('$cleanFirst $cleanLast'.trim());
      if (photoUrl != null && !photoUrl.startsWith('data:')) {
        await _auth.updatePhotoURL(photoUrl);
      }
      await _profileRepo.saveProfile(UserProfile(
        id: uid,
        firstName: cleanFirst,
        lastName: cleanLast,
        email: user?.email ?? state.email,
        avatarUrl: nextPhoto,
        pushEnabled: state.pushEnabled,
      ));
      emit(state.copyWith(
        status: ProfileStatus.success,
        firstName: cleanFirst,
        lastName: cleanLast,
        photoUrl: nextPhoto,
        message: 'Дані профілю синхронізовано з Cloud Firestore!',
      ));
    } on AuthException catch (e) {
      emit(state.copyWith(status: ProfileStatus.failure, message: e.message));
    } catch (_) {
      emit(state.copyWith(
        status: ProfileStatus.failure,
        message: 'Не вдалося зберегти профіль',
      ));
    }
  }

  /// Завантажує файл аватара у хмарне сховище (Supabase / Firebase Storage) та оновлює Firestore.
  Future<String?> uploadAvatar({
    required Uint8List bytes,
    required String fileName,
    String? contentType,
  }) async {
    final storage = _mediaStorage;
    if (storage == null) return null;
    emit(state.copyWith(status: ProfileStatus.uploadingAvatar));
    final user = _auth.currentUser;
    final uid = user?.uid ?? 'demo_user';

    try {
      final url = await storage.uploadAvatar(
        userId: uid,
        bytes: bytes,
        fileName: fileName,
        contentType: contentType,
      );
      if (!url.startsWith('data:')) {
        await _auth.updatePhotoURL(url);
      }
      await _profileRepo.updateAvatarUrl(uid, url);
      emit(state.copyWith(
        status: ProfileStatus.success,
        photoUrl: url,
        message: 'Фото профілю завантажено у хмарне сховище!',
      ));
      return url;
    } on MediaStorageException catch (e) {
      emit(state.copyWith(status: ProfileStatus.failure, message: e.message));
      return null;
    } catch (e) {
      emit(state.copyWith(
        status: ProfileStatus.failure,
        message: 'Не вдалося завантажити фото: $e',
      ));
      return null;
    }
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    emit(state.copyWith(status: ProfileStatus.saving));
    try {
      await _auth.updatePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      emit(state.copyWith(
        status: ProfileStatus.success,
        message: 'Пароль успішно змінено',
      ));
    } on RequiresRecentLoginException catch (e) {
      emit(state.copyWith(
        status: ProfileStatus.requiresRelogin,
        message: e.message,
      ));
    } on AuthException catch (e) {
      emit(state.copyWith(status: ProfileStatus.failure, message: e.message));
    }
  }

  Future<void> setPushEnabled(bool value) async {
    await _settings.setPushEnabled(value);
    final uid = _auth.currentUser?.uid ?? 'demo_user';
    try {
      await _profileRepo.updatePushEnabled(uid, value);
    } catch (_) {}
    emit(state.copyWith(pushEnabled: value, status: ProfileStatus.idle));
  }
}
