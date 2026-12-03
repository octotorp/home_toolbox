import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_toolbox/blocs/locations/locations_cubit.dart';
import 'package:home_toolbox/blocs/tools/tools_cubit.dart';
import 'package:home_toolbox/core/theme/app_theme.dart';
import 'package:home_toolbox/repositories/auth_repository.dart';
import 'package:home_toolbox/repositories/media_storage_repository.dart';
import 'package:home_toolbox/repositories/settings_repository.dart';
import 'package:home_toolbox/repositories/tools_repository.dart';
import 'package:home_toolbox/screens/tools/tools_list_screen.dart';

Widget _wrapWithProviders(Widget child, {ToolsRepository? repo}) {
  final toolsRepo = repo ?? InMemoryToolsRepository(latency: Duration.zero);
  final settings = SettingsRepository.memory();
  final auth = FirebaseAuthRepository();
  final media = FallbackMediaStorageRepository();

  return MultiRepositoryProvider(
    providers: [
      RepositoryProvider<ToolsRepository>.value(value: toolsRepo),
      RepositoryProvider<SettingsRepository>.value(value: settings),
      RepositoryProvider<AuthRepository>.value(value: auth),
      RepositoryProvider<MediaStorageRepository>.value(value: media),
    ],
    child: MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => ToolsCubit(toolsRepo, settings, media)..load()),
        BlocProvider(create: (_) => LocationsCubit(toolsRepo)..load()),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: child,
      ),
    ),
  );
}

void main() {
  testWidgets('ToolsListScreen widescreen displays catalog and supports edit navigation',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(_wrapWithProviders(const ToolsListScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Каталог інструментів'), findsOneWidget);
    expect(find.text('Дриль ударний Bosch GSB 13 RE'), findsWidgets);

    // Tap edit icon in detail panel to open ToolFormScreen
    final editIcon = find.byTooltip('Редагувати');
    expect(editIcon, findsOneWidget);
    await tester.tap(editIcon);
    await tester.pumpAndSettle();

    expect(find.text('Редагування інструмента'), findsOneWidget);

    // Update name and save via ToolFormBloc
    final nameField = find.byType(TextFormField).first;
    await tester.enterText(nameField, 'Дриль ударний Bosch PRO X');
    await tester.pump();

    final saveBtn = find.text('Зберегти зміни');
    await tester.ensureVisible(saveBtn);
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    expect(find.text('Дриль ударний Bosch PRO X'), findsWidgets);
  });
}
