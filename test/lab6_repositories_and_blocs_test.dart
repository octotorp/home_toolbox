import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_toolbox/blocs/history/history_cubit.dart';
import 'package:home_toolbox/blocs/load_status.dart';
import 'package:home_toolbox/blocs/locations/locations_cubit.dart';
import 'package:home_toolbox/blocs/profile/profile_cubit.dart';
import 'package:home_toolbox/blocs/tools/tool_form_bloc.dart';
import 'package:home_toolbox/blocs/tools/tools_cubit.dart';
import 'package:home_toolbox/models/storage_location.dart';
import 'package:home_toolbox/models/tool_item.dart';
import 'package:home_toolbox/models/usage_record.dart';
import 'package:home_toolbox/models/user_profile.dart';
import 'package:home_toolbox/repositories/auth_repository.dart';
import 'package:home_toolbox/repositories/media_storage_repository.dart';
import 'package:home_toolbox/repositories/profile_repository.dart';
import 'package:home_toolbox/repositories/settings_repository.dart';
import 'package:home_toolbox/repositories/tools_repository.dart';

class _FakeHttpAdapter implements HttpClientAdapter {
  _FakeHttpAdapter({this.statusCode = 200});

  final int statusCode;
  RequestOptions? lastRequest;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
    if (requestStream != null) {
      await requestStream.drain<void>();
    }
    return ResponseBody.fromString(
      jsonEncode({'Key': 'images/test.jpg'}),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('Models Firestore Serialization', () {
    test('ToolItem toPlainMap and fromMap round-trip', () {
      const tool = ToolItem(
        id: 't_100',
        name: 'Перфоратор Makita HR2470',
        category: 'Електроінструмент',
        location: 'Гараж · стелаж А',
        condition: 'Відмінний',
        status: ToolStatus.loaned,
        loanedTo: 'Сусід Андрій',
        loanedDate: '03.12.2026',
        expectedReturnDate: '7 днів',
        description: 'Трирежимний перфоратор 780 Вт',
        serialNumber: 'MKT-2470',
        purchaseDate: '12.05.2024',
        notes: 'У кейсі зі свердлами',
        photoUrl: 'https://example.com/makita.jpg',
      );

      final restored = ToolItem.fromMap(tool.toPlainMap(), id: tool.id);
      expect(restored, equals(tool));
      expect(restored.photoUrl, 'https://example.com/makita.jpg');
    });

    test('StorageLocation toPlainMap and fromMap round-trip', () {
      const loc = StorageLocation(
        id: 'loc_9',
        title: 'Майстерня',
        subtitle: 'Другий поверх, шафа №2',
      );
      final restored = StorageLocation.fromMap(loc.toPlainMap(), id: loc.id);
      expect(restored, equals(loc));
    });

    test('UsageRecord toPlainMap and fromMap round-trip', () {
      final now = DateTime(2026, 12, 3, 18, 45);
      final record = UsageRecord(
        id: 'h_99',
        toolId: 't_100',
        toolName: 'Перфоратор Makita',
        action: UsageAction.returned,
        details: 'Повернув сусід Андрій',
        conditionAfter: 'Добрий',
        timestamp: now,
      );
      final restored = UsageRecord.fromMap(record.toPlainMap(), id: record.id);
      expect(restored, equals(record));
    });

    test('UserProfile fromMap parses fields correctly', () {
      final profile = UserProfile.fromMap(const {
        'firstName': 'Владислав',
        'lastName': 'Прокопів',
        'email': 'vlad@example.com',
        'avatarUrl': 'https://example.com/avatar.png',
        'pushEnabled': false,
      }, id: 'uid_22');
      expect(profile.id, 'uid_22');
      expect(profile.fullName, 'Владислав Прокопів');
      expect(profile.pushEnabled, isFalse);
    });
  });

  group('Dio SupabaseStorageRepository REST API Tests', () {
    test('uploads bytes via Dio with apikey & Bearer headers and builds public URL', () async {
      final adapter = _FakeHttpAdapter(statusCode: 200);
      final dio = Dio()..httpClientAdapter = adapter;
      final repo = SupabaseStorageRepository(
        supabaseUrl: 'https://demo.supabase.co',
        supabaseAnonKey: 'anon-test-key',
        bucket: 'images',
        dio: dio,
      );

      final url = await repo.uploadToolPhoto(
        userId: 'user_1',
        toolId: 'tool_5',
        bytes: Uint8List.fromList([1, 2, 3, 4]),
        fileName: 'drill.png',
      );

      expect(adapter.lastRequest, isNotNull);
      expect(adapter.lastRequest!.method, 'POST');
      expect(adapter.lastRequest!.headers['apikey'], 'anon-test-key');
      expect(
        adapter.lastRequest!.headers['Authorization'],
        'Bearer anon-test-key',
      );
      expect(
        adapter.lastRequest!.uri.toString(),
        contains('https://demo.supabase.co/storage/v1/object/images/users/user_1/tools/tool_5/'),
      );
      expect(
        url,
        startsWith('https://demo.supabase.co/storage/v1/object/public/images/users/user_1/tools/tool_5/'),
      );
    });

    test('maps 403 RLS error into readable MediaStorageException', () async {
      final adapter = _FakeHttpAdapter(statusCode: 403);
      final dio = Dio()..httpClientAdapter = adapter;
      final repo = SupabaseStorageRepository(
        supabaseUrl: 'https://demo.supabase.co',
        supabaseAnonKey: 'anon-test-key',
        dio: dio,
      );

      await expectLater(
        repo.uploadAvatar(
          userId: 'u1',
          bytes: Uint8List.fromList([1, 2, 3]),
          fileName: 'avatar.jpg',
        ),
        throwsA(isA<MediaStorageException>()),
      );
    });
  });

  group('BLoC & Cubit State Management Tests', () {
    test('ToolFormBloc uploads photo, saves tool in repository, and emits ToolFormSuccess', () async {
      final toolsRepo = InMemoryToolsRepository(latency: Duration.zero);
      final storageRepo = FallbackMediaStorageRepository();
      final authRepo = FirebaseAuthRepository();

      final bloc = ToolFormBloc(
        toolsRepository: toolsRepo,
        mediaStorage: storageRepo,
        authRepository: authRepo,
      );

      final emitted = <ToolFormState>[];
      final sub = bloc.stream.listen(emitted.add);

      bloc.add(ToolFormPhotoSelected(
        bytes: Uint8List.fromList([10, 20, 30, 40]),
        fileName: 'saw.png',
        mimeType: 'image/png',
      ));
      bloc.add(const ToolFormSubmitted(
        name: 'Пила шабельна Bosch',
        category: 'Електроінструмент',
        location: 'Гараж · стелаж Б',
        condition: 'Відмінний',
        description: 'Потужна шабельна пила для дерева та металу',
      ));

      await Future<void>.delayed(const Duration(milliseconds: 400));
      await sub.cancel();

      expect(emitted.any((s) => s is ToolFormUploadingPhoto), isTrue);
      expect(emitted.any((s) => s is ToolFormSubmitting), isTrue);
      expect(emitted.last, isA<ToolFormSuccess>());

      final success = emitted.last as ToolFormSuccess;
      expect(success.savedTool.name, 'Пила шабельна Bosch');
      expect(success.savedTool.photoUrl, startsWith('data:image/png;base64,'));

      final allTools = await toolsRepo.fetchTools();
      expect(allTools.any((t) => t.name == 'Пила шабельна Bosch'), isTrue);

      await bloc.close();
    });

    test('ToolsCubit loads, filters, loans, returns with conditionAfter, and deletes', () async {
      final repo = InMemoryToolsRepository(latency: Duration.zero);
      final settings = SettingsRepository.memory();
      final cubit = ToolsCubit(repo, settings);

      await cubit.load();
      expect(cubit.state.status, LoadStatus.loaded);
      expect(cubit.state.tools.isNotEmpty, isTrue);

      final firstTool = cubit.state.tools.firstWhere(
        (t) => t.status == ToolStatus.available,
      );

      await cubit.loanTool(firstTool, 'Тарас', '5');
      final loaned = cubit.state.tools.firstWhere((t) => t.id == firstTool.id);
      expect(loaned.status, ToolStatus.loaned);
      expect(loaned.loanedTo, 'Тарас');

      await cubit.returnTool(loaned, conditionAfter: 'Потребує ремонту');
      final returned = cubit.state.tools.firstWhere((t) => t.id == firstTool.id);
      expect(returned.status, ToolStatus.inRepair);
      expect(returned.loanedTo, isNull);

      await cubit.deleteTool(returned);
      expect(cubit.state.tools.any((t) => t.id == returned.id), isFalse);

      await cubit.close();
    });

    test('LocationsCubit and HistoryCubit load and update', () async {
      final repo = InMemoryToolsRepository(latency: Duration.zero);
      final locCubit = LocationsCubit(repo);
      final histCubit = HistoryCubit(repo);

      await locCubit.load();
      await histCubit.load();
      expect(locCubit.state.locations.length, 4);
      expect(histCubit.state.records.isNotEmpty, isTrue);

      await locCubit.save(
        const StorageLocation(id: 'loc_new', title: 'Мансарда', subtitle: 'Коробка 3'),
        isNew: true,
      );
      expect(locCubit.state.locations.any((l) => l.title == 'Мансарда'), isTrue);

      await locCubit.close();
      await histCubit.close();
    });

    test('ProfileCubit saves profile and uploads avatar to repository', () async {
      final auth = FirebaseAuthRepository();
      final settings = SettingsRepository.memory();
      final profileRepo = InMemoryProfileRepository();
      final storage = FallbackMediaStorageRepository();

      final cubit = ProfileCubit(auth, settings, profileRepo, storage);
      await cubit.load();

      await cubit.saveProfile(firstName: 'Олег', lastName: 'Коваль');
      expect(cubit.state.firstName, 'Олег');
      expect(cubit.state.lastName, 'Коваль');

      final uploaded = await cubit.uploadAvatar(
        bytes: Uint8List.fromList([7, 8, 9]),
        fileName: 'me.jpg',
      );
      expect(uploaded, startsWith('data:image/jpeg;base64,'));
      expect(cubit.state.photoUrl, uploaded);

      await cubit.close();
    });
  });
}
