import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restaurante_app/data/models/user_model.dart';
import 'package:restaurante_app/data/models/pedido.dart';
import 'package:restaurante_app/presentation/providers/mesero/mesas_provider.dart'
    as mesero_mesas;
import 'package:restaurante_app/presentation/providers/mesero/pedidos_provider.dart'
    as mesero_pedidos;
import 'package:restaurante_app/presentation/providers/cocina/cocina_provider.dart'
    as cocina;
import 'package:restaurante_app/presentation/providers/admin/admin_provider.dart'
    as admin_providers;

final authProvider = Provider<FirebaseAuth>((ref) => FirebaseAuth.instance);

final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final authStateChangesProvider = StreamProvider<User?>((ref) {
  return ref.watch(authProvider).authStateChanges();
});

final signInProvider =
    FutureProvider.family<void, (String email, String password)>(
        (ref, credentials) async {
  final auth = ref.watch(authProvider);
  final (email, password) = credentials;
  await auth.signInWithEmailAndPassword(email: email, password: password);
});

final signUpProvider =
    FutureProvider.family<void, (String email, String password)>(
        (ref, credentials) async {
  final auth = ref.watch(authProvider);
  final (email, password) = credentials;

  await auth.createUserWithEmailAndPassword(email: email, password: password);
});

final userModelProvider = StreamProvider<UserModel>((ref) {
  final userAsync = ref.watch(authStateChangesProvider);

  return userAsync.when(
    data: (user) {
      if (user == null) {
        return Stream.error("Usuario no autenticado", StackTrace.current);
      }

      final firestore = ref.watch(firestoreProvider);
      return firestore
          .collection('usuario')
          .doc(user.uid)
          .snapshots()
          .map((doc) {
        if (!doc.exists) throw Exception("Usuario no encontrado en Firestore");
        return UserModel.fromMap(doc.data()!, user.uid);
      });
    },
    loading: () => const Stream.empty(),
    error: (error, stack) => Stream.error(error, stack),
  );
});

// Provider derivado para verificar si el usuario es admin (más eficiente)
final isAdminProvider = Provider<bool>((ref) {
  final userAsync = ref.watch(userModelProvider);
  return userAsync.when(
    data: (user) => user.rol.toLowerCase() == UserRole.admin,
    loading: () => false,
    error: (_, __) => false,
  );
});

class AuthController {
  AuthController(this._ref);

  final Ref _ref;

  Future<void> signOut() async {
    await _ref.read(authProvider).signOut();

    _ref.invalidate(authStateChangesProvider);
    _ref.invalidate(userModelProvider);
    _ref.invalidate(isAdminProvider);

    _ref.invalidate(mesero_mesas.mesasStreamProvider);

    _ref.invalidate(mesero_pedidos.meseroPedidosStreamProvider);
    _ref.invalidate(mesero_pedidos.meseroPedidoStatsProvider);
    _ref.invalidate(mesero_pedidos.meseroHistorialPedidosDocsProvider);
    _ref.invalidate(mesero_pedidos.pedidosProvider);
    _ref.invalidate(mesero_pedidos.carritoProvider);

    _ref.invalidate(cocina.pedidosTrackerProvider);
    _ref.invalidate(cocina.pedidosStreamProvider);
    _ref.invalidate(cocina.pendingPedidosProvider);
    _ref.invalidate(cocina.completedPedidosProvider);
    _ref.invalidate(cocina.cocinaNotifierProvider);
    _ref.invalidate(cocina.pedidoStatsProvider);
    _ref.invalidate(cocina.pedidoStatusFilterProvider);


    _ref.invalidate(admin_providers.adminControllerProvider);
    _ref.invalidate(admin_providers.productsProvider);
    _ref.invalidate(admin_providers.productsProviderCategory);
    _ref.invalidate(admin_providers.adminPaidPedidosDocsProvider);
    _ref.invalidate(admin_providers.completedTodayPedidosDocsProvider);
    _ref.invalidate(admin_providers.orderStatusRecentPedidosDocsProvider);
    _ref.invalidate(admin_providers.totalVentasProvider);
    _ref.invalidate(admin_providers.todaySalesProvider);
    _ref.invalidate(admin_providers.averageTicketProvider);
    _ref.invalidate(admin_providers.completedTodayProvider);
    _ref.invalidate(admin_providers.orderStatusSummaryProvider);
    _ref.invalidate(admin_providers.topProductsProvider);
    _ref.invalidate(admin_providers.ordenesProvider);
    _ref.invalidate(admin_providers.usuariosProvider);
    _ref.invalidate(admin_providers.productosProvider);
    _ref.invalidate(admin_providers.weeklySalesProvider);
  }
}

final authControllerProvider = Provider<AuthController>((ref) {
  return AuthController(ref);
});
