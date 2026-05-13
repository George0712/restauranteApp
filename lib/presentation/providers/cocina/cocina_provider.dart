import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restaurante_app/data/models/pedido.dart';

void _logPedidos(String message, {Object? error, StackTrace? stackTrace}) {
  if (kDebugMode) {
    developer.log(message, error: error, stackTrace: stackTrace);
  }
}

/// Pedidos operativos recientes (evita sincronizar toda la colección).
DateTime _pedidosStreamLowerBound() {
  final now = DateTime.now();
  return now.subtract(const Duration(days: 7));
}

// Provider para filtrar por estado
final pedidoStatusFilterProvider = StateProvider<String>((ref) => 'all');

// Clase para manejar notificaciones con timestamp único
class OrderNotification {
  final String message;
  final int timestamp;

  OrderNotification({
    required this.message,
    required this.timestamp,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OrderNotification &&
          runtimeType == other.runtimeType &&
          timestamp == other.timestamp;

  @override
  int get hashCode => timestamp.hashCode;
}

// Provider para notificaciones de nuevos pedidos
final newOrderNotificationProvider = StateProvider<OrderNotification?>((ref) => null);

// Provider para notificaciones de pedidos completados
final completedOrderNotificationProvider = StateProvider<OrderNotification?>((ref) => null);

// Provider para notificaciones de pedidos actualizados/modificados
final updatedOrderNotificationProvider = StateProvider<OrderNotification?>((ref) => null);

// Clase para encapsular el estado de tracking de pedidos y evitar memory leaks
class PedidosTracker {
  final Map<String, String> previousPedidosStatus = {};
  final Map<String, int> seenPedidoTimestamps = {};
  final Map<String, String> pedidosPriorityLevel = {};

  void clear() {
    previousPedidosStatus.clear();
    seenPedidoTimestamps.clear();
    pedidosPriorityLevel.clear();
  }
}

final pedidosTrackerProvider = Provider<PedidosTracker>((ref) => PedidosTracker());

// StreamProvider para obtener pedidos en tiempo real
final pedidosStreamProvider = StreamProvider<List<Pedido>>((ref) {
  _logPedidos('INICIANDO pedidosStreamProvider');
  final tracker = ref.watch(pedidosTrackerProvider);

  final lower = Timestamp.fromDate(_pedidosStreamLowerBound());

  return FirebaseFirestore.instance
      .collection('pedido')
      .where('createdAt', isGreaterThanOrEqualTo: lower)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .asyncMap((snapshot) async {
    final pedidos = <Pedido>[];
    final autoCancelFutures = <Future<void>>[];
    final now = DateTime.now();

    // Detectar nuevos pedidos y cambios de estado
    for (final doc in snapshot.docs) {
      try {
        final pedidoId = doc.id;
        final data = doc.data();
        final currentStatus = data['status'] as String? ?? PedidoStatus.pendiente;

        // Detectar nuevo pedido basándose en timestamp de creación
        final createdAt = data['createdAt'] as Timestamp?;
        if (createdAt != null && currentStatus == PedidoStatus.pendiente) {
          final createdTimestamp = createdAt.millisecondsSinceEpoch;
          final lastSeenTimestamp = tracker.seenPedidoTimestamps[pedidoId];
          
          // Notificar si es un pedido nuevo (no visto antes) o si fue creado recientemente
          if (lastSeenTimestamp == null || createdTimestamp > lastSeenTimestamp) {
            tracker.seenPedidoTimestamps[pedidoId] = createdTimestamp;
            
            // Solo notificar si el pedido fue creado en los últimos 5 minutos
            // Esto evita notificar pedidos antiguos al recargar
            final now = DateTime.now().millisecondsSinceEpoch;
            if (now - createdTimestamp < 300000) { // 5 minutos
              Future.microtask(() {
                ref.read(newOrderNotificationProvider.notifier).state =
                    OrderNotification(
                      message: 'Pedido #${pedidoId.substring(0, 8).toUpperCase()}',
                      timestamp: DateTime.now().millisecondsSinceEpoch,
                    );

                Future.delayed(const Duration(milliseconds: 3500), () {
                  ref.read(newOrderNotificationProvider.notifier).state = null;
                });
              });
            }
          }
        }

        // Solo actualizar el estado previo para tracking, sin notificar
        tracker.previousPedidosStatus[pedidoId] = currentStatus;

      } catch (e) {
        _logPedidos('Error procesando cambio de pedido ${doc.id}: $e', error: e);
      }
    }

    for (final doc in snapshot.docs) {
      try {
        final data = doc.data();
        final status = data['status'] as String? ?? PedidoStatus.pendiente;
        final updatedAt = (data['updatedAt'] as Timestamp?)?.toDate();
        final createdAt = (data['createdAt'] as Timestamp?)?.toDate();
        final referenceDate = updatedAt ?? createdAt;
        final shouldAutoCancel = status == PedidoStatus.pendiente &&
            referenceDate != null &&
            now.difference(referenceDate) >= const Duration(hours: 3);

        if (shouldAutoCancel) {
          _logPedidos(
              'Pedido ${doc.id} supero las 3 horas pendiente; se cancela automaticamente.');
          autoCancelFutures.add(
            doc.reference.update({
              'status': PedidoStatus.cancelado,
              'cancelledAt': FieldValue.serverTimestamp(),
              'updatedAt': FieldValue.serverTimestamp(),
            }).catchError((error) {
              _logPedidos(
                  'Error al cancelar automaticamente el pedido ${doc.id}: $error',
                  error: error);
            }),
          );
          continue;
        }

        // Almacenar priorityLevel en el Map global
        final priorityLevel = data['priorityLevel'] as String?;
        if (priorityLevel != null) {
          tracker.pedidosPriorityLevel[doc.id] = priorityLevel;
        } else {
          tracker.pedidosPriorityLevel.remove(doc.id);
        }
        
        pedidos.add(Pedido.fromJson({...data, 'id': doc.id}));
      } catch (e, stackTrace) {
        _logPedidos('Error procesando pedido ${doc.id}: $e',
            error: e, stackTrace: stackTrace);
      }
    }

    if (autoCancelFutures.isNotEmpty) {
      await Future.wait(autoCancelFutures);
    }

    final currentIds = snapshot.docs.map((d) => d.id).toSet();
    tracker.previousPedidosStatus.removeWhere((id, _) => !currentIds.contains(id));
    tracker.seenPedidoTimestamps.removeWhere((id, _) => !currentIds.contains(id));
    tracker.pedidosPriorityLevel.removeWhere((id, _) => !currentIds.contains(id));

    return pedidos;
  }).handleError((error, stackTrace) {
    _logPedidos('Error en stream de pedidos: $error',
        error: error, stackTrace: stackTrace);
    throw error;
  });
});


// Provider para pedidos pendientes (usando los status de Firestore)
final pendingPedidosProvider = Provider<AsyncValue<List<Pedido>>>((ref) {
  final pedidosAsync = ref.watch(pedidosStreamProvider);

  return pedidosAsync.when(
    data: (pedidos) {
      _logPedidos("PENDING PROVIDER: Recibidos ${pedidos.length} pedidos");

      final pendientes = pedidos.where((pedido) {
        final esPendiente = pedido.status == PedidoStatus.pendiente || pedido.status == PedidoStatus.preparando;
        if (!esPendiente) return false;

        // Para otros modos o sin pago requerido mostrar igual
        return true;
      }).toList();
      

      final ordenados = _sortByRecent(pendientes, ref.read(pedidosTrackerProvider));

      _logPedidos("PEDIDOS PENDIENTES FILTRADOS: ${pendientes.length}");
      return AsyncValue.data(ordenados);
    },
    loading: () {
      _logPedidos("PENDING PROVIDER: Loading...");
      return const AsyncValue.loading();
    },
    error: (error, stack) {
      _logPedidos("PENDING PROVIDER ERROR: $error",
          error: error, stackTrace: stack);
      return AsyncValue.error(error, stack);
    },
  );
});

// Provider para pedidos terminados o cancelados
// Provider para pedidos terminados o cancelados
final completedPedidosProvider = Provider<AsyncValue<List<Pedido>>>((ref) {
  final pedidosAsync = ref.watch(pedidosStreamProvider);

  return pedidosAsync.when(
    data: (pedidos) {
      _logPedidos("COMPLETED PROVIDER: Recibidos ${pedidos.length} pedidos");

      final completados = pedidos.where((pedido) {
        final esCompletado = pedido.status == PedidoStatus.terminado ||
                            pedido.status == PedidoStatus.cancelado ||
                            pedido.status == PedidoStatus.pagado ||
                            pedido.status == PedidoStatus.entregado;

        return esCompletado;
      }).toList();

      // mostrar los más recientes primero
      final ordenados = _sortCompletedByMostRecent(completados);

      _logPedidos("PEDIDOS COMPLETADOS FILTRADOS: ${completados.length}");
      return AsyncValue.data(ordenados);
    },
    loading: () {
      _logPedidos("COMPLETED PROVIDER: Loading...");
      return const AsyncValue.loading();
    },
    error: (error, stack) {
      _logPedidos("COMPLETED PROVIDER ERROR: $error",
          error: error, stackTrace: stack);
      return AsyncValue.error(error, stack);
    },
  );
});


// StateNotifier para manejar las acciones de los pedidos
class CocinaNotifier extends StateNotifier<bool> {
  CocinaNotifier() : super(false);

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> startPreparation(String pedidoId) async {
    state = true;
    try {
      _logPedidos("Iniciando preparación del pedido: $pedidoId");
      await _firestore.collection('pedido').doc(pedidoId).update({
        'status': PedidoStatus.preparando, // Usar 'status' y 'preparando' como en Firestore
        'updatedAt': FieldValue.serverTimestamp(),
      });
      _logPedidos("Pedido $pedidoId marcado como 'preparando'");
    } catch (e) {
      _logPedidos("ERROR al iniciar preparación del pedido $pedidoId: $e", error: e);
      rethrow;
    } finally {
      state = false;
    }
  }

  Future<void> finishOrder(String pedidoId, WidgetRef ref) async {
    state = true;
    try {
      _logPedidos("Terminando pedido: $pedidoId");
      await _firestore.collection('pedido').doc(pedidoId).update({
        'status': PedidoStatus.terminado, // Usar 'terminado' como en Firestore
        'completedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      _logPedidos("Pedido $pedidoId marcado como 'terminado'");

      // Activar notificación de pedido completado con timestamp único
      Future.microtask(() {
        ref.read(completedOrderNotificationProvider.notifier).state =
            OrderNotification(
              message: 'Pedido #${pedidoId.substring(0, 8).toUpperCase()}',
              timestamp: DateTime.now().millisecondsSinceEpoch,
            );

        // Auto-limpiar después de 3.5 segundos
        Future.delayed(const Duration(milliseconds: 3500), () {
          ref.read(completedOrderNotificationProvider.notifier).state = null;
        });
      });
    } catch (e) {
      _logPedidos("ERROR al terminar pedido $pedidoId: $e", error: e);
      rethrow;
    } finally {
      state = false;
    }
  }

  Future<void> cancelOrder(String pedidoId) async {
    state = true;
    try {
      _logPedidos("Cancelando pedido desde cocina: $pedidoId");
      await _firestore.collection('pedido').doc(pedidoId).update({
        'status': PedidoStatus.cancelado,
        'cancelledBy': 'cocina', // ✅ Indicar que fue cancelado por cocina
        'cancelledAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      _logPedidos("Pedido $pedidoId marcado como 'cancelado' por cocina");
    } catch (e) {
      _logPedidos("ERROR al cancelar pedido $pedidoId: $e", error: e);
      rethrow;
    } finally {
      state = false;
    }
  }

  Future<void> reactivateOrder(String pedidoId) async {
    state = true;
    try {
      _logPedidos("Reactivando pedido: $pedidoId");
      await _firestore.collection('pedido').doc(pedidoId).update({
        'status': PedidoStatus.pendiente,
        'cancelledBy': FieldValue.delete(), // ✅ Limpiar el campo cancelledBy
        'updatedAt': FieldValue.serverTimestamp(),
      });
      _logPedidos("Pedido $pedidoId reactivado como 'pendiente'");
    } catch (e) {
      _logPedidos("ERROR al reactivar pedido $pedidoId: $e", error: e);
      rethrow;
    } finally {
      state = false;
    }
  }

  // ✅ NUEVO: Marcar un item individual como preparado
  Future<void> toggleItemPreparation(String pedidoId, int itemIndex) async {
    try {
      _logPedidos("Cambiando estado de preparación del item $itemIndex en pedido $pedidoId");

      final docRef = _firestore.collection('pedido').doc(pedidoId);
      final doc = await docRef.get();

      if (!doc.exists) {
        throw Exception('Pedido no encontrado');
      }

      final data = doc.data()!;
      final items = List<Map<String, dynamic>>.from(data['items'] ?? []);

      if (itemIndex >= items.length) {
        throw Exception('Índice de item inválido');
      }

      // Cambiar el estado de preparación del item
      items[itemIndex]['isPrepared'] = !(items[itemIndex]['isPrepared'] ?? false);

      // ✅ NO actualizar updatedAt para que la hora de llegada no cambie
      await docRef.update({
        'items': items,
      });

      _logPedidos("Item $itemIndex del pedido $pedidoId actualizado");
    } catch (e) {
      _logPedidos("ERROR al actualizar item: $e", error: e);
      rethrow;
    }
  }

  // ✅ NUEVO: Preparar todos los items de un pedido
  Future<void> prepareAllItems(String pedidoId, int itemCount) async {
    try {
      _logPedidos("Preparando todos los items del pedido $pedidoId");

      final docRef = _firestore.collection('pedido').doc(pedidoId);
      final doc = await docRef.get();

      if (!doc.exists) {
        throw Exception('Pedido no encontrado');
      }

      final data = doc.data()!;
      final items = List<Map<String, dynamic>>.from(data['items'] ?? []);

      // Marcar todos los items como preparados
      for (var i = 0; i < items.length; i++) {
        items[i]['isPrepared'] = true;
      }

      // ✅ NO actualizar updatedAt para que la hora de llegada no cambie
      await docRef.update({
        'items': items,
      });

      _logPedidos("Todos los items del pedido $pedidoId marcados como preparados");
    } catch (e) {
      _logPedidos("ERROR al preparar todos los items: $e", error: e);
      rethrow;
    }
  }
}

// Provider para el StateNotifier
final cocinaNotifierProvider = StateNotifierProvider<CocinaNotifier, bool>((ref) {
  return CocinaNotifier();
});

// Provider para estadísticas rápidas (usando los status de Firestore)
final pedidoStatsProvider = Provider<AsyncValue<Map<String, int>>>((ref) {
  final pedidosAsync = ref.watch(pedidosStreamProvider);

  return pedidosAsync.when(
    data: (pedidos) {
      _logPedidos("STATS PROVIDER: Calculando estadísticas para ${pedidos.length} pedidos");
      
      final stats = <String, int>{
        PedidoStatus.nuevo: 0,
        PedidoStatus.pendiente: 0,
        PedidoStatus.preparando: 0,
        PedidoStatus.terminado: 0,
        PedidoStatus.entregado: 0,
        PedidoStatus.pagado: 0,
        PedidoStatus.cancelado: 0,
      };

      for (final pedido in pedidos) {
        var status = pedido.status;
        // Normalización de estados legados/redundantes
        if (status == 'en_preparacion' || status == 'preparacion' || status == 'preparando') {
          status = PedidoStatus.preparando;
        } else if (status == 'listo' || status == 'terminado') {
          status = PedidoStatus.terminado;
        }
        
        stats[status] = (stats[status] ?? 0) + 1;
      }

      _logPedidos("ESTADÍSTICAS: $stats");
      return AsyncValue.data(stats);
    },
    loading: () {
      _logPedidos("STATS PROVIDER: Loading...");
      return const AsyncValue.loading();
    },
    error: (e, st) {
      _logPedidos("STATS PROVIDER ERROR: $e", error: e, stackTrace: st);
      return AsyncValue.error(e, st);
    },
  );
});

// Función auxiliar para verificar si un pedido tiene prioridad
bool _isPedidoPriority(Pedido pedido, PedidosTracker tracker) {
  // Verificar en notas
  final notas = (pedido.notas ?? '').toLowerCase();
  if (notas.contains('[prioridad]')) {
    return true;
  }
  // Verificar en extras
  if (pedido.extras.isNotEmpty) {
    final lastItems = pedido.extras.last.items;
    if (lastItems.any(
        (item) => (item.notas ?? '').toLowerCase().contains('prioridad'))) {
      return true;
    }
  }
  // Verificar priorityLevel desde el tracker
  final priorityLevel = (tracker.pedidosPriorityLevel[pedido.id.value] ?? '').toLowerCase();
  return priorityLevel == 'alta';
}

List<Pedido> _sortByRecent(List<Pedido> pedidos, PedidosTracker tracker) {
  final ordered = List<Pedido>.from(pedidos);
  ordered.sort((a, b) {
    final aStatus = a.status.toLowerCase();
    final bStatus = b.status.toLowerCase();
    
    // Pedidos en preparación siempre primero
    final aIsPreparing = aStatus == PedidoStatus.preparando;
    final bIsPreparing = bStatus == PedidoStatus.preparando;
    
    if (aIsPreparing && !bIsPreparing) return -1;
    if (!aIsPreparing && bIsPreparing) return 1;
    
    // Si ambos están en preparación, mantener orden original
    if (aIsPreparing && bIsPreparing) {
      final dateA = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final dateB = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return dateA.compareTo(dateB);
    }
    
    // Verificar prioridad
    final aIsPriority = _isPedidoPriority(a, tracker);
    final bIsPriority = _isPedidoPriority(b, tracker);
    
    // Pedidos prioritarios después de los que están en preparación
    if (aIsPriority && !bIsPriority) return -1;
    if (!aIsPriority && bIsPriority) return 1;
    
    // Si ambos tienen la misma prioridad, ordenar por fecha (FIFO)
    final aDate = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    final bDate = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    return aDate.compareTo(bDate);
  });
  return ordered;
}

List<Pedido> _sortCompletedByMostRecent(List<Pedido> pedidos) {
  final ordered = List<Pedido>.from(pedidos);
  ordered.sort((a, b) {
    // Para pedidos completados, usar updatedAt (cuando se marcó como terminado)
    // Si no existe updatedAt, usar createdAt como fallback
    final aDate = a.updatedAt ?? a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    final bDate = b.updatedAt ?? b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    // Ordenar de más reciente a más antiguo (el más nuevo primero)
    return bDate.compareTo(aDate);
  });
  return ordered;
}
