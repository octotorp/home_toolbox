import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

import '../core/config/storage_config.dart';

/// Виняток завантаження/видалення медіафайлів у хмарному сховищі.
class MediaStorageException implements Exception {
  final String message;
  const MediaStorageException(this.message);

  @override
  String toString() => message;
}

/// Контракт репозиторію хмарного файлового сховища (завдання 8 та 9 ЛР №6).
abstract interface class MediaStorageRepository {
  String get providerName;

  Future<String> uploadToolPhoto({
    required String userId,
    required String toolId,
    required Uint8List bytes,
    required String fileName,
    String? contentType,
  });

  Future<String> uploadAvatar({
    required String userId,
    required Uint8List bytes,
    required String fileName,
    String? contentType,
  });

  Future<void> deleteByUrl(String url);
}

/// Реалізація хмарного сховища через REST API Supabase Storage з використанням бібліотеки Dio
/// (обʼєднує завдання 8b — Supabase Storage та завдання 9 — REST API через Dio з інтерсепторами).
class SupabaseStorageRepository implements MediaStorageRepository {
  SupabaseStorageRepository({
    String? supabaseUrl,
    String? supabaseAnonKey,
    String? bucket,
    Dio? dio,
  })  : _baseUrl = (supabaseUrl ?? StorageConfig.supabaseUrl)
            .trim()
            .replaceAll(RegExp(r'/+$'), ''),
        _anonKey = (supabaseAnonKey ?? StorageConfig.supabaseAnonKey).trim(),
        _bucket = bucket ?? StorageConfig.supabaseBucket,
        _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 10),
                receiveTimeout: const Duration(seconds: 25),
                headers: const {'Accept': 'application/json'},
              ),
            ) {
    _configureInterceptors();
  }

  final String _baseUrl;
  final String _anonKey;
  final String _bucket;
  final Dio _dio;

  @override
  String get providerName => 'Supabase Storage (Dio REST API)';

  void _configureInterceptors() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          options.headers['apikey'] = _anonKey;
          // Legacy anon JWT передається в Authorization: Bearer, а новий sb_publishable_ лише в apikey
          if (!_anonKey.startsWith('sb_publishable_')) {
            options.headers['Authorization'] = 'Bearer $_anonKey';
          }
          debugPrint('[Dio -> Supabase] ${options.method} ${options.uri}');
          handler.next(options);
        },
        onResponse: (response, handler) {
          debugPrint(
            '[Dio <- Supabase] ${response.statusCode} ${response.requestOptions.uri}',
          );
          handler.next(response);
        },
        onError: (DioException e, handler) {
          debugPrint(
            '[Dio Error] ${e.type} (${e.response?.statusCode}): ${e.message}',
          );
          handler.next(e);
        },
      ),
    );
  }

  String _sanitizeName(String raw) {
    final clean = raw.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return clean.isEmpty ? 'image.jpg' : clean;
  }

  String _resolveMime(String fileName, String? explicit) {
    if (explicit != null && explicit.startsWith('image/')) return explicit;
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  Future<String> _uploadObject({
    required String objectPath,
    required Uint8List bytes,
    required String fileName,
    String? contentType,
  }) async {
    if (bytes.lengthInBytes > 5 * 1024 * 1024) {
      throw const MediaStorageException(
        'Розмір файлу перевищує 5 МБ (обмеження специфікації ЛР №2).',
      );
    }

    final mime = _resolveMime(fileName, contentType);
    final uploadEndpoint = '$_baseUrl/storage/v1/object/$_bucket/$objectPath';
    final formData = FormData.fromMap({
      'cacheControl': '3600',
      'file': MultipartFile.fromBytes(
        bytes,
        filename: _sanitizeName(fileName),
        contentType: DioMediaType.parse(mime),
      ),
    });

    try {
      await _dio.post<dynamic>(
        uploadEndpoint,
        data: formData,
        options: Options(
          headers: const {'x-upsert': 'true'},
        ),
      );

      return '$_baseUrl/storage/v1/object/public/$_bucket/$objectPath';
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      final serverBody = e.response?.data?.toString() ?? '';
      if (status == 401 || status == 403 || serverBody.contains('row-level security')) {
        throw MediaStorageException(
          'Доступ до Supabase Storage заборонено ($status). Перевірте Storage Policies для bucket "images". $serverBody',
        );
      }
      if (status == 404 || serverBody.contains('Bucket not found')) {
        throw const MediaStorageException(
          'Bucket "images" не знайдено у Supabase Storage. Створіть публічний bucket з назвою "images".',
        );
      }
      if (serverBody.contains('Invalid JWT') || serverBody.contains('JWS') || serverBody.contains('signature')) {
        throw const MediaStorageException(
          'Некоректний ключ supabaseAnonKey у lib/core/config/storage_config.dart. Скопіюйте справжній anon/publishable key із Project Settings -> API Keys.',
        );
      }
      throw MediaStorageException(
        'Помилка завантаження файлу в Supabase Storage ($status): ${serverBody.isNotEmpty ? serverBody : (e.message ?? "мережевий збій")}',
      );
    }
  }

  @override
  Future<String> uploadToolPhoto({
    required String userId,
    required String toolId,
    required Uint8List bytes,
    required String fileName,
    String? contentType,
  }) {
    final ts = DateTime.now().millisecondsSinceEpoch;
    final safeName = _sanitizeName(fileName);
    final path = 'users/$userId/tools/$toolId/${ts}_$safeName';
    return _uploadObject(
      objectPath: path,
      bytes: bytes,
      fileName: fileName,
      contentType: contentType,
    );
  }

  @override
  Future<String> uploadAvatar({
    required String userId,
    required Uint8List bytes,
    required String fileName,
    String? contentType,
  }) {
    final ts = DateTime.now().millisecondsSinceEpoch;
    final safeName = _sanitizeName(fileName);
    final path = 'users/$userId/avatars/${ts}_$safeName';
    return _uploadObject(
      objectPath: path,
      bytes: bytes,
      fileName: fileName,
      contentType: contentType,
    );
  }

  @override
  Future<void> deleteByUrl(String url) async {
    final marker = '/storage/v1/object/public/$_bucket/';
    final idx = url.indexOf(marker);
    if (idx == -1) return;
    final objectPath = url.substring(idx + marker.length);
    try {
      await _dio.delete<dynamic>(
        '$_baseUrl/storage/v1/object/$_bucket/$objectPath',
      );
    } catch (e) {
      debugPrint('[SupabaseStorageRepository] Попередження видалення: $e');
    }
  }
}

/// Реалізація хмарного сховища через офіційний SDK Firebase Cloud Storage (варіант 8a).
class FirebaseStorageRepository implements MediaStorageRepository {
  FirebaseStorageRepository({FirebaseStorage? storage})
      : _explicitStorage = storage;

  final FirebaseStorage? _explicitStorage;

  @override
  String get providerName => 'Firebase Cloud Storage';

  FirebaseStorage get _storage =>
      _explicitStorage ?? FirebaseStorage.instance;

  String _resolveMime(String fileName, String? explicit) {
    if (explicit != null && explicit.startsWith('image/')) return explicit;
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  Future<String> _putBytes({
    required String path,
    required Uint8List bytes,
    required String fileName,
    String? contentType,
  }) async {
    if (bytes.lengthInBytes > 5 * 1024 * 1024) {
      throw const MediaStorageException(
        'Розмір файлу перевищує 5 МБ (обмеження специфікації ЛР №2).',
      );
    }
    try {
      final ref = _storage.ref().child(path);
      final metadata = SettableMetadata(
        contentType: _resolveMime(fileName, contentType),
      );
      await ref.putData(bytes, metadata);
      return await ref.getDownloadURL();
    } on FirebaseException catch (e) {
      throw MediaStorageException(
        'Помилка Firebase Storage (${e.code}): ${e.message ?? "перевірте Rules або тариф Blaze"}',
      );
    }
  }

  @override
  Future<String> uploadToolPhoto({
    required String userId,
    required String toolId,
    required Uint8List bytes,
    required String fileName,
    String? contentType,
  }) {
    final ts = DateTime.now().millisecondsSinceEpoch;
    final safe = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return _putBytes(
      path: 'users/$userId/tools/$toolId/${ts}_$safe',
      bytes: bytes,
      fileName: fileName,
      contentType: contentType,
    );
  }

  @override
  Future<String> uploadAvatar({
    required String userId,
    required Uint8List bytes,
    required String fileName,
    String? contentType,
  }) {
    final ts = DateTime.now().millisecondsSinceEpoch;
    final safe = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return _putBytes(
      path: 'users/$userId/avatars/${ts}_$safe',
      bytes: bytes,
      fileName: fileName,
      contentType: contentType,
    );
  }

  @override
  Future<void> deleteByUrl(String url) async {
    if (!url.contains('firebasestorage')) return;
    try {
      await _storage.refFromURL(url).delete();
    } catch (e) {
      debugPrint('[FirebaseStorageRepository] Помилка видалення файлу: $e');
    }
  }
}

/// Автономний локальний fallback-репозиторій для тестування та режиму без налаштованих ключів.
class FallbackMediaStorageRepository implements MediaStorageRepository {
  @override
  String get providerName => 'Локальний DataURL Fallback (офлайн-режим)';

  String _toDataUrl(Uint8List bytes, String fileName, String? contentType) {
    if (bytes.lengthInBytes > 5 * 1024 * 1024) {
      throw const MediaStorageException('Розмір файлу перевищує 5 МБ.');
    }
    final mime = (contentType != null && contentType.startsWith('image/'))
        ? contentType
        : (fileName.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg');
    final b64 = base64Encode(bytes);
    return 'data:$mime;base64,$b64';
  }

  @override
  Future<String> uploadToolPhoto({
    required String userId,
    required String toolId,
    required Uint8List bytes,
    required String fileName,
    String? contentType,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return _toDataUrl(bytes, fileName, contentType);
  }

  @override
  Future<String> uploadAvatar({
    required String userId,
    required Uint8List bytes,
    required String fileName,
    String? contentType,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return _toDataUrl(bytes, fileName, contentType);
  }

  @override
  Future<void> deleteByUrl(String url) async {}
}

/// Адаптивний фасад вибору провайдера хмарного сховища залежно від [StorageConfig].
class AdaptiveMediaStorageRepository implements MediaStorageRepository {
  AdaptiveMediaStorageRepository()
      : _delegate = _resolveDelegate();

  final MediaStorageRepository _delegate;

  static MediaStorageRepository _resolveDelegate() {
    if (StorageConfig.useFirebaseStorage && Firebase.apps.isNotEmpty) {
      return FirebaseStorageRepository();
    }
    if (StorageConfig.isSupabaseConfigured) {
      return SupabaseStorageRepository();
    }
    return FallbackMediaStorageRepository();
  }

  @override
  String get providerName => _delegate.providerName;

  @override
  Future<String> uploadToolPhoto({
    required String userId,
    required String toolId,
    required Uint8List bytes,
    required String fileName,
    String? contentType,
  }) =>
      _delegate.uploadToolPhoto(
        userId: userId,
        toolId: toolId,
        bytes: bytes,
        fileName: fileName,
        contentType: contentType,
      );

  @override
  Future<String> uploadAvatar({
    required String userId,
    required Uint8List bytes,
    required String fileName,
    String? contentType,
  }) =>
      _delegate.uploadAvatar(
        userId: userId,
        bytes: bytes,
        fileName: fileName,
        contentType: contentType,
      );

  @override
  Future<void> deleteByUrl(String url) => _delegate.deleteByUrl(url);
}
