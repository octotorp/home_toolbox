import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/primary_button.dart';
import '../../repositories/auth_repository.dart';
import '../../services/analytics_service.dart';
import '../home/home_dashboard_screen.dart';

/// Екран реєстрації нового користувача (S-02, FR-01, image2.png)
/// Інтегровано з Firebase Authentication, валідацією полів форми та обробкою серверних винятків.
class RegisterScreen extends StatefulWidget {
  final AuthRepository? authRepository;

  const RegisterScreen({super.key, this.authRepository});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  late final AuthRepository _authRepository;
  final _firstNameController = TextEditingController(text: 'Влад');
  final _lastNameController = TextEditingController(text: 'Прокопів');
  final _emailController = TextEditingController(text: 'vlad@example.com');
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _authRepository = widget.authRepository ?? FirebaseAuthRepository();
    AnalyticsService().logScreenView(screenName: 'RegisterScreen');
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // --- Валідатори форми згідно з п. 5 методичних вказівок ---
  String? _validateName(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return "Введіть $fieldName (обовʼязкове поле)";
    }
    if (value.trim().length < 2) {
      return "$fieldName має містити щонайменше 2 символи";
    }
    return null;
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Введіть адресу електронної пошти';
    }
    final emailRegex = RegExp(r'^[\w\.-]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value.trim())) {
      return 'Некоректний формат email (приклад: name@domain.com)';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Введіть пароль';
    }
    if (value.length < 6) {
      return 'Пароль повинен містити щонайменше 6 символів';
    }
    // Перевірка наявності хоча б однієї літери та однієї цифри
    final hasLetter = RegExp(r'[a-zA-Zа-яА-ЯіїєґІЇЄҐ]').hasMatch(value);
    final hasDigit = RegExp(r'[0-9]').hasMatch(value);
    if (!hasLetter || !hasDigit) {
      return 'Пароль повинен містити літери та хоча б одну цифру';
    }
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Підтвердіть пароль';
    }
    if (value != _passwordController.text) {
      return 'Паролі не співпадають';
    }
    return null;
  }

  Future<void> _handleRegister() async {
    // 1. Локальна перевірка валідності форми
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);

    try {
      final fullName = '${_firstNameController.text.trim()} ${_lastNameController.text.trim()}';

      // 2. Виклик методу реєстрації у репозиторії Firebase Auth
      await _authRepository.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        displayName: fullName,
      );

      // 3. Відстеження події аналітики
      await AnalyticsService().logSignUp(method: 'email/password');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Обліковий запис успішно створено для $fullName!'),
          backgroundColor: const Color(0xFF2E7D32),
          duration: const Duration(seconds: 2),
        ),
      );

      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (context) => const HomeDashboardScreen(),
        ),
      );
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
          content: Text('Помилка реєстрації: ${e.toString()}'),
          backgroundColor: const Color(0xFFBA1A1A),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackgroundColor,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Реєстрація',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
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
                        'Створення облікового запису',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF191C1C),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Заповніть форму для реєстрації у системі',
                        style: TextStyle(
                          fontSize: 14,
                          color: Color(0xFF52605E),
                        ),
                      ),
                      const SizedBox(height: 24),
                      AppTextField(
                        controller: _firstNameController,
                        label: "Ім'я",
                        prefixIcon: Icons.person_outline,
                        validator: (v) => _validateName(v, "ім'я"),
                      ),
                      const SizedBox(height: 16),
                      AppTextField(
                        controller: _lastNameController,
                        label: 'Прізвище',
                        prefixIcon: Icons.badge_outlined,
                        validator: (v) => _validateName(v, "прізвище"),
                      ),
                      const SizedBox(height: 16),
                      AppTextField(
                        controller: _emailController,
                        label: 'Електронна пошта',
                        prefixIcon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        validator: _validateEmail,
                      ),
                      const SizedBox(height: 16),
                      AppTextField(
                        controller: _passwordController,
                        label: 'Пароль',
                        prefixIcon: Icons.lock_outline,
                        isPassword: true,
                        validator: _validatePassword,
                      ),
                      const SizedBox(height: 16),
                      AppTextField(
                        controller: _confirmPasswordController,
                        label: 'Повторіть пароль',
                        prefixIcon: Icons.lock_reset_outlined,
                        isPassword: true,
                        validator: _validateConfirmPassword,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Мінімум 6 символів, обовʼязково літери та цифри',
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF52605E),
                        ),
                      ),
                      const SizedBox(height: 24),
                      PrimaryButton(
                        text: 'Зареєструватися',
                        isLoading: _isLoading,
                        onPressed: _handleRegister,
                      ),
                      const SizedBox(height: 24),
                      Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              'Вже маєте акаунт? ',
                              style: TextStyle(
                                fontSize: 14,
                                color: Color(0xFF52605E),
                              ),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(context).pop(),
                              style: TextButton.styleFrom(
                                foregroundColor: AppTheme.primaryTeal,
                                padding: EdgeInsets.zero,
                              ),
                              child: const Text(
                                'Увійти',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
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
