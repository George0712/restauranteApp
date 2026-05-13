import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restaurante_app/data/models/order_model.dart';
import 'package:restaurante_app/data/models/pedido.dart';
import 'package:restaurante_app/presentation/providers/cocina/cocina_provider.dart';

// Provider para filtrar por estado
final orderStatusFilterProvider = StateProvider<String>((ref) => 'all');

/// Deriva de [pedidosStreamProvider] para evitar un segundo listener a Firestore.
final ordersAsyncProvider = Provider<AsyncValue<List<Order>>>((ref) {
  return ref.watch(pedidosStreamProvider).when(
        data: (pedidos) =>
            AsyncValue.data(pedidos.map(_pedidoToOrder).toList()),
        loading: () => const AsyncValue.loading(),
        error: AsyncValue.error,
      );
});

/// Alias retrocompatible; ya no es un `StreamProvider`.
final ordersStreamProvider = ordersAsyncProvider;

Order _pedidoToOrder(Pedido p) {
  final created = p.createdAt ?? DateTime.now();
  final items = p.items.map((i) {
    final mods = <String>[];
    if (i.adicionales != null) {
      for (final m in i.adicionales!) {
        mods.add((m['name'] ?? m['nombre'] ?? m['id'] ?? '').toString());
      }
    }
    return OrderItem(
      productId: i.productId ?? i.id,
      name: i.nombre,
      price: i.precio.value.round(),
      quantity: i.cantidad,
      meseroId: p.meseroId ?? '',
      notes: i.notas,
      modifications: mods,
      image: null,
      preparationTime: i.tiempoPreparacion,
    );
  }).toList();

  return Order(
    id: p.id.value,
    mode: p.mode,
    tableNumber: p.tableNumber ?? p.mesaId.value.toString(),
    customerName: p.clienteNombre ?? p.cliente,
    address: p.clienteDireccion,
    phone: p.clienteTelefono,
    items: items,
    subtotal: p.subtotal.value.round(),
    discount: 0,
    total: p.total.value.round(),
    createdAt: Timestamp.fromDate(created),
    status: p.status,
    updatedAt: p.updatedAt != null ? Timestamp.fromDate(p.updatedAt!) : null,
    meseroId: p.meseroId,
  );
}

// Provider mejorado para órdenes pendientes
final pendingOrdersProvider = Provider<AsyncValue<List<Order>>>((ref) {
  final ordersAsync = ref.watch(ordersAsyncProvider);

  return ordersAsync.when(
    data: (orders) {
      final pendingOrders = orders
          .where((order) =>
              order.status == 'pendiente' || order.status == 'preparando')
          .toList();
      return AsyncValue.data(pendingOrders);
    },
    loading: () => const AsyncValue.loading(),
    error: (error, stack) {
      return AsyncValue.error(error, stack);
    },
  );
});

// Provider para órdenes terminadas
final completedOrdersProvider = Provider<AsyncValue<List<Order>>>((ref) {
  final ordersAsync = ref.watch(ordersAsyncProvider);

  return ordersAsync.when(
    data: (orders) {
      final completedOrders = orders
          .where((order) =>
              order.status == 'terminado' || order.status == 'cancelado')
          .toList();
      return AsyncValue.data(completedOrders);
    },
    loading: () => const AsyncValue.loading(),
    error: (error, stack) => AsyncValue.error(error, stack),
  );
});

// StateNotifier para manejar las acciones de las órdenes
class OrdersNotifier extends StateNotifier<bool> {
  OrdersNotifier() : super(false);

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Iniciar preparación de una orden
  Future<void> startPreparation(String orderId) async {
    state = true;
    try {
      await _firestore.collection('pedido').doc(orderId).update({
        'status': 'preparando',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      rethrow;
    } finally {
      state = false;
    }
  }

  // Marcar orden como terminada
  Future<void> finishOrder(String orderId) async {
    state = true;
    try {
      await _firestore.collection('pedido').doc(orderId).update({
        'status': 'terminado',
        'completedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      rethrow;
    } finally {
      state = false;
    }
  }

  // Cancelar orden
  Future<void> cancelOrder(String orderId) async {
    state = true;
    try {
      await _firestore.collection('pedido').doc(orderId).update({
        'status': 'cancelado',
        'cancelledAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      rethrow;
    } finally {
      state = false;
    }
  }

  // Reactivar orden (de cancelado a pendiente)
  Future<void> reactivateOrder(String orderId) async {
    state = true;
    try {
      await _firestore.collection('pedido').doc(orderId).update({
        'status': 'pendiente',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      rethrow;
    } finally {
      state = false;
    }
  }
}

// Provider para el StateNotifier
final ordersNotifierProvider =
    StateNotifierProvider<OrdersNotifier, bool>((ref) {
  return OrdersNotifier();
});

/// Estadísticas desde [pedidosStreamProvider] (una sola fuente; incluye todos los status presentes).
final orderStatsProvider = Provider<Map<String, int>>((ref) {
  final pedidosAsync = ref.watch(pedidosStreamProvider);

  return pedidosAsync.when(
    data: (pedidos) {
      final stats = <String, int>{};
      for (final p in pedidos) {
        final key = p.status.toLowerCase();
        stats[key] = (stats[key] ?? 0) + 1;
      }
      return stats;
    },
    loading: () => const {},
    error: (_, __) => const {},
  );
});
