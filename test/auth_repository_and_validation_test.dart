import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_toolbox/core/theme/app_theme.dart';
import 'package:home_toolbox/repositories/auth_repository.dart';
import 'package:home_toolbox/screens/auth/login_screen.dart';
import 'package:home_toolbox/screens/auth/register_screen.dart';
import 'package:home_toolbox/screens/auth/forgot_password_screen.dart';
import 'package:home_toolbox/screens/profile/change_password_screen.dart';

void main() {
  group('AuthRepository Unit Tests', () {
    test('FirebaseAuthRepository local fallback operations', () async {
      final repo = FirebaseAuthRepository();

      // Test sign up
      await repo.signUp(
        email: 'test@example.com',
        password: 'Password123!',
        displayName: 'Іван Франко',
      );

      // Test display name update
      await repo.updateDisplayName('Іван Якович Франко');

      // Test photo URL update
      await repo.updatePhotoURL('https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150');

      // Test sign out
      await repo.signOut();
      expect(repo.currentUser, isNull);
    });
  });

  group('Form Validation Widget Tests', () {
    testWidgets('LoginScreen displays validation errors for empty fields', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LoginScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Clear default email
      final emailField = find.byType(TextFormField).first;
      await tester.enterText(emailField, '');
      await tester.pump();

      // Find "Увійти" button
      final loginBtn = find.text('Увійти');
      expect(loginBtn, findsOneWidget);
      await tester.tap(loginBtn);
      await tester.pumpAndSettle();

      // Check validation error messages
      expect(find.text('Введіть адресу електронної пошти'), findsOneWidget);
      expect(find.text('Введіть пароль'), findsOneWidget);
    });

    testWidgets('RegisterScreen displays validation error for mismatched passwords', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RegisterScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Enter mismatched passwords
      final passwordFields = find.byType(TextFormField);
      // Index 3 is password, index 4 is confirm password
      await tester.enterText(passwordFields.at(3), 'Password123');
      await tester.enterText(passwordFields.at(4), 'DifferentPass456');
      await tester.pump();

      final registerBtn = find.text('Зареєструватися');
      await tester.ensureVisible(registerBtn);
      await tester.tap(registerBtn);
      await tester.pumpAndSettle();

      expect(find.text('Паролі не співпадають'), findsOneWidget);
    });

    testWidgets('ForgotPasswordScreen validates email format', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ForgotPasswordScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final emailField = find.byType(TextFormField).first;
      await tester.enterText(emailField, 'not-an-email');
      await tester.pump();

      final resetBtn = find.text('Надіслати інструкцію');
      await tester.tap(resetBtn);
      await tester.pumpAndSettle();

      expect(find.text('Введіть коректну адресу пошти (наприклад: name@domain.com)'), findsOneWidget);
    });

    testWidgets('ChangePasswordScreen validates password matching', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ChangePasswordScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'OldPass123');
      await tester.enterText(fields.at(1), 'NewPass123');
      await tester.enterText(fields.at(2), 'MismatchPass123');
      await tester.pump();

      final updateBtn = find.text('Оновити пароль');
      await tester.tap(updateBtn);
      await tester.pumpAndSettle();

      expect(find.text('Введені паролі не співпадають'), findsOneWidget);
    });
  });
}
