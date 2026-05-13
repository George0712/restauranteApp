import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restaurante_app/core/constants/app_constants.dart';
import 'package:restaurante_app/core/helpers/login_username_index.dart';
import 'package:restaurante_app/core/helpers/remember_session_store.dart';
import 'package:restaurante_app/presentation/providers/loading/loading_provider.dart';

enum LoginResult {
  success,
  invalidFields,
  usernameNotFound,
  wrongCredentials,
}

class LoginController {
  final TextEditingController emailController = TextEditingController();

  final TextEditingController passwordController = TextEditingController();

  void dispose() {
    emailController.dispose();
    passwordController.dispose();
  }

  /// Acepta correo válido o usuario (misma regla que alta de usuarios).
  bool isIdentifierValid(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return false;
    return AppConstants.emailRegex.hasMatch(value) ||
        AppConstants.usernameRegex.hasMatch(value);
  }

  bool areFieldsValid() {
    final identifier = emailController.text.trim();
    final password = passwordController.text.trim();
    return isIdentifierValid(identifier) &&
        AppConstants.passwordRegex.hasMatch(password);
  }

  Future<LoginResult> login(
    WidgetRef ref, {
    required bool rememberSession,
  }) async {
    ref.read(loadingProvider.notifier).state = true;

    final identifier = emailController.text.trim();
    final password = passwordController.text.trim();

    if (!areFieldsValid()) {
      ref.read(loadingProvider.notifier).state = false;
      return LoginResult.invalidFields;
    }

    String email = identifier;
    if (!AppConstants.emailRegex.hasMatch(identifier)) {
      final resolved = await LoginUsernameIndex.resolveEmail(
        FirebaseFirestore.instance,
        identifier,
      );
      if (resolved == null) {
        ref.read(loadingProvider.notifier).state = false;
        return LoginResult.usernameNotFound;
      }
      email = resolved;
    }

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      await writeRememberSession(rememberSession);

      ref.read(loadingProvider.notifier).state = false;
      return LoginResult.success;
    } on FirebaseAuthException {
      ref.read(loadingProvider.notifier).state = false;
      return LoginResult.wrongCredentials;
    }
  }
}
