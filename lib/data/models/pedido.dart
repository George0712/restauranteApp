import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:restaurante_app/core/value_objects/value_objects.dart';
export 'package:restaurante_app/core/value_objects/value_objects.dart';

class ItemPedido {
  final String id;
  final String nombre;
  final MoneyAmount precio;
  final int cantidad;
  final String? notas;
  final String? productId;
  final int? tiempoPreparacion;
  final List<Map<String, dynamic>>? adicionales;
  final bool isPrepared; // ✅ NUEVO: Estado de preparación individual del item

  ItemPedido({
    required this.id,
    required this.nombre,
    required this.precio,
    required this.cantidad,
    this.notas,
    this.productId,
    this.tiempoPreparacion,
    this.adicionales,
    this.isPrepared = false, // ✅ Por defecto no preparado
  });

  // En fromJson:
  factory ItemPedido.fromJson(Map<String, dynamic> json) {
  return ItemPedido(
    id: json['productId'] ?? json['id'] ?? '',
    nombre: json['name'] ?? json['nombre'] ?? '',
    precio: MoneyAmount((json['price'] as num?)?.toDouble() ?? 0.0),
    cantidad: json['quantity'] ?? json['cantidad'] ?? 1,
    notas: json['notes'] ?? json['notas'],
    productId: json['productId'],
    tiempoPreparacion: json['tiempoPreparacion'] ?? json['prepTime'],
    adicionales: _parseAdicionales(json['adicionales']),
    isPrepared: json['isPrepared'] ?? false, // ✅ NUEVO
  );
}

// ✅ FUNCIÓN HELPER PARA PARSING SEGURO:
static List<Map<String, dynamic>>? _parseAdicionales(dynamic adicionalesData) {
  if (adicionalesData == null) return null;
  
  try {
    if (adicionalesData is List) {
      return adicionalesData
          .where((item) => item != null && item is Map<String, dynamic>)
          .map((item) => item as Map<String, dynamic>)
          .toList();
    }
  } catch (e) {
    developer.log("Error parseando adicionales: $e", error: e);
  }
  
  return null;
}


  // En toJson:
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': nombre,
      'price': precio.value,
      'quantity': cantidad,
      'notes': notas,
      'productId': productId,
      'tiempoPreparacion': tiempoPreparacion,
      'adicionales': adicionales,
      'isPrepared': isPrepared, // ✅ NUEVO
    };
  }

  // ✅ NUEVO: Método para crear una copia con campos modificados
  ItemPedido copyWith({
    String? id,
    String? nombre,
    MoneyAmount? precio,
    int? cantidad,
    String? notas,
    String? productId,
    int? tiempoPreparacion,
    List<Map<String, dynamic>>? adicionales,
    bool? isPrepared,
  }) {
    return ItemPedido(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      precio: precio ?? this.precio,
      cantidad: cantidad ?? this.cantidad,
      notas: notas ?? this.notas,
      productId: productId ?? this.productId,
      tiempoPreparacion: tiempoPreparacion ?? this.tiempoPreparacion,
      adicionales: adicionales ?? this.adicionales,
      isPrepared: isPrepared ?? this.isPrepared,
    );
  }
}


class Pedido {
  final OrderId id;
  final String status;
  final String mode;
  final MoneyAmount subtotal;
  final MoneyAmount total;
  final String? tableNumber; 
  final DateTime? updatedAt;
  final DateTime? createdAt;
  final List<ItemPedido> items;
  final List<ItemPedido> initialItems;
  final List<PedidoAdicion> extras;
  final String? cliente;
  final String? notas;
  final String? meseroId;
  final String? meseroNombre;

  final TableId mesaId;           // Número real de la mesa (1, 2, 3, etc.)
  final String? mesaNombre;    // "Mesa 3" - información legible
  final String? clienteNombre; // Nombre del cliente para historial
  final String? clienteTelefono; // Telefono del cliente (domicilio / para llevar)
  final String? clienteDireccion; // Direccion de entrega
  final String? clienteReferencia; // Referencia extra para la entrega

  // CAMPO PARA RASTREAR QUIÉN CANCELÓ EL PEDIDO:
  final String? cancelledBy;   // 'cocina' o 'mesero'
  final bool pagado;
  final String? paymentStatus;

  Pedido({
    required this.id,
    required this.status,
    required this.mode,
    required this.subtotal,
    required this.total,
    required this.mesaId,
    this.tableNumber,
    this.updatedAt,
    this.createdAt,
    required this.items,
    this.initialItems = const [],
    this.extras = const [],
    this.cliente,
    this.notas,
    this.meseroId,
    this.meseroNombre,
    this.mesaNombre,
    this.clienteNombre,
    this.clienteTelefono,
    this.clienteDireccion,
    this.clienteReferencia,
    this.cancelledBy,
    this.pagado = false,
    this.paymentStatus,
  });

  String get estado => status;
  String get modo => mode;
  int get mesaIdLegacy {
    return mesaId.value ?? 0;
  }
  String get tableUuid => tableNumber ?? '';
  DateTime get fecha => updatedAt ?? createdAt ?? DateTime.now();
  double? get propina => null;
  double get totalConPropina => total.value;
  int get totalPreparationTime => items.fold(0, (sum, item) => sum + (item.tiempoPreparacion ?? 0));


  factory Pedido.fromJson(Map<String, dynamic> json) {
    return Pedido(
      id: OrderId(json['id'] ?? ''),
      status: json['status'] ?? 'pendiente',
      mode: json['mode'] ?? 'mesa',
      subtotal: MoneyAmount((json['subtotal'] as num?)?.toDouble() ?? 0.0),
      total: MoneyAmount((json['total'] as num?)?.toDouble() ?? 0.0),
      tableNumber: json['tableNumber'],
      updatedAt: json['updatedAt'] != null
          ? (json['updatedAt'] as Timestamp).toDate()
          : null,
      createdAt: json['createdAt'] != null
          ? (json['createdAt'] as Timestamp).toDate()
          : null,
      items: _parsePedidoItems(json['items']),
      initialItems:
          _parsePedidoItems(json['initialItems'] ?? json['items']),
      extras: _parseExtras(json['extrasHistory']),
      cliente: json['cliente'],
      notas: json['notas'],
      meseroId: json['meseroId'],
      meseroNombre: json['meseroNombre'],
      // ✅ Nuevos campos:
      mesaId: TableId(json['mesaId'] as int?),
      mesaNombre: json['mesaNombre'],
      clienteNombre: json['clienteNombre'],
      clienteTelefono: json['clienteTelefono'] ??
          json['customerPhone'] ??
          json['phone'] ??
          json['telefono'],
      clienteDireccion: json['clienteDireccion'] ??
          json['customerAddress'] ??
          json['address'] ??
          json['direccion'],
      clienteReferencia: json['clienteReferencia'] ??
          json['customerReference'] ??
          json['reference'] ??
          json['referencia'],
      cancelledBy: json['cancelledBy'],
      pagado: json['pagado'] == true,
      paymentStatus: json['paymentStatus'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id.value,
      'status': status,
      'mode': mode,
      'subtotal': subtotal.value,
      'total': total.value,
      'tableNumber': tableNumber,
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : null,
      'items': items.map((item) => item.toJson()).toList(),
      'initialItems': initialItems.map((item) => item.toJson()).toList(),
      if (extras.isNotEmpty)
        'extrasHistory': extras.map((extra) => extra.toJson()).toList(),
      'cliente': cliente,
      'notas': notas,
      'meseroId': meseroId,
      'meseroNombre': meseroNombre,
      'mesaId': mesaId.value,
      'mesaNombre': mesaNombre,
      'clienteNombre': clienteNombre,
      if (clienteTelefono != null && clienteTelefono!.isNotEmpty)
        'clienteTelefono': clienteTelefono,
      if (clienteDireccion != null && clienteDireccion!.isNotEmpty)
        'clienteDireccion': clienteDireccion,
      if (clienteReferencia != null && clienteReferencia!.isNotEmpty)
        'clienteReferencia': clienteReferencia,
      'cancelledBy': cancelledBy,
      'pagado': pagado,
      if (paymentStatus != null) 'paymentStatus': paymentStatus,
    };
  }

  // Función helper para parsing seguro de items
  static List<ItemPedido> _parsePedidoItems(dynamic itemsData) {
    if (itemsData == null) return [];

    try {
      if (itemsData is List) {
        return itemsData
            .where((item) => item != null && item is Map<String, dynamic>)
            .map((item) => ItemPedido.fromJson(item as Map<String, dynamic>))
            .toList();
      }
    } catch (e) {
      developer.log("Error parseando items: $e", error: e);
    }

    return [];
  }

  static List<PedidoAdicion> _parseExtras(dynamic extrasData) {
    if (extrasData == null) return const [];

    try {
      if (extrasData is List) {
        return extrasData
            .where((extra) => extra != null && extra is Map<String, dynamic>)
            .map(
              (extra) =>
                  PedidoAdicion.fromJson(extra as Map<String, dynamic>),
            )
            .toList();
      }
    } catch (e) {
      developer.log('Error parseando historial de extras: $e', error: e);
    }

    return const [];
  }
}

class PedidoAdicion {
  final List<ItemPedido> items;
  final DateTime? createdAt;
  final String? meseroNombre;

  const PedidoAdicion({
    required this.items,
    this.createdAt,
    this.meseroNombre,
  });

  factory PedidoAdicion.fromJson(Map<String, dynamic> json) {
    DateTime? fecha;
    final createdRaw = json['createdAt'];
    if (createdRaw is Timestamp) {
      fecha = createdRaw.toDate();
    } else if (createdRaw is DateTime) {
      fecha = createdRaw;
    }

    return PedidoAdicion(
      items: Pedido._parsePedidoItems(json['items']),
      createdAt: fecha,
      meseroNombre: json['meseroNombre'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'items': items.map((item) => item.toJson()).toList(),
      if (createdAt != null) 'createdAt': Timestamp.fromDate(createdAt!),
      if (meseroNombre != null) 'meseroNombre': meseroNombre,
    };
  }
}

abstract class PedidoStatus {
  static const String nuevo = 'nuevo';
  static const String pendiente = 'pendiente';
  static const String preparando = 'preparando';
  static const String terminado = 'terminado';
  static const String completado = 'completado';
  static const String entregado = 'entregado';
  static const String pagado = 'pagado';
  static const String cancelado = 'cancelado';

  static String label(String s) {
    switch (s.toLowerCase()) {
      case nuevo: return 'Nuevo';
      case pendiente: return 'Pendiente';
      case preparando: return 'En preparación';
      case terminado: return 'Terminado';
      case completado: return 'Completado';
      case entregado: return 'Entregado';
      case pagado: return 'Pagado';
      case cancelado: return 'Cancelado';
      default: return s;
    }
  }

  static int color(String s) {
    switch (s.toLowerCase()) {
      case pendiente: return 0xFFF97316;
      case preparando: return 0xFFF59E0B;
      case terminado: return 0xFF10B981;
      case entregado: return 0xFF38BDF8;
      case pagado: return 0xFF8B5CF6;
      case cancelado: return 0xFF94A3B8;
      default: return 0xFF64748B;
    }
  }
}

abstract class PaymentStatus {
  static const String pending = 'pending';
  static const String paid = 'paid';
  static const String voided = 'void';

  static String label(String s) {
    switch (s.toLowerCase()) {
      case pending: return 'Pendiente';
      case paid: return 'Pagado';
      case voided: return 'Anulado';
      default: return s;
    }
  }
}


abstract class UserRole {
  static const String admin = 'admin';
  static const String mesero = 'mesero';
  static const String cocinero = 'cocinero';
}

abstract class MesaEstado {
  static const String disponible = 'disponible';
  static const String ocupada = 'ocupada';
  static const String reservada = 'reservada';

  static String label(String s) {
    switch (s.toLowerCase()) {
      case disponible: return 'Disponible';
      case ocupada: return 'Ocupada';
      case reservada: return 'Reservada';
      default: return s;
    }
  }

  static int color(String s) {
    switch (s.toLowerCase()) {
      case disponible: return 0xFF34D399;
      case ocupada: return 0xFFF59E0B;
      case reservada: return 0xFF60A5FA;
      default: return 0xFF94A3B8;
    }
  }
}

extension PedidoFormatting on Pedido {
  String get friendlyId => id.short;

  String get timeDisplay {
    final now = DateTime.now();
    final reference = createdAt ?? now;
    final difference = now.difference(reference);

    if (difference.inMinutes < 1) {
      return 'Hace instantes';
    } else if (difference.inMinutes < 60) {
      return 'Hace ${difference.inMinutes} min';
    } else if (difference.inHours < 24) {
      final minutes = difference.inMinutes % 60;
      return 'Hace ${difference.inHours}h ${minutes}m';
    } else {
      final days = difference.inDays;
      return 'Hace ${days}d';
    }
  }

  String get createdDisplay {
    final date = createdAt ?? updatedAt ?? DateTime.now();
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  int get totalPreparationTime {
    int totalTime = 0;
    for (final item in items) {
      if (item.tiempoPreparacion != null && item.tiempoPreparacion! > 0) {
        totalTime += (item.tiempoPreparacion! * item.cantidad).toInt();
      } else {
        totalTime += (15 * item.cantidad).toInt();
      }
    }
    return totalTime;
  }
}
