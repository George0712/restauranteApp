import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:restaurante_app/core/helpers/snackbar_helper.dart';
import 'package:restaurante_app/data/models/dashboard_admin_model.dart';
import 'package:restaurante_app/presentation/controllers/admin/manage_products_controller.dart';
import 'package:restaurante_app/data/models/additonal_model.dart';
import 'package:restaurante_app/data/models/category_model.dart';
import 'package:restaurante_app/data/models/combo_model.dart';
import 'package:restaurante_app/data/models/product_model.dart';
import 'package:restaurante_app/data/models/mesa_model.dart';

import 'package:restaurante_app/data/models/user_model.dart';

import 'package:restaurante_app/presentation/controllers/admin/admin_dashbord_controller.dart';
import 'package:restaurante_app/presentation/controllers/admin/user_controller.dart';
import 'package:restaurante_app/presentation/controllers/admin/mesa_controller.dart';

//Providers Admin
final adminControllerProvider =
    StateNotifierProvider<AdminController, AdminDashboardModel>((ref) {
  final controller = AdminController();
  controller.cargarDashboard(); // carga datos al iniciar
  return controller;
});

final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

DateTime? _parseTimestamp(dynamic value) {
  if (value is Timestamp) {
    return value.toDate();
  }
  if (value is DateTime) {
    return value;
  }
  if (value is String) {
    try {
      return DateTime.parse(value);
    } catch (_) {
      return null;
    }
  }
  return null;
}

/// Ventana de lectura para métricas admin sobre `createdAt` (una sola desigualdad en Firestore).
/// Los pedidos pagados se filtran en cliente para no requerir índice compuesto `pagado` + `createdAt`.
DateTime _adminPaidPedidosLowerBound() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day)
      .subtract(const Duration(days: 14));
}

bool _isPedidoPagado(Map<String, dynamic> data) {
  final v = data['pagado'];
  return v == true || v == 'true' || v == 1;
}

/// Pedidos pagados recientes: query solo por `createdAt`, filtro `pagado` en memoria.
final adminPaidPedidosDocsProvider =
    StreamProvider<List<QueryDocumentSnapshot<Map<String, dynamic>>>>((ref) {
  final firestore = ref.watch(firestoreProvider);
  final lower = _adminPaidPedidosLowerBound();
  return firestore
      .collection('pedido')
      .where(
        'createdAt',
        isGreaterThanOrEqualTo: Timestamp.fromDate(lower),
      )
      .snapshots()
      .map((snap) => snap.docs.where((d) => _isPedidoPagado(d.data())).toList());
});

/// Ventas totales de los últimos 7 días — derivado de [adminPaidPedidosDocsProvider].
final totalVentasProvider = Provider<AsyncValue<int>>((ref) {
  final snapAsync = ref.watch(adminPaidPedidosDocsProvider);
  return snapAsync.when(
    data: (paidDocs) {
      final now = DateTime.now();
      final startDate = DateTime(now.year, now.month, now.day)
          .subtract(const Duration(days: 6));

      var totalVentas = 0;
      for (final doc in paidDocs) {
        final data = doc.data();

        final createdAt = _parseTimestamp(data['createdAt']) ??
            _parseTimestamp(data['fechaCreacion']) ??
            _parseTimestamp(data['fecha']);

        if (createdAt == null) continue;

        final dayKey = DateTime(createdAt.year, createdAt.month, createdAt.day);
        if (dayKey.isBefore(startDate)) continue;

        final venta = data['total'];
        if (venta is int) {
          totalVentas += venta;
        } else if (venta is double) {
          totalVentas += venta.toInt();
        }
      }
      return AsyncValue.data(totalVentas);
    },
    loading: () => const AsyncValue.loading(),
    error: (e, st) => AsyncValue.error(e, st),
  );
});

// Provider para contar pedidos (órdenes)
final ordenesProvider = StreamProvider<int>((ref) {
  final firestore = ref.watch(firestoreProvider);
  return firestore
      .collection('pedido')
      .where('status', isEqualTo: 'pendiente')
      .snapshots()
      .map((snapshot) => snapshot.size);
});

// Provider para contar usuarios
final usuariosProvider = StreamProvider<int>((ref) {
  final firestore = ref.watch(firestoreProvider);
  return firestore
      .collection('usuario')
      .snapshots()
      .map((snapshot) => snapshot.size - 1);
});

// Provider para contar productos
final productosProvider = StreamProvider<int>((ref) {
  final firestore = ref.watch(firestoreProvider);
  return firestore
      .collection('producto')
      .where('disponible', isEqualTo: true)
      .snapshots()
      .map((snapshot) => snapshot.size);
});

class SalesPoint {
  final DateTime date;
  final double total;

  const SalesPoint({required this.date, required this.total});
}

class OrderStatusMetric {
  final String status;
  final int count;

  const OrderStatusMetric({required this.status, required this.count});
}

class TopProductMetric {
  final String name;
  final int quantity;
  final double total;
  final String category;

  const TopProductMetric({
    required this.name,
    required this.quantity,
    required this.total,
    required this.category,
  });
}

final weeklySalesProvider = Provider<AsyncValue<List<SalesPoint>>>((ref) {
  final snapAsync = ref.watch(adminPaidPedidosDocsProvider);
  return snapAsync.when(
    data: (paidDocs) {
      final now = DateTime.now();
      final startDate = DateTime(now.year, now.month, now.day)
          .subtract(const Duration(days: 6));

      final Map<DateTime, double> totalsByDay = {};

      for (final doc in paidDocs) {
        final data = doc.data();

        final createdAt = _parseTimestamp(data['createdAt']) ??
            _parseTimestamp(data['fechaCreacion']) ??
            _parseTimestamp(data['fecha']);

        if (createdAt == null) continue;

        final dayKey = DateTime(createdAt.year, createdAt.month, createdAt.day);
        if (dayKey.isBefore(startDate)) continue;

        final total = (data['total'] as num?)?.toDouble() ?? 0.0;
        totalsByDay.update(dayKey, (value) => value + total,
            ifAbsent: () => total);
      }

      final List<SalesPoint> points = [];
      for (var i = 0; i < 7; i++) {
        final day = startDate.add(Duration(days: i));
        points.add(
          SalesPoint(
            date: day,
            total: totalsByDay[day] ?? 0,
          ),
        );
      }

      return AsyncValue.data(points);
    },
    loading: () => const AsyncValue.loading(),
    error: (e, st) => AsyncValue.error(e, st),
  );
});

final todaySalesProvider = Provider<AsyncValue<double>>((ref) {
  final snapAsync = ref.watch(adminPaidPedidosDocsProvider);
  return snapAsync.when(
    data: (paidDocs) {
      final today = DateTime.now();
      final todayKey = DateTime(today.year, today.month, today.day);

      var totalSales = 0.0;
      for (final doc in paidDocs) {
        final data = doc.data();

        final createdAt = _parseTimestamp(data['createdAt']) ??
            _parseTimestamp(data['fechaCreacion']) ??
            _parseTimestamp(data['fecha']);

        if (createdAt == null) continue;

        final orderDay =
            DateTime(createdAt.year, createdAt.month, createdAt.day);
        if (orderDay != todayKey) continue;

        totalSales += (data['total'] as num?)?.toDouble() ?? 0;
      }
      return AsyncValue.data(totalSales);
    },
    loading: () => const AsyncValue.loading(),
    error: (e, st) => AsyncValue.error(e, st),
  );
});

/// Solo `createdAt >= inicio del día`; el techo del día se aplica en cliente (evita índices extra).
final completedTodayPedidosDocsProvider =
    StreamProvider<List<QueryDocumentSnapshot<Map<String, dynamic>>>>((ref) {
  final firestore = ref.watch(firestoreProvider);
  final today = DateTime.now();
  final todayStart = DateTime(today.year, today.month, today.day);
  return firestore
      .collection('pedido')
      .where(
        'createdAt',
        isGreaterThanOrEqualTo: Timestamp.fromDate(todayStart),
      )
      .snapshots()
      .map((snap) {
        final tomorrowStart = todayStart.add(const Duration(days: 1));
        return snap.docs.where((d) {
          final data = d.data();
          final createdAt = _parseTimestamp(data['createdAt']) ??
              _parseTimestamp(data['fechaCreacion']) ??
              _parseTimestamp(data['fecha']);
          if (createdAt == null) return false;
          return createdAt.isBefore(tomorrowStart);
        }).toList();
      });
});

final completedTodayProvider = Provider<AsyncValue<int>>((ref) {
  final snapAsync = ref.watch(completedTodayPedidosDocsProvider);
  return snapAsync.when(
    data: (docs) {
      var completed = 0;
      for (final doc in docs) {
        final status = (doc.data()['status'] ?? '').toString().toLowerCase();
        if (status != 'terminado' &&
            status != 'entregado' &&
            status != 'pagado') {
          continue;
        }
        completed++;
      }
      return AsyncValue.data(completed);
    },
    loading: () => const AsyncValue.loading(),
    error: (e, st) => AsyncValue.error(e, st),
  );
});

final averageTicketProvider = Provider<AsyncValue<double>>((ref) {
  final snapAsync = ref.watch(adminPaidPedidosDocsProvider);
  return snapAsync.when(
    data: (paidDocs) {
      final today = DateTime.now();
      final todayKey = DateTime(today.year, today.month, today.day);

      var totalSales = 0.0;
      var count = 0;

      for (final doc in paidDocs) {
        final data = doc.data();

        final createdAt = _parseTimestamp(data['createdAt']) ??
            _parseTimestamp(data['fechaCreacion']) ??
            _parseTimestamp(data['fecha']);

        if (createdAt == null) continue;

        final orderDay =
            DateTime(createdAt.year, createdAt.month, createdAt.day);
        if (orderDay != todayKey) continue;

        totalSales += (data['total'] as num?)?.toDouble() ?? 0;
        count++;
      }

      return AsyncValue.data(count == 0 ? 0.0 : totalSales / count);
    },
    loading: () => const AsyncValue.loading(),
    error: (e, st) => AsyncValue.error(e, st),
  );
});

final orderStatusRecentPedidosDocsProvider =
    StreamProvider<List<QueryDocumentSnapshot<Map<String, dynamic>>>>((ref) {
  final firestore = ref.watch(firestoreProvider);
  final now = DateTime.now();
  final startDate = DateTime(now.year, now.month, now.day)
      .subtract(const Duration(days: 6));
  return firestore
      .collection('pedido')
      .where(
        'createdAt',
        isGreaterThanOrEqualTo: Timestamp.fromDate(startDate),
      )
      .snapshots()
      .map((snap) => snap.docs);
});

final orderStatusSummaryProvider =
    Provider<AsyncValue<List<OrderStatusMetric>>>((ref) {
  final snapAsync = ref.watch(orderStatusRecentPedidosDocsProvider);
  return snapAsync.when(
    data: (docs) {
      final now = DateTime.now();
      final startDate = DateTime(now.year, now.month, now.day)
          .subtract(const Duration(days: 6));

      final counts = <String, int>{
        'pendiente': 0,
        'preparando': 0,
        'terminado': 0,
        'cancelado': 0,
      };

      for (final doc in docs) {
        final data = doc.data();

        final createdAt = _parseTimestamp(data['createdAt']) ??
            _parseTimestamp(data['fechaCreacion']) ??
            _parseTimestamp(data['fecha']);

        if (createdAt == null) continue;

        final dayKey = DateTime(createdAt.year, createdAt.month, createdAt.day);
        if (dayKey.isBefore(startDate)) continue;

        final status =
            (data['status'] ?? data['estado'] ?? '').toString().toLowerCase();
        if (counts.containsKey(status)) {
          counts[status] = counts[status]! + 1;
        }
      }

      return AsyncValue.data(
        counts.entries
            .map((entry) =>
                OrderStatusMetric(status: entry.key, count: entry.value))
            .toList(),
      );
    },
    loading: () => const AsyncValue.loading(),
    error: (e, st) => AsyncValue.error(e, st),
  );
});

class _ProductAccumulator {
  final String name;
  int quantity;
  double total;
  String category;

  _ProductAccumulator({required this.name, required this.category})
      : quantity = 0,
        total = 0.0;
}

//Providers Users
final registerUserControllerProvider = Provider<UserController>((ref) {
  final controller = UserController();
  ref.onDispose(() {
    controller.dispose();
  });
  return controller;
});

final isContactInfoValidProvider = StateProvider<bool>((ref) => false);
final isCredentialsValidProvider = StateProvider<bool>((ref) => false);
final userTempProvider = StateProvider<UserModel?>((ref) => null);

final usersProvider =
    StreamProvider.family<List<UserModel>, String>((ref, rol) {
  final firestore = ref.watch(firestoreProvider);
  return firestore
      .collection('usuario')
      .where('rol', isEqualTo: rol)
      .snapshots()
      .map((snapshot) => snapshot.docs
          .map((doc) => UserModel.fromMap(doc.data(), doc.id))
          .toList());
});

final userManagementControllerProvider =
    Provider<ProductManagementController>((ref) {
  return ProductManagementController();
});

final userByIdProvider =
    StreamProvider.family<UserModel?, String>((ref, userId) {
  final firestore = ref.watch(firestoreProvider);
  return firestore.collection('usuario').doc(userId).snapshots().map((doc) {
    if (!doc.exists) return null;
    return UserModel.fromMap(doc.data()!, doc.id);
  });
});

//Providers Imagenes
class ProfileImageNotifier extends StateNotifier<File?> {
  ProfileImageNotifier() : super(null);

  final ImagePicker _picker = ImagePicker();

  // Método existente mejorado para galería
  Future<void> pickImage() async {
    await pickImageFromSource(ImageSource.gallery);
  }

  // Nuevo método para cámara
  Future<void> pickImageFromCamera() async {
    await pickImageFromSource(ImageSource.camera);
  }

  // Nuevo método para establecer imagen desde path
  void setImageFromPath(String imagePath) {
    state = File(imagePath);
  }

  // Nuevo método para establecer imagen desde File
  void setImageFromFile(File imageFile) {
    state = imageFile;
  }

  void clear() {
    state = null;
  }

  // Método unificado para ambas fuentes
  Future<void> pickImageFromSource(ImageSource source) async {
    if (kIsWeb) {
      SnackbarHelper.showInfo('Función no soportada en web');
      return;
    }

    try {
      // Verificar permisos según la fuente
      bool hasPermission = false;

      if (source == ImageSource.camera) {
        hasPermission = await _requestCameraPermission();
      } else {
        hasPermission = await _requestGalleryPermission();
      }

      if (!hasPermission) {
        return; // Los mensajes de error ya se manejan en los métodos de permisos
      }

      final pickedFile = await _picker.pickImage(
        source: source,
        imageQuality: 70,
        maxHeight: 1200,
        maxWidth: 1200,
      );

      if (pickedFile != null) {
        state = File(pickedFile.path);
        source == ImageSource.camera ? 'tomada' : 'seleccionada';
      } else {
        final sourceText = source == ImageSource.camera ? 'tomó' : 'seleccionó';
        SnackbarHelper.showWarning('No se $sourceText ninguna imagen');
      }
    } catch (e) {
      final sourceText = source == ImageSource.camera
          ? 'tomar la foto'
          : 'seleccionar la imagen';
      SnackbarHelper.showError('Error al $sourceText: $e');
    }
  }

  // Método privado para permisos de galería
  Future<bool> _requestGalleryPermission() async {
    try {
      if (Platform.isAndroid) {
        // Para Android 13+ usar permission.photos, para versiones anteriores usar storage
        final deviceInfo = await DeviceInfoPlugin().androidInfo;

        if (deviceInfo.version.sdkInt >= 33) {
          // Android 13+
          var photosStatus = await Permission.photos.status;
          if (!photosStatus.isGranted && !photosStatus.isLimited) {
            photosStatus = await Permission.photos.request();
            if (!photosStatus.isGranted && !photosStatus.isLimited) {
              if (photosStatus.isPermanentlyDenied) {
                SnackbarHelper.showError(
                    'Permiso de galería denegado permanentemente. Ve a Configuración para habilitarlo.');
                await openAppSettings();
              } else {
                SnackbarHelper.showWarning(
                    'Se necesita permiso para acceder a las fotos');
              }
              return false;
            }
          }
        } else {
          // Android < 13
          var storageStatus = await Permission.storage.status;
          if (!storageStatus.isGranted) {
            storageStatus = await Permission.storage.request();
            if (!storageStatus.isGranted) {
              if (storageStatus.isPermanentlyDenied) {
                SnackbarHelper.showError(
                    'Permiso de almacenamiento denegado permanentemente. Ve a Configuración para habilitarlo.');
                await openAppSettings();
              } else {
                SnackbarHelper.showWarning(
                    'Se necesita permiso para acceder al almacenamiento');
              }
              return false;
            }
          }
        }
      } else if (Platform.isIOS) {
        var photosStatus = await Permission.photos.status;
        if (!photosStatus.isGranted && !photosStatus.isLimited) {
          photosStatus = await Permission.photos.request();
          if (!photosStatus.isGranted && !photosStatus.isLimited) {
            if (photosStatus.isPermanentlyDenied) {
              SnackbarHelper.showError(
                  'Permiso de galería denegado permanentemente. Ve a Configuración para habilitarlo.');
              await openAppSettings();
            } else {
              SnackbarHelper.showWarning(
                  'Se necesita permiso para acceder a las fotos');
            }
            return false;
          }
        }
      }

      return true;
    } catch (e) {
      SnackbarHelper.showError('Error al verificar permisos de galería: $e');
      return false;
    }
  }

  // Método privado para permisos de cámara
  Future<bool> _requestCameraPermission() async {
    try {
      var cameraStatus = await Permission.camera.status;
      if (!cameraStatus.isGranted) {
        cameraStatus = await Permission.camera.request();
        if (!cameraStatus.isGranted) {
          if (cameraStatus.isPermanentlyDenied) {
            SnackbarHelper.showError(
                'Permiso de cámara denegado permanentemente. Ve a Configuración para habilitarlo.');
            await openAppSettings();
          } else {
            SnackbarHelper.showWarning(
                'Se necesita permiso para acceder a la cámara');
          }
          return false;
        }
      }

      return true;
    } catch (e) {
      SnackbarHelper.showError('Error al verificar permisos de cámara: $e');
      return false;
    }
  }

  void clearImage() {
    state = null;
  }
}

final profileImageProvider =
    StateNotifierProvider<ProfileImageNotifier, File?>((ref) {
  return ProfileImageNotifier();
});

//Providers Category
final isValidFieldsProvider = StateProvider<bool>((ref) => false);

final registerCategoryControllerProvider =
    Provider<RegisterCategoryController>((ref) {
  final controller = RegisterCategoryController();
  ref.onDispose(() {
    controller.dispose();
  });
  return controller;
});

final categoryDisponibleProvider = StreamProvider<List<CategoryModel>>((ref) {
  final firestore = ref.watch(firestoreProvider);
  return firestore.collection('categoria').snapshots().map((snapshot) {
    return snapshot.docs.map((doc) {
      return CategoryModel.fromMap(doc.data(), doc.id);
    }).toList();
  });
});

//Providers Productos
final registerProductoControllerProvider =
    Provider<RegisterProductoController>((ref) {
  final controller = RegisterProductoController();
  ref.onDispose(() {
    controller.dispose();
  });
  return controller;
});

final productsProvider = StreamProvider<List<ProductModel>>((ref) {
  final firestore = ref.watch(firestoreProvider);
  return firestore.collection('producto').snapshots().map((snapshot) {
    return snapshot.docs.map((doc) {
      return ProductModel.fromMap(doc.data(), doc.id);
    }).toList();
  });
});

List<TopProductMetric> _computeTopProductsFromOrdersAndProducts(
  List<QueryDocumentSnapshot<Map<String, dynamic>>> paidOrderDocs,
  List<ProductModel> products,
) {
  const bebidasCategoryId = 'VMWrjjgBYcV8ZnkqeAWy';
  final clock = DateTime.now();
  final startDate =
      DateTime(clock.year, clock.month, clock.day).subtract(const Duration(days: 6));

  final productCategoryById = <String, String>{};
  for (final p in products) {
    productCategoryById[p.id] = p.category;
  }

  final aggregated = <String, _ProductAccumulator>{};

  for (final doc in paidOrderDocs) {
    final data = doc.data();

    final createdAt = _parseTimestamp(data['createdAt']) ??
        _parseTimestamp(data['fechaCreacion']) ??
        _parseTimestamp(data['fecha']);
    if (createdAt == null) continue;

    final dayKey = DateTime(createdAt.year, createdAt.month, createdAt.day);
    if (dayKey.isBefore(startDate)) continue;

    final items = data['items'] ?? data['productos'];
    if (items is! List) continue;

    for (final item in items) {
      if (item is! Map<String, dynamic>) continue;

      final productId =
          (item['productId'] ?? item['id'] ?? item['productoId'] ?? '')
              .toString();
      final categoryId = productCategoryById[productId] ?? '';

      if (categoryId == bebidasCategoryId) continue;

      final name = (item['name'] ?? item['nombre'] ?? 'Producto').toString();
      final quantity = (item['quantity'] ?? item['cantidad'] ?? 0) as num?;
      final price = (item['price'] ?? item['precio'] ?? 0) as num?;

      final safeQuantity = quantity?.toInt() ?? 0;
      if (safeQuantity == 0) continue;

      final safeTotal = (price?.toDouble() ?? 0) * safeQuantity;

      final key = productId.isNotEmpty ? productId : name;

      final accumulator = aggregated.putIfAbsent(
        key,
        () => _ProductAccumulator(name: name, category: categoryId),
      );

      accumulator.quantity += safeQuantity;
      accumulator.total += safeTotal;
    }
  }

  final result = aggregated.values
      .map((value) => TopProductMetric(
            name: value.name,
            quantity: value.quantity,
            total: value.total,
            category: value.category,
          ))
      .toList();

  result.sort((a, b) => b.quantity.compareTo(a.quantity));
  return result.take(5).toList();
}

final topProductsProvider =
    Provider<AsyncValue<List<TopProductMetric>>>((ref) {
  final ordersAsync = ref.watch(adminPaidPedidosDocsProvider);
  final productsAsync = ref.watch(productsProvider);

  return ordersAsync.when(
    loading: () => const AsyncValue.loading(),
    error: (e, st) => AsyncValue.error(e, st),
    data: (paidOrderDocs) {
      return productsAsync.when(
        loading: () => const AsyncValue.loading(),
        error: (e, st) => AsyncValue.error(e, st),
        data: (products) => AsyncValue.data(
              _computeTopProductsFromOrdersAndProducts(paidOrderDocs, products),
            ),
      );
    },
  );
});

final productsProviderCategory =
    StreamProvider.family<List<ProductModel>, String>((ref, categoryId) {
  final firestore = ref.watch(firestoreProvider);
  return firestore
      .collection('producto')
      .where('categoryId', isEqualTo: categoryId)
      .snapshots()
      .map((snapshot) {
    return snapshot.docs.map((doc) {
      return ProductModel.fromMap(doc.data(), doc.id);
    }).toList();
  });
});

final productManagementControllerProvider =
    Provider<ProductManagementController>((ref) {
  return ProductManagementController();
});

final comboManagementControllerProvider =
    Provider<ComboManagementController>((ref) {
  return ComboManagementController();
});

// Provider para obtener un producto específico por ID
final productByIdProvider =
    StreamProvider.family<ProductModel?, String>((ref, productId) {
  final firestore = ref.watch(firestoreProvider);
  return firestore
      .collection('producto')
      .doc(productId)
      .snapshots()
      .map((snapshot) {
    if (snapshot.exists && snapshot.data() != null) {
      return ProductModel.fromMap(snapshot.data()!, snapshot.id);
    }
    return null;
  });
});

// Provider para el controller de edición
final editProductControllerProvider = Provider<EditProductController>((ref) {
  return EditProductController();
});

//Providers Additionals
final registerAdditionalControllerProvider =
    Provider<RegisterAdditionalController>((ref) {
  final controller = RegisterAdditionalController();
  ref.onDispose(() {
    controller.dispose();
  });
  return controller;
});

final additionalProvider = StreamProvider<List<AdditionalModel>>((ref) {
  final firestore = ref.watch(firestoreProvider);
  return firestore.collection('adicional').snapshots().map((snapshot) {
    return snapshot.docs
        .map((doc) => AdditionalModel.fromMap(doc.data(), doc.id))
        .toList();
  });
});

final additionalsProvider = StreamProvider<List<AdditionalModel>>((ref) {
  final firestore = ref.watch(firestoreProvider);
  return firestore.collection('adicional').snapshots().map((snapshot) {
    return snapshot.docs
        .map((doc) => AdditionalModel.fromMap(doc.data(), doc.id))
        .toList();
  });
});

//Providers Combos
final registerComboControllerProvider =
    Provider<RegisterComboController>((ref) {
  final controller = RegisterComboController();
  ref.onDispose(() {
    controller.dispose();
  });
  return controller;
});

final registerComboControllerNotifierProvider =
    StateNotifierProvider<RegisterComboController, void>((ref) {
  return RegisterComboController();
});

final editComboControllerProvider =
    StateNotifierProvider<EditComboController, void>((ref) {
  return EditComboController();
});

// Provider para productos seleccionados del combo (máximo 5)
final selectedComboProductsProvider =
    StateProvider<List<ProductModel>>((ref) => []);

// Provider para obtener todos los combos
final combosProvider = StreamProvider<List<ComboModel>>((ref) {
  final firestore = ref.watch(firestoreProvider);
  return firestore.collection('combo').snapshots().map((snapshot) {
    return snapshot.docs.map((doc) {
      final data = doc.data();
      // Parsear los productos desde el array de IDs o referencias
      final productsData = data['products'] as List<dynamic>? ?? [];
      final products = productsData
          .map((item) {
            if (item is Map<String, dynamic>) {
              return ProductModel.fromMap(item, item['id'] ?? '');
            }
            return null;
          })
          .whereType<ProductModel>()
          .toList();

      return ComboModel(
        id: doc.id,
        name: data['name'] as String,
        price: (data['price'] as num).toDouble(),
        photo: data['photo'] as String?,
        timePreparation: data['timePreparation'] as int? ?? 0,
        products: products,
        disponible: data['disponible'] as bool? ?? true,
      );
    }).toList();
  });
});

// Provider para obtener un combo específico por ID
final comboByIdProvider =
    StreamProvider.family<ComboModel?, String>((ref, comboId) {
  final firestore = ref.watch(firestoreProvider);
  return firestore.collection('combo').doc(comboId).snapshots().map((snapshot) {
    if (snapshot.exists && snapshot.data() != null) {
      final data = snapshot.data()!;
      // Parsear los productos desde el array
      final productsData = data['products'] as List<dynamic>? ?? [];
      final products = productsData
          .map((item) {
            if (item is Map<String, dynamic>) {
              return ProductModel.fromMap(item, item['id'] ?? '');
            }
            return null;
          })
          .whereType<ProductModel>()
          .toList();

      return ComboModel(
        id: snapshot.id,
        name: data['name'] as String,
        price: (data['price'] as num).toDouble(),
        photo: data['photo'] as String?,
        timePreparation: data['timePreparation'] as int? ?? 0,
        products: products,
        disponible: data['disponible'] as bool? ?? true,
      );
    }
    return null;
  });
});

//Providers Mesas
final mesaControllerProvider = Provider<MesaController>((ref) {
  final controller = MesaController();
  ref.onDispose(() {
    controller.dispose();
  });
  return controller;
});

final isMesaFieldsValidProvider = StateProvider<bool>((ref) => false);

final mesasProvider = StreamProvider<List<MesaModel>>((ref) {
  final firestore = ref.watch(firestoreProvider);
  return firestore.collection('mesa').snapshots().map((snapshot) {
    final mesas = snapshot.docs
        .map((doc) => MesaModel.fromMap(doc.data(), doc.id))
        .toList();
    // Ordenar las mesas por ID numérico ascendente
    mesas.sort((a, b) => a.id.compareTo(b.id));
    return mesas;
  });
});

final mesasDisponiblesProvider = StreamProvider<List<MesaModel>>((ref) {
  final firestore = ref.watch(firestoreProvider);
  return firestore
      .collection('mesa')
      .where('estado', isEqualTo: 'disponible')
      .snapshots()
      .map((snapshot) {
    final mesas = snapshot.docs.map((doc) {
      return MesaModel.fromMap(doc.data(), doc.id);
    }).toList();
    // Ordenar las mesas por ID numérico ascendente
    mesas.sort((a, b) => a.id.compareTo(b.id));
    return mesas;
  });
});

final mesasOcupadasProvider = StreamProvider<List<MesaModel>>((ref) {
  final firestore = ref.watch(firestoreProvider);
  return firestore
      .collection('mesa')
      .where('estado', isEqualTo: 'ocupada')
      .snapshots()
      .map((snapshot) {
    final mesas = snapshot.docs.map((doc) {
      return MesaModel.fromMap(doc.data(), doc.id);
    }).toList();
    // Ordenar las mesas por ID numérico ascendente
    mesas.sort((a, b) => a.id.compareTo(b.id));
    return mesas;
  });
});
