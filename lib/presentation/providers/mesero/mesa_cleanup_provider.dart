import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restaurante_app/core/services/mesa_cleanup_service.dart';

final mesaCleanupServiceProvider = Provider<MesaCleanupService>((ref) {
  return MesaCleanupService();
});

/// Ejecuta la verificación periódica de mesas pendientes de liberación.
final mesaCleanupSchedulerProvider = Provider<void>((ref) {
  final service = ref.read(mesaCleanupServiceProvider);

  unawaited(service.verificarYLiberarMesas());

  final timer = Timer.periodic(const Duration(minutes: 1), (_) {
    unawaited(service.verificarYLiberarMesas());
  });

  ref.onDispose(timer.cancel);
});
