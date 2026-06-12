import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:restaurante_app/core/helpers/snackbar_helper.dart';
import 'package:restaurante_app/core/theme/app_theme.dart';
import 'package:restaurante_app/core/helpers/remember_session_store.dart';
import 'package:restaurante_app/firebase_options.dart';
import 'package:restaurante_app/presentation/providers/mesero/mesa_cleanup_provider.dart';
import 'routes/app_routes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await _signOutIfSessionShouldNotPersist();
  await initializeDateFormatting('es');

  runApp(const ProviderScope(child: MyApp()));
}

/// Si el usuario eligió no recordar sesión, se cierra la sesión al abrir la app.
Future<void> _signOutIfSessionShouldNotPersist() async {
  final remember = await readRememberSession();
  if (remember == false && FirebaseAuth.instance.currentUser != null) {
    await FirebaseAuth.instance.signOut();
  }
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(mesaCleanupSchedulerProvider);

    return MaterialApp.router(
      title: 'Restaurante App',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.light,
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      scaffoldMessengerKey: SnackbarHelper.key,
    );
  }
}
