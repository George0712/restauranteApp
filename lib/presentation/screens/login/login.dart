import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:restaurante_app/core/constants/app_constants.dart';
import 'package:restaurante_app/core/helpers/snackbar_helper.dart';
import 'package:restaurante_app/presentation/controllers/login/login_controller.dart';
import 'package:restaurante_app/presentation/providers/login/login_provider.dart';
import 'package:restaurante_app/core/helpers/remember_session_store.dart';
import 'package:restaurante_app/presentation/widgets/app_text_form_field.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    final loginController = ref.read(loginControllerProvider);
    loginController.emailController.clear();
    loginController.passwordController.clear();
    loginController.emailController.addListener(_validateFields);
    loginController.passwordController.addListener(_validateFields);

    readRememberSession().then((stored) {
      if (!mounted || stored == null) return;
      ref.read(rememberSessionProvider.notifier).state = stored;
    });
  }

  void _validateFields() {
    if (!mounted) return;
    final loginController = ref.read(loginControllerProvider);
    final isValid = loginController.areFieldsValid();
    ref.read(fieldsValidProvider.notifier).state = isValid;
  }

  @override
  void dispose() {
    final loginController = ref.read(loginControllerProvider);
    loginController.emailController.removeListener(_validateFields);
    loginController.passwordController.removeListener(_validateFields);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // final theme = Theme.of(context);
    final loginController = ref.watch(loginControllerProvider);
    final isPasswordVisible = ref.watch(passwordVisibilityProvider);
    final isFieldsValid = ref.watch(fieldsValidProvider);
    final rememberSession = ref.watch(rememberSessionProvider);

    const String assetName = 'assets/icon/default-no-logo.png';

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0F0F23),
              Color(0xFF1A1A2E),
              Color(0xFF16213E),
            ],
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        margin: const EdgeInsets.only(bottom: 24),
                        child: Image.asset(
                          assetName,
                          width: 300,
                        ),
                      ),
                      Form(
                        key: _formKey,
                        child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Text(
                        //   "Iniciar Sesión",
                        //   textAlign: TextAlign.center,
                        //   style: theme.textTheme.titleLarge?.copyWith(
                        //   color: Colors.white,
                        //   fontWeight: FontWeight.w700,
                        //   ),
                        // ),
                        const SizedBox(height: 16),
                        AppTextFormField(
                          controller: loginController.emailController,
                          labelText: "Correo o usuario",
                          keyboardType: TextInputType.text,
                          textInputAction: TextInputAction.next,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: 'Correo o nombre de usuario',
                            filled: true,
                            fillColor: Colors.white12,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            labelStyle: const TextStyle(color: Colors.white70),
                            prefixIcon: const Icon(Icons.person_outline,
                                color: Colors.white54),
                          ),
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Ingresa correo o usuario';
                            }
                            return loginController.isIdentifierValid(value)
                                ? null
                                : 'Correo o usuario no válido';
                          },
                        ),
                        const SizedBox(height: 16),
                        AppTextFormField(
                          obscureText: isPasswordVisible,
                          controller: loginController.passwordController,
                          labelText: "Contraseña",
                          textInputAction: TextInputAction.done,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: '••••••••',
                            filled: true,
                            fillColor: Colors.white12,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            labelStyle: const TextStyle(color: Colors.white70),
                            prefixIcon: const Icon(Icons.lock_outline,
                                color: Colors.white54),
                            suffixIcon: IconButton(
                              onPressed: () => ref
                                  .read(passwordVisibilityProvider.notifier)
                                  .state = !isPasswordVisible,
                              icon: Icon(
                                isPasswordVisible
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: isPasswordVisible
                                    ? Colors.white54
                                    : const Color(0xFFDA3276),
                              ),
                            ),
                          ),
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          validator: (value) {
                            return value!.isEmpty
                                ? "Ingresa contraseña"
                                : AppConstants.passwordRegex.hasMatch(value)
                                    ? null
                                    : "Contraseña no válida";
                          },
                          keyboardType: TextInputType.visiblePassword,
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            Checkbox(
                              value: rememberSession,
                              activeColor: const Color(0xFF8846E8),
                              onChanged: (value) {
                                if (value == null) return;
                                ref
                                    .read(rememberSessionProvider.notifier)
                                    .state = value;
                              },
                            ),
                            const Text("Recordar sesión",
                                style: TextStyle(color: Colors.white54)),
                          ],
                        ),
                        // TextButton(
                        //   onPressed: () {},
                        //   child: const Text(
                        //     "¿Olvidaste tu contraseña?",
                        //     style: TextStyle(
                        //       color: Color(0xFFDA3276), // rosa degradado
                        //     ),
                        //   ),
                        // ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: isFieldsValid &&
                                  (_formKey.currentState?.validate() ?? false)
                              ? () async {
                                  final remember =
                                      ref.read(rememberSessionProvider);
                                  final result =
                                      await loginController.login(
                                    ref,
                                    rememberSession: remember,
                                  );
                                  if (!context.mounted) return;
                                  switch (result) {
                                    case LoginResult.success:
                                      context.go('/splash-screen');
                                      break;
                                    case LoginResult.invalidFields:
                                      break;
                                    case LoginResult.usernameNotFound:
                                      SnackbarHelper.showError(
                                        'Ese nombre de usuario no está enlazado al correo. '
                                        'Prueba con el correo o pide al administrador que use '
                                        '"Reparar inicio de sesión con usuario" en Configuración.',
                                      );
                                      break;
                                    case LoginResult.wrongCredentials:
                                      SnackbarHelper.showError(
                                        'Correo/usuario o contraseña incorrectos',
                                      );
                                      break;
                                  }
                                }
                              : null,
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                            backgroundColor: isFieldsValid
                                ? const Color(0xFFDA3276)
                                : Colors.white24,
                          ),
                          child: const Text(
                            "Entrar",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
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
            );
          },
        ),
      ),
    );
  }
}
