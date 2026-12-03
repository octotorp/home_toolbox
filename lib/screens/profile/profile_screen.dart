import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../blocs/profile/profile_cubit.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_navigation_rail.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/remote_image_box.dart';
import '../../repositories/auth_repository.dart';
import '../../services/analytics_service.dart';
import '../../services/crashlytics_service.dart';
import '../auth/login_screen.dart';
import '../home/home_dashboard_screen.dart';
import '../locations/storage_locations_screen.dart';
import '../tools/tools_list_screen.dart';
import 'change_password_screen.dart';

/// Екран профілю користувача (S-12, FR-04).
/// Синхронізується з Firebase Auth, Cloud Firestore (`users/{uid}`) та хмарним сховищем аватарів.
class ProfileScreen extends StatefulWidget {
  final AuthRepository? authRepository;

  const ProfileScreen({super.key, this.authRepository});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final AuthRepository _authRepository;
  final _picker = ImagePicker();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _profileFormKey = GlobalKey<FormState>();
  final _passwordFormKey = GlobalKey<FormState>();

  String? _photoUrl;
  bool _isSavingProfile = false;
  bool _isChangingPassword = false;
  bool _pushNotificationsEnabled = true;
  final int _navIndex = 3;

  @override
  void initState() {
    super.initState();
    _authRepository = widget.authRepository ?? FirebaseAuthRepository();
    _loadUserData();
    AnalyticsService().logScreenView(screenName: 'ProfileScreen');
  }

  void _loadUserData() {
    ProfileState? profileState;
    try {
      profileState = context.read<ProfileCubit>().state;
    } catch (_) {}

    if (profileState != null && profileState.firstName.isNotEmpty) {
      _firstNameController.text = profileState.firstName;
      _lastNameController.text = profileState.lastName;
      _photoUrl = profileState.photoUrl;
      _pushNotificationsEnabled = profileState.pushEnabled;
      return;
    }

    final user = _authRepository.currentUser;
    if (user != null &&
        user.displayName != null &&
        user.displayName!.isNotEmpty) {
      final parts = user.displayName!.split(' ');
      _firstNameController.text = parts.first;
      _lastNameController.text =
          parts.length > 1 ? parts.sublist(1).join(' ') : '';
      _photoUrl = user.photoURL;
    } else {
      _firstNameController.text = AppConstants.currentUser.firstName;
      _lastNameController.text = AppConstants.currentUser.lastName;
      _photoUrl = AppConstants.presetAvatarUrls.first;
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    super.dispose();
  }

  void _onRailSelect(int index) {
    if (index == _navIndex) return;
    if (index == 0) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
            builder: (context) => const HomeDashboardScreen()),
      );
    } else if (index == 1) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (context) => const ToolsListScreen()),
      );
    } else if (index == 2) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
            builder: (context) => const StorageLocationsScreen()),
      );
    }
  }

  Future<void> _handleLogout() async {
    await _authRepository.signOut();
    await AnalyticsService().logEvent(name: 'user_logged_out');
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (context) => const LoginScreen()),
      (route) => false,
    );
  }

  Future<void> _handleSaveProfile() async {
    if (!_profileFormKey.currentState!.validate()) return;

    setState(() => _isSavingProfile = true);
    final first = _firstNameController.text.trim();
    final last = _lastNameController.text.trim();

    try {
      ProfileCubit? cubit;
      try {
        cubit = context.read<ProfileCubit>();
      } catch (_) {}

      if (cubit != null) {
        await cubit.saveProfile(
          firstName: first,
          lastName: last,
          photoUrl: _photoUrl,
        );
      } else {
        await _authRepository.updateDisplayName('$first $last'.trim());
        if (_photoUrl != null && !_photoUrl!.startsWith('data:')) {
          await _authRepository.updatePhotoURL(_photoUrl!);
        }
      }
      await AnalyticsService().logEvent(name: 'profile_updated');

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Дані профілю синхронізовано з Firebase Auth та Cloud Firestore!'),
          backgroundColor: Color(0xFF2E7D32),
        ),
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(e.message), backgroundColor: const Color(0xFFBA1A1A)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Помилка збереження: $e'),
            backgroundColor: const Color(0xFFBA1A1A)),
      );
    } finally {
      if (mounted) setState(() => _isSavingProfile = false);
    }
  }

  Future<void> _handleUpdatePassword() async {
    if (!_passwordFormKey.currentState!.validate()) return;

    setState(() => _isChangingPassword = true);
    try {
      await _authRepository.updatePassword(
        currentPassword: _currentPasswordController.text,
        newPassword: _newPasswordController.text,
      );
      if (!mounted) return;
      _currentPasswordController.clear();
      _newPasswordController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Пароль успішно змінено в обліковому записі!'),
          backgroundColor: Color(0xFF2E7D32),
        ),
      );
    } on RequiresRecentLoginException {
      if (!mounted) return;
      _showReauthDialog();
    } on AuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(e.message), backgroundColor: const Color(0xFFBA1A1A)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Помилка: $e'),
            backgroundColor: const Color(0xFFBA1A1A)),
      );
    } finally {
      if (mounted) setState(() => _isChangingPassword = false);
    }
  }

  void _showReauthDialog() {
    final reauthController = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Повторний вхід'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
                'Зміна пароля вимагає підтвердження сесії. Введіть поточний пароль:'),
            const SizedBox(height: 12),
            AppTextField(
              controller: reauthController,
              label: 'Поточний пароль',
              isPassword: true,
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Скасувати')),
          ElevatedButton(
            onPressed: () async {
              final user = _authRepository.currentUser;
              final dialogNav = Navigator.of(ctx);
              final messenger = ScaffoldMessenger.of(context);
              if (user?.email != null) {
                try {
                  await _authRepository.reauthenticate(
                    email: user!.email!,
                    password: reauthController.text,
                  );
                  if (!mounted) return;
                  dialogNav.pop();
                  _handleUpdatePassword();
                } catch (e) {
                  messenger.showSnackBar(
                    SnackBar(content: Text('Не вдалося підтвердити особу: $e')),
                  );
                }
              }
            },
            child: const Text('Підтвердити'),
          ),
        ],
      ),
    );
  }

  /// Завантаження власного зображення з пристрою у хмарне сховище (FR-04, завдання 8)
  Future<void> _pickAndUploadAvatar(
    BuildContext bottomSheetContext,
    void Function(String url) onUploaded,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(bottomSheetContext);
    ProfileCubit? cubit;
    try {
      cubit = context.read<ProfileCubit>();
    } catch (_) {}

    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        imageQuality: 85,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (bytes.lengthInBytes > 5 * 1024 * 1024) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Розмір файлу не може перевищувати 5 МБ.'),
            backgroundColor: Color(0xFFBA1A1A),
          ),
        );
        return;
      }

      if (cubit != null) {
        final uploadedUrl = await cubit.uploadAvatar(
          bytes: bytes,
          fileName: picked.name,
          contentType: picked.mimeType,
        );
        if (uploadedUrl != null && mounted) {
          onUploaded(uploadedUrl);
          nav.pop();
          messenger.showSnackBar(
            const SnackBar(
              content:
                  Text('Фото профілю завантажено у хмарне сховище та збережено!'),
              backgroundColor: Color(0xFF2E7D32),
            ),
          );
        } else if (cubit.state.message != null) {
          messenger.showSnackBar(
            SnackBar(
              content: Text(cubit.state.message!),
              backgroundColor: const Color(0xFFBA1A1A),
            ),
          );
        }
      }
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Помилка вибору фото: $e'),
          backgroundColor: const Color(0xFFBA1A1A),
        ),
      );
    }
  }

  /// Діалог вибору фотографії профілю: завантаження файлу з пристрою, готові аватари або HTTPS URL
  void _openAvatarPicker() {
    final urlController = TextEditingController(text: _photoUrl ?? '');
    String previewUrl = urlController.text;
    bool isUploadingFile = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (bottomSheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 24,
                bottom: MediaQuery.of(bottomSheetContext).viewInsets.bottom + 24,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 620),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Вибір фотографії профілю',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () =>
                              Navigator.of(bottomSheetContext).pop(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Завантажте файл із пристрою (JPEG/PNG до 5 МБ) або оберіть готовий аватар:',
                      style: TextStyle(fontSize: 13, color: Color(0xFF52605E)),
                    ),
                    const SizedBox(height: 14),

                    OutlinedButton.icon(
                      onPressed: isUploadingFile
                          ? null
                          : () async {
                              setModalState(() => isUploadingFile = true);
                              await _pickAndUploadAvatar(bottomSheetContext,
                                  (url) {
                                if (mounted) {
                                  setState(() => _photoUrl = url);
                                }
                              });
                              if (bottomSheetContext.mounted) {
                                setModalState(() => isUploadingFile = false);
                              }
                            },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primaryTeal,
                        side: const BorderSide(color: AppTheme.primaryTeal),
                        minimumSize: const Size.fromHeight(46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: isUploadingFile
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.cloud_upload_outlined),
                      label: Text(isUploadingFile
                          ? 'Завантаження у хмарне сховище...'
                          : 'Завантажити фото з пристрою (у хмару)'),
                    ),
                    const SizedBox(height: 16),

                    const Text(
                      'Готові зображення:',
                      style:
                          TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 72,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: AppConstants.presetAvatarUrls.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (context, index) {
                          final preset = AppConstants.presetAvatarUrls[index];
                          final isSelected = previewUrl == preset;
                          return GestureDetector(
                            onTap: () {
                              setModalState(() {
                                previewUrl = preset;
                                urlController.text = preset;
                              });
                            },
                            child: Container(
                              width: 68,
                              height: 68,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSelected
                                      ? AppTheme.primaryTeal
                                      : Colors.transparent,
                                  width: 3,
                                ),
                              ),
                              child: ClipOval(
                                child: RemoteImageBox(
                                  imageUrl: preset,
                                  fit: BoxFit.cover,
                                  fallback: const Icon(Icons.person),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),

                    const Text(
                      'Або введіть власне HTTPS-посилання:',
                      style:
                          TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: urlController,
                            decoration: const InputDecoration(
                              hintText: 'https://example.com/avatar.jpg',
                              prefixIcon: Icon(Icons.link),
                              isDense: true,
                            ),
                            onChanged: (val) {
                              setModalState(() {
                                previewUrl = val.trim();
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFFD1EAE5),
                            border: Border.all(color: const Color(0xFFB0CCC6)),
                          ),
                          child: ClipOval(
                            child: RemoteImageBox(
                              imageUrl: previewUrl,
                              fit: BoxFit.cover,
                              fallback: const Icon(Icons.person, size: 24),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    PrimaryButton(
                      text: 'Зберегти посилання',
                      onPressed: () {
                        if (previewUrl.isNotEmpty &&
                            !previewUrl.startsWith('https://') &&
                            !previewUrl.startsWith('data:image/')) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text(
                                    'Посилання повинно починатися з https://')),
                          );
                          return;
                        }
                        setState(() {
                          _photoUrl =
                              previewUrl.isNotEmpty ? previewUrl : null;
                        });
                        if (_photoUrl != null) {
                          _handleSaveProfile();
                        }
                        Navigator.of(bottomSheetContext).pop();
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _triggerCrashlyticsTest() async {
    await CrashlyticsService().simulateTestError(fatal: false);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
            'Тестову нефатальну помилку згенеровано та передано у Crashlytics!'),
        backgroundColor: Color(0xFF006A6A),
        duration: Duration(seconds: 4),
      ),
    );
  }

  Widget _buildAvatarWidget() {
    final fallbackLetter = Center(
      child: Text(
        _firstNameController.text.isNotEmpty
            ? _firstNameController.text[0]
            : 'В',
        style: const TextStyle(
          fontSize: 44,
          fontWeight: FontWeight.bold,
          color: Color(0xFF191C1C),
        ),
      ),
    );

    return GestureDetector(
      onTap: _openAvatarPicker,
      child: Stack(
        children: [
          Container(
            width: 104,
            height: 104,
            decoration: const BoxDecoration(
              color: Color(0xFFD1EAE5),
              shape: BoxShape.circle,
            ),
            child: ClipOval(
              child: RemoteImageBox(
                imageUrl: _photoUrl,
                width: 104,
                height: 104,
                fit: BoxFit.cover,
                fallback: fallbackLetter,
              ),
            ),
          ),
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(
                color: AppTheme.primaryTeal,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.camera_alt_outlined,
                color: Colors.white,
                size: 18,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _onPushChanged(bool val) async {
    setState(() => _pushNotificationsEnabled = val);
    try {
      await context.read<ProfileCubit>().setPushEnabled(val);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWidescreen = constraints.maxWidth >= 850;
        if (isWidescreen) {
          return _buildWidescreenLayout(context);
        }
        return _buildMobileLayout(context);
      },
    );
  }

  // --- 1. АЛЬБОМНИЙ / ВЕБ / ДЕСКТОПНИЙ МАКЕТ ---
  Widget _buildWidescreenLayout(BuildContext context) {
    final user = _authRepository.currentUser;
    final userEmail = user?.email ?? AppConstants.currentUser.email;

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Row(
          children: [
            AppNavigationRail(
              selectedIndex: 3,
              onDestinationSelected: _onRailSelect,
            ),
            Expanded(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 40, vertical: 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Профіль користувача',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF191C1C),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: _triggerCrashlyticsTest,
                          icon: const Icon(Icons.bug_report_outlined,
                              color: Color(0xFFBA1A1A)),
                          label: const Text(
                            'Тест Crashlytics',
                            style: TextStyle(color: Color(0xFFBA1A1A)),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFFBA1A1A)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(28),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border:
                                  Border.all(color: const Color(0xFFE2EBE9)),
                            ),
                            child: Form(
                              key: _profileFormKey,
                              child: Column(
                                children: [
                                  _buildAvatarWidget(),
                                  const SizedBox(height: 8),
                                  TextButton(
                                    onPressed: _openAvatarPicker,
                                    child: const Text(
                                        'Змінити фото (Хмара / HTTPS URL)'),
                                  ),
                                  const SizedBox(height: 16),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: AppTextField(
                                          controller: _firstNameController,
                                          label: "Ім'я",
                                          validator: (v) =>
                                              (v == null || v.trim().isEmpty)
                                                  ? "Введіть ім'я"
                                                  : null,
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: AppTextField(
                                          controller: _lastNameController,
                                          label: 'Прізвище',
                                          validator: (v) =>
                                              (v == null || v.trim().isEmpty)
                                                  ? 'Введіть прізвище'
                                                  : null,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  TextFormField(
                                    initialValue: userEmail,
                                    readOnly: true,
                                    decoration: const InputDecoration(
                                      labelText:
                                          'Електронна пошта (Firebase Auth ID)',
                                      prefixIcon: Icon(
                                          Icons.verified_user_outlined,
                                          color: AppTheme.primaryTeal),
                                      filled: true,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Material(
                                    color: Colors.transparent,
                                    child: SwitchListTile(
                                      title: const Text(
                                          'Сповіщення про термін позики'),
                                      subtitle: const Text(
                                          'Синхронізується з Cloud Firestore',
                                          style: TextStyle(fontSize: 12)),
                                      value: _pushNotificationsEnabled,
                                      activeThumbColor: AppTheme.primaryTeal,
                                      onChanged: _onPushChanged,
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  PrimaryButton(
                                    text: 'Зберегти зміни',
                                    isLoading: _isSavingProfile,
                                    onPressed: _handleSaveProfile,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(28),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border:
                                  Border.all(color: const Color(0xFFE2EBE9)),
                            ),
                            child: Form(
                              key: _passwordFormKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text(
                                        'Зміна пароля',
                                        style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold),
                                      ),
                                      TextButton(
                                        onPressed: () {
                                          Navigator.of(context).push(
                                            MaterialPageRoute<void>(
                                              builder: (_) =>
                                                  ChangePasswordScreen(
                                                      authRepository:
                                                          _authRepository),
                                            ),
                                          );
                                        },
                                        child: const Text('Окремий екран →'),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  AppTextField(
                                    controller: _currentPasswordController,
                                    label: 'Поточний пароль',
                                    isPassword: true,
                                    validator: (v) => (v == null || v.isEmpty)
                                        ? 'Введіть поточний пароль'
                                        : null,
                                  ),
                                  const SizedBox(height: 16),
                                  AppTextField(
                                    controller: _newPasswordController,
                                    label: 'Новий пароль',
                                    isPassword: true,
                                    validator: (v) {
                                      if (v == null || v.length < 6) {
                                        return 'Мінімум 6 символів';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 24),
                                  PrimaryButton(
                                    text: 'Оновити пароль',
                                    isLoading: _isChangingPassword,
                                    onPressed: _handleUpdatePassword,
                                  ),
                                  const SizedBox(height: 28),
                                  const Divider(),
                                  const SizedBox(height: 12),
                                  OutlinedButton.icon(
                                    onPressed: _handleLogout,
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: const Color(0xFFA82222),
                                      side: const BorderSide(
                                          color: Color(0xFFA82222), width: 1.5),
                                      minimumSize: const Size.fromHeight(48),
                                    ),
                                    icon: const Icon(Icons.logout_rounded,
                                        size: 20),
                                    label: const Text(
                                      'Вийти з акаунта',
                                      style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- 2. МОБІЛЬНИЙ ПОРТРЕТНИЙ МАКЕТ ---
  Widget _buildMobileLayout(BuildContext context) {
    final user = _authRepository.currentUser;
    final userEmail = user?.email ?? AppConstants.currentUser.email;

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Профіль'),
        actions: [
          IconButton(
            tooltip: 'Тест Crashlytics',
            icon: const Icon(Icons.bug_report_outlined,
                color: Color(0xFFBA1A1A)),
            onPressed: _triggerCrashlyticsTest,
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: _buildAvatarWidget()),
              const SizedBox(height: 6),
              Center(
                child: TextButton(
                  onPressed: _openAvatarPicker,
                  child: const Text('Змінити фото (Хмара / HTTPS URL)'),
                ),
              ),
              const SizedBox(height: 16),
              Form(
                key: _profileFormKey,
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: AppTextField(
                            controller: _firstNameController,
                            label: "Ім'я",
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? "Введіть ім'я"
                                : null,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: AppTextField(
                            controller: _lastNameController,
                            label: 'Прізвище',
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Введіть прізвище'
                                : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      initialValue: userEmail,
                      readOnly: true,
                      decoration: const InputDecoration(
                        labelText: 'Електронна пошта',
                        prefixIcon: Icon(Icons.verified_user_outlined,
                            color: AppTheme.primaryTeal),
                        filled: true,
                      ),
                    ),
                    const SizedBox(height: 16),
                    PrimaryButton(
                      text: 'Зберегти дані профілю',
                      isLoading: _isSavingProfile,
                      onPressed: _handleSaveProfile,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              Form(
                key: _passwordFormKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Змінити пароль',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ChangePasswordScreen(
                                    authRepository: _authRepository),
                              ),
                            );
                          },
                          child: const Text('Детальніше →'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      controller: _currentPasswordController,
                      label: 'Поточний пароль',
                      isPassword: true,
                      validator: (v) => (v == null || v.isEmpty)
                          ? 'Введіть поточний пароль'
                          : null,
                    ),
                    const SizedBox(height: 14),
                    AppTextField(
                      controller: _newPasswordController,
                      label: 'Новий пароль',
                      isPassword: true,
                      validator: (v) => (v == null || v.length < 6)
                          ? 'Мінімум 6 символів'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    PrimaryButton(
                      text: 'Оновити пароль',
                      isLoading: _isChangingPassword,
                      onPressed: _handleUpdatePassword,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              Material(
                color: Colors.transparent,
                child: SwitchListTile(
                  title: const Text('Push-сповіщення'),
                  subtitle: const Text('Синхронізується з Cloud Firestore',
                      style: TextStyle(fontSize: 12)),
                  value: _pushNotificationsEnabled,
                  activeThumbColor: AppTheme.primaryTeal,
                  onChanged: _onPushChanged,
                ),
              ),
              const SizedBox(height: 20),
              TextButton.icon(
                onPressed: _handleLogout,
                icon: const Icon(Icons.logout_rounded,
                    color: Color(0xFFA82222), size: 20),
                label: const Text(
                  'Вийти з акаунта',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFA82222),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _navIndex,
        onDestinationSelected: (index) {
          if (index == _navIndex) return;
          if (index == 0) {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute<void>(
                  builder: (context) => const HomeDashboardScreen()),
            );
          } else if (index == 1) {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute<void>(
                  builder: (context) => const ToolsListScreen()),
            );
          } else if (index == 2) {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute<void>(
                  builder: (context) => const StorageLocationsScreen()),
            );
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Головна',
          ),
          NavigationDestination(
            icon: Icon(Icons.handyman_outlined),
            selectedIcon: Icon(Icons.handyman),
            label: 'Інструменти',
          ),
          NavigationDestination(
            icon: Icon(Icons.location_on_outlined),
            selectedIcon: Icon(Icons.location_on),
            label: 'Місця',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Профіль',
          ),
        ],
      ),
    );
  }
}
