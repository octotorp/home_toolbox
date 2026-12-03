import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'blocs/auth/auth_bloc.dart';
import 'blocs/locations/locations_cubit.dart';
import 'blocs/profile/profile_cubit.dart';
import 'blocs/tools/tools_cubit.dart';
import 'core/config/app_config.dart';
import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'repositories/auth_repository.dart';
import 'repositories/media_storage_repository.dart';
import 'repositories/profile_repository.dart';
import 'repositories/settings_repository.dart';
import 'repositories/tools_repository.dart';
import 'screens/auth/forgot_password_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/history/history_screen.dart';
import 'screens/home/home_dashboard_screen.dart';
import 'screens/locations/storage_locations_screen.dart';
import 'screens/profile/change_password_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/tools/tool_detail_screen.dart';
import 'screens/tools/tool_form_screen.dart';
import 'screens/tools/tools_list_screen.dart';
import 'services/analytics_service.dart';
import 'services/crashlytics_service.dart';

Future<void> main() async {
  await bootstrapApp();
}

/// Спільна точка ініціалізації застосунку для будь-якої конфігурації (dev / prod).
Future<void> bootstrapApp({AppConfig? config}) async {
  WidgetsFlutterBinding.ensureInitialized();

  AppConfig.current = config ?? AppConfig.fromEnvironment();
  AppConfig.current.log(
    'Запуск ${AppConfig.current.appName} | API: ${AppConfig.current.apiBaseUrl} | Banner: ${AppConfig.current.showEnvBanner}',
  );

  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } catch (e) {
    AppConfig.current.log('[Firebase] Ініціалізація в офлайн-режимі: $e');
  }

  AnalyticsService().initialize();
  CrashlyticsService().initialize();

  // Локальне сховище налаштувань (SharedPreferences) ініціалізується до runApp.
  final settings = await SettingsRepository.create();

  runApp(HomeToolboxApp(settingsRepository: settings));
}

class HomeToolboxApp extends StatefulWidget {
  final AuthRepository? authRepository;
  final ToolsRepository? toolsRepository;
  final ProfileRepository? profileRepository;
  final MediaStorageRepository? mediaStorageRepository;
  final SettingsRepository? settingsRepository;

  const HomeToolboxApp({
    super.key,
    this.authRepository,
    this.toolsRepository,
    this.profileRepository,
    this.mediaStorageRepository,
    this.settingsRepository,
  });

  @override
  State<HomeToolboxApp> createState() => _HomeToolboxAppState();
}

class _HomeToolboxAppState extends State<HomeToolboxApp> {
  late final AuthRepository _auth;
  late final ToolsRepository _tools;
  late final ProfileRepository _profile;
  late final MediaStorageRepository _mediaStorage;
  late final SettingsRepository _settings;

  @override
  void initState() {
    super.initState();
    _auth = widget.authRepository ?? FirebaseAuthRepository();
    _tools = widget.toolsRepository ?? FirestoreToolsRepository();
    _profile = widget.profileRepository ?? FirestoreProfileRepository();
    _mediaStorage =
        widget.mediaStorageRepository ?? AdaptiveMediaStorageRepository();
    _settings = widget.settingsRepository ?? SettingsRepository.memory();
  }

  String _getInitialRoute() {
    final screenQuery = Uri.base.queryParameters['screen'];
    if (screenQuery != null && screenQuery.isNotEmpty) {
      return screenQuery.startsWith('/') ? screenQuery : '/$screenQuery';
    }
    final fragment = Uri.base.fragment;
    if (fragment.isNotEmpty && fragment != '/') {
      return fragment.startsWith('/') ? fragment : '/$fragment';
    }
    return '/';
  }

  @override
  Widget build(BuildContext context) {
    final initialScreen = _getInitialRoute();

    // Репозиторії (Cloud Firestore, Storage, Auth) -> BLoC/Cubit (стан) -> віджети (UI)
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AuthRepository>.value(value: _auth),
        RepositoryProvider<ToolsRepository>.value(value: _tools),
        RepositoryProvider<ProfileRepository>.value(value: _profile),
        RepositoryProvider<MediaStorageRepository>.value(value: _mediaStorage),
        RepositoryProvider<SettingsRepository>.value(value: _settings),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (c) =>
                AuthBloc(c.read<AuthRepository>())..add(const AuthStarted()),
          ),
          BlocProvider(
            create: (c) => ToolsCubit(
              c.read<ToolsRepository>(),
              c.read<SettingsRepository>(),
              c.read<MediaStorageRepository>(),
            )..load(),
          ),
          BlocProvider(
            create: (c) => LocationsCubit(c.read<ToolsRepository>())..load(),
          ),
          BlocProvider(
            create: (c) => ProfileCubit(
              c.read<AuthRepository>(),
              c.read<SettingsRepository>(),
              c.read<ProfileRepository>(),
              c.read<MediaStorageRepository>(),
            )..load(),
          ),
        ],
        child: BlocListener<AuthBloc, AuthState>(
          listenWhen: (prev, next) =>
              prev.status != next.status &&
              next.status == AuthStatus.authenticated,
          listener: (context, state) {
            // При вході або зміні користувача перезавантажуємо дані з його колекцій Firestore
            context.read<ToolsCubit>().load();
            context.read<LocationsCubit>().load();
            context.read<ProfileCubit>().load();
          },
          child: MaterialApp(
            title: AppConfig.current.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            builder: (context, child) {
              final content = child ?? const SizedBox.shrink();
              if (!AppConfig.current.showEnvBanner) {
                return content;
              }
              return Banner(
                message: 'DEV',
                location: BannerLocation.topEnd,
                color: const Color(0xFFE65100),
                child: content,
              );
            },
            navigatorObservers: [
              if (AnalyticsService().analyticsObserver != null)
                AnalyticsService().analyticsObserver!,
            ],
            initialRoute: initialScreen,
            routes: {
              '/': (context) => const AuthGate(),
              '/login': (context) => LoginScreen(authRepository: _auth),
              '/register': (context) => RegisterScreen(authRepository: _auth),
              '/forgot': (context) =>
                  ForgotPasswordScreen(authRepository: _auth),
              '/home': (context) => const HomeDashboardScreen(),
              '/profile': (context) => ProfileScreen(authRepository: _auth),
              '/change_password': (context) =>
                  ChangePasswordScreen(authRepository: _auth),
              '/tools': (context) => const ToolsListScreen(),
              '/tool_detail': (context) =>
                  ToolDetailScreen(tool: AppConstants.mockTools[1]),
              '/tool_new': (context) => const ToolFormScreen(),
              '/locations': (context) => const StorageLocationsScreen(),
              '/history': (context) => const HistoryScreen(),
            },
          ),
        ),
      ),
    );
  }
}

/// Шлюз сесії: екран залежить від стану AuthBloc (Home / Login).
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      buildWhen: (prev, next) =>
          (prev.status == AuthStatus.authenticated) !=
          (next.status == AuthStatus.authenticated),
      builder: (context, state) {
        if (state.status == AuthStatus.authenticated) {
          return const HomeDashboardScreen();
        }
        return LoginScreen(authRepository: context.read<AuthRepository>());
      },
    );
  }
}
