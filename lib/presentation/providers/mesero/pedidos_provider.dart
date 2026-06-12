import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:developer' as developer;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restaurante_app/data/models/additonal_model.dart';
import 'package:restaurante_app/data/models/item_carrito_model.dart';
import 'package:restaurante_app/data/models/pedido.dart';
import 'package:restaurante_app/data/models/product_model.dart';

final pedidosProvider = StateNotifierProvider<PedidosNotifier, List<Pedido>>((ref) {
  return PedidosNotifier();
});

class PedidosNotifier extends StateNotifier<List<Pedido>> {
  PedidosNotifier() : super([]);

  void agregarPedido(Pedido pedido) {
    state = [...state, pedido];
  }

  void actualizarPedido(Pedido pedido) {
    state = state.map((p) => p.id == pedido.id.value ? pedido : p).toList();
  }

  void eliminarPedido(String id) {
    state = state.where((p) => p.id != id).toList();
  }

  Pedido? obtenerPedido(String id) {
    try {
      return state.firstWhere((p) => p.id == id);
    } catch (e) {
      return null;
    }
  }

  Pedido? obtenerPedidoPorMesa(int mesaId) {
    try {
      return state.firstWhere(
        (p) => p.mesaId == mesaId && p.estado != 'completado' && p.estado != 'cancelado',
      );
    } catch (e) {
      return null;
    }
  }
} 

// Provider para el carrito
class CarritoNotifier extends StateNotifier<List<ItemCarrito>> {
  CarritoNotifier() : super([]);

  // ✅ NUEVO: Cargar carrito desde un pedido en Firestore
  Future<void> cargarDesdeFirestore(String pedidoId, List<ProductModel> productos, List<AdditionalModel> adicionales) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('pedido')
          .doc(pedidoId)
          .get();

      if (!doc.exists) {
        state = [];
        return;
      }

      final data = doc.data() as Map<String, dynamic>;
      final items = data['items'] as List?;
      
      if (items == null || items.isEmpty) {
        state = [];
        return;
      }

      final carritoItems = <ItemCarrito>[];
      
      for (final item in items) {
        try {
          // Buscar el producto
          final producto = productos.firstWhere(
            (p) => p.id == item['productId'],
            orElse: () => throw Exception('Producto no encontrado'),
          );

          // Buscar adicionales
          final adicionalesItem = <AdditionalModel>[];
          final modificacionesIds = <String>[];
          
          if (item['adicionales'] != null) {
            for (final adicional in item['adicionales']) {
              final adicionalObj = adicionales.firstWhere(
                (a) => a.id == adicional['id'],
                orElse: () => throw Exception('Adicional no encontrado'),
              );
              adicionalesItem.add(adicionalObj);
              modificacionesIds.add(adicionalObj.id);
            }
          }

          final carritoItem = ItemCarrito(
            producto: producto,
            cantidad: item['quantity'] ?? 1,
            precioUnitario: MoneyAmount((item['price'] ?? producto.price.value).toDouble()),
            notas: item['notes'] ?? '',
            adicionales: adicionalesItem.isEmpty ? null : adicionalesItem,
            modificacionesSeleccionadas: modificacionesIds,
          );

          carritoItems.add(carritoItem);
        } catch (e) {
          developer.log('Error cargando item del carrito: $e', error: e);
          // Continuar con los demás items
        }
      }

      state = carritoItems;
      developer.log('Carrito cargado desde Firestore: ${carritoItems.length} items');
    } catch (e) {
      developer.log('Error cargando carrito desde Firestore: $e', error: e);
      state = [];
    }
  }

  void agregarItem(ItemCarrito item) {
    final index = state.indexWhere((existingItem) =>
        existingItem.producto.id == item.producto.id &&
        _listasIguales(existingItem.modificacionesSeleccionadas, item.modificacionesSeleccionadas));

    if (index >= 0) {
      final updatedItem = state[index];
      updatedItem.cantidad += item.cantidad;
      state = [...state];
    } else {
      state = [...state, item];
    }
  }

  void actualizarCantidad(int index, int nuevaCantidad) {
    if (nuevaCantidad <= 0) {
      eliminarItem(index);
      return;
    }
    
    final updatedItems = [...state];
    updatedItems[index].cantidad = nuevaCantidad;
    state = updatedItems;
  }

  void eliminarItem(int index) {
    state = state.where((item) => state.indexOf(item) != index).toList();
  }

  void limpiarCarrito() {
    state = [];
  }

  double get total => state.fold(0.0, (accumulator, item) => accumulator + item.subtotal.value);
  int get cantidadTotal => state.fold(0, (total, item) => total + item.cantidad);

  bool _listasIguales(List<String> lista1, List<String> lista2) {
    if (lista1.length != lista2.length) return false;
    for (int i = 0; i < lista1.length; i++) {
      if (lista1[i] != lista2[i]) return false;
    }
    return true;
  }
}

final carritoProvider = StateNotifierProvider<CarritoNotifier, List<ItemCarrito>>((ref) {
  return CarritoNotifier();
});

// ✅ NUEVO: Provider para obtener un pedido específico desde Firestore (acepta null)
final pedidoPorIdProvider = StreamProvider.family<Map<String, dynamic>?, String?>((ref, pedidoId) {
  if (pedidoId == null) return Stream.value(null);
  return FirebaseFirestore.instance
      .collection('pedido')
      .doc(pedidoId)
      .snapshots()
      .map((doc) {
        if (!doc.exists) return null;
        return doc.data();
      });
});

// ✅ NUEVO: Provider para verificar si un pedido está confirmado
final pedidoConfirmadoProvider = Provider.family<bool, String?>((ref, pedidoId) {
  if (pedidoId == null) return false;

  final pedidoAsync = ref.watch(pedidoPorIdProvider(pedidoId));
  return pedidoAsync.when(
    data: (pedido) {
      if (pedido == null) return false;
      final items = pedido['items'] as List?;
      final status = pedido['status'] ?? 'nuevo';
      return items != null && items.isNotEmpty && status != 'nuevo';
    },
    loading: () => false,
    error: (_, __) => false,
  );
});

/// UID del perfil con rol mesero, o null si no aplica.
Stream<String?> _meseroActiveUidStream() {
  return FirebaseAuth.instance.authStateChanges().asyncExpand((authUser) {
    if (authUser == null) return Stream.value(null);
    return FirebaseFirestore.instance
        .collection('usuario')
        .doc(authUser.uid)
        .snapshots()
        .map((snap) {
      if (!snap.exists) return null;
      final rol = (snap.data()?['rol'] ?? '').toString().toLowerCase();
      // Permitir que admins también accedan a su historial de pedidos y métricas.
      return (rol == 'mesero' || rol == 'admin') ? authUser.uid : null;
    });
  });
}

/// Pedidos del mesero en sesión (últimos 7 días): seguimiento, cobros, domicilio, etc.
final meseroPedidosStreamProvider = StreamProvider<List<Pedido>>((ref) {
  return _meseroActiveUidStream().asyncExpand((uid) {
    if (uid == null) return Stream.value(const <Pedido>[]);
    final lower = Timestamp.fromDate(
      DateTime.now().subtract(const Duration(days: 7)),
    );
    return FirebaseFirestore.instance
        .collection('pedido')
        .where('meseroId', isEqualTo: uid)
        .where('createdAt', isGreaterThanOrEqualTo: lower)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      final list = <Pedido>[];
      for (final doc in snapshot.docs) {
        try {
          list.add(Pedido.fromJson({...doc.data(), 'id': doc.id}));
        } catch (e, st) {
          developer.log(
            'meseroPedidosStreamProvider: parse ${doc.id}',
            error: e,
            stackTrace: st,
          );
        }
      }
      return list;
    });
  });
});

/// Mismas claves que [pedidoStatsProvider] en cocina, solo para pedidos del mesero.
final meseroPedidoStatsProvider = Provider<AsyncValue<Map<String, int>>>((ref) {
  final async = ref.watch(meseroPedidosStreamProvider);
  return async.when(
    data: (pedidos) {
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
        if (status == 'en_preparacion' ||
            status == 'preparacion' ||
            status == 'preparando') {
          status = PedidoStatus.preparando;
        } else if (status == 'listo' || status == 'terminado') {
          status = PedidoStatus.terminado;
        }
        stats[status] = (stats[status] ?? 0) + 1;
      }
      return AsyncValue.data(stats);
    },
    loading: () => const AsyncValue.loading(),
    error: (e, st) => AsyncValue.error(e, st),
  );
});

/// Documentos de pedido del mesero (90 días) para historial y contadores de pestañas.
final meseroHistorialPedidosDocsProvider =
    StreamProvider<List<QueryDocumentSnapshot<Map<String, dynamic>>>>((ref) {
  return _meseroActiveUidStream().asyncExpand((uid) {
    if (uid == null) {
      return Stream.value(const <QueryDocumentSnapshot<Map<String, dynamic>>>[]);
    }
    final lower = Timestamp.fromDate(
      DateTime.now().subtract(const Duration(days: 365)),
    );
    return FirebaseFirestore.instance
        .collection('pedido')
        .where('meseroId', isEqualTo: uid)
        .where('createdAt', isGreaterThanOrEqualTo: lower)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs);
  });
});
