import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/primary_button.dart';
import '../../repositories/auth_repository.dart';
import '../../services/analytics_service.dart';

/// Екран відновлення пароля (S-03, FR-03, image3.png)
/// Інтегровано з Firebase Authentication sendPasswordResetEmail.
class ForgotPasswordScreen extends StatefulWidget {
  final AuthRepository? authRepository;

  const ForgotPasswordScreen({super.key, this.authRepository});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final AuthRepository _authRepository;
  final _emailController = TextEditingController(text: 'vlad@example.com');
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _isSent = false;

  @override
  void initState() {
    super.initState();
    _authRepository = widget.authRepository ?? FirebaseAuthRepository();
    AnalyticsService().logScreenView(screenName: 'ForgotPasswordScreen');
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Введіть адресу електронної пошти';
    }
    final emailRegex = RegExp(r'^[\w\.-]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value.trim())) {
      return 'Введіть коректну адресу пошти (наприклад: name@domain.com)';
    }
    return null;
  }

  Future<void> _handleReset() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);

    try {
      await _authRepository.sendPasswordResetEmail(_emailController.text.trim());
      await AnalyticsService().logEvent(
        name: 'password_reset_requested',
        parameters: {'email': _emailController.text.trim()},
      );

      if (!mounted) return;

      setState(() {
        _isSent = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Інструкції для відновлення надіслано на вашу електронну пошту!'),
          backgroundColor: Color(0xFF2E7D32),
          duration: Duration(seconds: 4),
        ),
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: const Color(0xFFBA1A1A),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Помилка надсилання: ${e.toString()}'),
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
          'Відновлення пароля',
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
                      Center(
                        child: Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            color: _isSent ? const Color(0xFFD4EED8) : const Color(0xFFD1EAE5),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _isSent ? Icons.mark_email_read_outlined : Icons.mail_outline_rounded,
                            color: _isSent ? const Color(0xFF2E7D32) : AppTheme.primaryTeal,
                            size: 44,
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                      Text(
                        _isSent ? 'Лист надіслано!' : 'Забули пароль?',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF191C1C),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _isSent
                            ? 'Перевірте вашу поштову скриньку ${_emailController.text} та перейдіть за посиланням для встановлення нового пароля.'
                            : 'Вкажіть електронну пошту — ми надішлемо посилання для відновлення пароля через сервіс Firebase Auth.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 15,
                          color: Color(0xFF52605E),
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 32),
                      if (!_isSent) ...[
                        AppTextField(
                          controller: _emailController,
                          label: 'Електронна пошта',
                          prefixIcon: Icons.email_outlined,
                          keyboardType: TextInputType.emailAddress,
                          validator: _validateEmail,
                        ),
                        const SizedBox(height: 28),
                        PrimaryButton(
                          text: 'Надіслати інструкцію',
                          isLoading: _isLoading,
                          onPressed: _handleReset,
                        ),
                      ] else ...[
                        PrimaryButton(
                          text: 'Повернутися до входу',
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: () {
                            setState(() => _isSent = false);
                          },
                          child: const Text('Надіслати ще раз'),
                        ),
                      ],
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
