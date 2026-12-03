import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_toolbox/blocs/locations/locations_cubit.dart';
import 'package:home_toolbox/blocs/tools/tools_cubit.dart';
import 'package:home_toolbox/core/theme/app_theme.dart';
import 'package:home_toolbox/main.dart';
import 'package:home_toolbox/repositories/auth_repository.dart';
import 'package:home_toolbox/repositories/media_storage_repository.dart';
import 'package:home_toolbox/repositories/settings_repository.dart';
import 'package:home_toolbox/repositories/tools_repository.dart';
import 'package:home_toolbox/screens/auth/login_screen.dart';
import 'package:home_toolbox/screens/locations/storage_locations_screen.dart';
import 'package:home_toolbox/screens/tools/tools_list_screen.dart';

void main() {
  testWidgets('HomeToolboxApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      HomeToolboxApp(
        toolsRepository: InMemoryToolsRepository(latency: Duration.zero),
        settingsRepository: SettingsRepository.memory(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Домашня комора'), findsOneWidget);
    expect(find.text('Увійти'), findsOneWidget);
  });

  testWidgets('Mobile navigation from ToolsListScreen to StorageLocationsScreen test',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final repo = InMemoryToolsRepository(latency: Duration.zero);
    final settings = SettingsRepository.memory();

    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<ToolsRepository>.value(value: repo),
          RepositoryProvider<SettingsRepository>.value(value: settings),
          RepositoryProvider<AuthRepository>.value(value: FirebaseAuthRepository()),
          RepositoryProvider<MediaStorageRepository>.value(
              value: FallbackMediaStorageRepository()),
        ],
        child: MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => ToolsCubit(repo, settings)..load()),
            BlocProvider(create: (_) => LocationsCubit(repo)..load()),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ToolsListScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.arrow_back), findsNothing);

    final locationsTab = find.text('Місця');
    expect(locationsTab, findsOneWidget);
    await tester.tap(locationsTab);
    await tester.pumpAndSettle();

    expect(find.byType(StorageLocationsScreen), findsOneWidget);
    expect(find.text('Місця зберігання'), findsOneWidget);
  });
}
