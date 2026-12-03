import 'package:flutter/material.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/primary_button.dart';
import '../../repositories/auth_repository.dart';
import '../../services/analytics_service.dart';

/// Екран зміни пароля авторизованого користувача (S-04, FR-05)
/// Інтегровано з Firebase Authentication updatePassword та обробкою requires-recent-login.
class ChangePasswordScreen extends StatefulWidget {
  final AuthRepository? authRepository;

  const ChangePasswordScreen({super.key, this.authRepository});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  late final AuthRepository _authRepository;
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _authRepository = widget.authRepository ?? FirebaseAuthRepository();
    AnalyticsService().logScreenView(screenName: 'ChangePasswordScreen');
  }

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String? _validateCurrentPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Введіть поточний пароль';
    }
    return null;
  }

  String? _validateNewPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Введіть новий пароль';
    }
    if (value.length < 6) {
      return 'Новий пароль повинен містити щонайменше 6 символів';
    }
    if (value == _currentPasswordController.text) {
      return 'Новий пароль має відрізнятися від поточного';
    }
    final hasLetter = RegExp(r'[a-zA-Zа-яА-ЯіїєґІЇЄҐ]').hasMatch(value);
    final hasDigit = RegExp(r'[0-9]').hasMatch(value);
    if (!hasLetter || !hasDigit) {
      return 'Пароль повинен містити літери та хоча б одну цифру';
    }
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Повторіть новий пароль';
    }
    if (value != _newPasswordController.text) {
      return 'Введені паролі не співпадають';
    }
    return null;
  }

  Future<void> _handleChangePassword() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);

    try {
      await _authRepository.updatePassword(
        currentPassword: _currentPasswordController.text,
        newPassword: _newPasswordController.text,
      );

      await AnalyticsService().logEvent(name: 'password_changed_success');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Пароль успішно оновлено у Firebase Auth!'),
          backgroundColor: Color(0xFF2E7D32),
          duration: Duration(seconds: 3),
        ),
      );

      Navigator.of(context).pop();
    } on RequiresRecentLoginException {
      if (!mounted) return;
      _showReauthDialog();
    } on AuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: const Color(0xFFBA1A1A),
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Помилка оновлення пароля: ${e.toString()}'),
          backgroundColor: const Color(0xFFBA1A1A),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// Діалог повторної автентифікації при виникненні requires-recent-login
  void _showReauthDialog() {
    final reauthController = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.security, color: Color(0xFFBA1A1A)),
            SizedBox(width: 8),
            Text('Повторна автентифікація'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Для захисту облікового запису Firebase вимагає підтвердження особи перед зміною пароля. Введіть пароль для підтвердження сесії:',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: reauthController,
              label: 'Поточний пароль',
              isPassword: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Скасувати'),
          ),
          ElevatedButton(
            onPressed: () async {
              final user = _authRepository.currentUser;
              final dialogNav = Navigator.of(dialogCtx);
              final messenger = ScaffoldMessenger.of(context);
              if (user?.email != null) {
                try {
                  await _authRepository.reauthenticate(
                    email: user!.email!,
                    password: reauthController.text,
                  );
                  if (!mounted) return;
                  dialogNav.pop();
                  // Повторна спроба зміни пароля
                  _handleChangePassword();
                } catch (e) {
                  messenger.showSnackBar(
                    SnackBar(content: Text('Помилка підтвердження: $e')),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Зміна пароля'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Container(
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFE2EBE9), width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Безпека облікового запису',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF191C1C),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Для зміни пароля підтвердіть поточний пароль та введіть новий пароль для захисту у Firebase Auth',
                        style: TextStyle(color: Color(0xFF6F7978)),
                      ),
                      const SizedBox(height: 24),

                      AppTextField(
                        controller: _currentPasswordController,
                        label: 'Поточний пароль',
                        hint: '••••••••',
                        prefixIcon: Icons.lock_clock_outlined,
                        isPassword: true,
                        validator: _validateCurrentPassword,
                      ),
                      const SizedBox(height: 16),

                      AppTextField(
                        controller: _newPasswordController,
                        label: 'Новий пароль',
                        hint: 'Не менше 6 символів, літери та цифри',
                        prefixIcon: Icons.lock_outline,
                        isPassword: true,
                        validator: _validateNewPassword,
                      ),
                      const SizedBox(height: 16),

                      AppTextField(
                        controller: _confirmPasswordController,
                        label: 'Підтвердження нового пароля',
                        hint: 'Повторіть новий пароль',
                        prefixIcon: Icons.lock_reset_outlined,
                        isPassword: true,
                        validator: _validateConfirmPassword,
                      ),
                      const SizedBox(height: 28),

                      PrimaryButton(
                        text: 'Оновити пароль',
                        isLoading: _isLoading,
                        onPressed: _handleChangePassword,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
