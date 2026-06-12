import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:restaurante_app/data/models/mesa_model.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Libera mesas y cancela pedidos tras el cierre del turno + periodo de gracia.
class MesaCleanupService {
  MesaCleanupService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance {
    tz.initializeTimeZones();
  }

  static const gracePeriod = Duration(hours: 2);

  static const _estadosFinalesPedido = {
    'cancelado',
    'pagado',
    'cerrado',
    'finalizado',
  };

  final FirebaseFirestore _firestore;

  DateTime colombiaNow() {
    return tz.TZDateTime.now(tz.getLocation('America/Bogota'));
  }

  DateTime _toColombia(DateTime dateTime) {
    return tz.TZDateTime.from(dateTime, tz.getLocation('America/Bogota'));
  }

  /// Hora de cierre del servicio según el día (misma regla máxima del turno).
  DateTime serviceEndFor(DateTime reference) {
    final col = _toColombia(reference);
    final day = DateTime(col.year, col.month, col.day);

    switch (col.weekday) {
      case DateTime.saturday:
        return day.add(const Duration(days: 1, hours: 2));
      case DateTime.sunday:
        return day.add(const Duration(days: 1));
      default:
        return day.add(const Duration(days: 1));
    }
  }

  DateTime cleanupDeadlineFor(DateTime reference) {
    return serviceEndFor(reference).add(gracePeriod);
  }

  bool shouldReleaseMesa(MesaModel mesa, [DateTime? now]) {
    final estado = mesa.estado.toLowerCase();
    if (estado != 'ocupada' && estado != 'reservada') {
      return false;
    }

    final ahora = _toColombia(now ?? colombiaNow());

    if (estado == 'ocupada') {
      final referencia = mesa.horaOcupacion ?? ahora.subtract(const Duration(days: 1));
      return !ahora.isBefore(cleanupDeadlineFor(referencia));
    }

    final referenciaReserva = mesa.fechaReserva ?? ahora.subtract(const Duration(days: 1));
    return !ahora.isBefore(cleanupDeadlineFor(referenciaReserva));
  }

  Future<int> verificarYLiberarMesas() async {
    final ahora = colombiaNow();
    final snapshot = await _firestore.collection('mesa').get();
    var liberadas = 0;

    for (final doc in snapshot.docs) {
      final mesa = MesaModel.fromMap(doc.data(), doc.id);
      if (!shouldReleaseMesa(mesa, ahora)) {
        continue;
      }

      await liberarMesa(
        mesa,
        motivo: 'Liberación automática por cierre de turno',
      );
      liberadas++;
    }

    return liberadas;
  }

  Future<void> liberarMesa(
    MesaModel mesa, {
    String motivo = 'Liberación manual',
  }) async {
    await _cancelarPedido(mesa.pedidoId, motivo: motivo);

    final updateData = _mesaDisponibleMap();
    final docId = mesa.docId;

    if (docId != null && docId.isNotEmpty) {
      await _firestore.collection('mesa').doc(docId).update(updateData);
      return;
    }

    final query = await _firestore
        .collection('mesa')
        .where('id', isEqualTo: mesa.id)
        .limit(1)
        .get();

    if (query.docs.isEmpty) {
      return;
    }

    await query.docs.first.reference.update(updateData);
  }

  Map<String, dynamic> _mesaDisponibleMap() => {
        'estado': 'disponible',
        'cliente': null,
        'pedidoId': null,
        'horaOcupacion': null,
        'tiempo': null,
        'total': null,
        'fechaReserva': null,
      };

  Future<void> _cancelarPedido(
    String? pedidoId, {
    required String motivo,
  }) async {
    if (pedidoId == null || pedidoId.isEmpty) {
      return;
    }

    final ref = _firestore.collection('pedido').doc(pedidoId);
    final snapshot = await ref.get();
    if (!snapshot.exists) {
      return;
    }

    final status =
        (snapshot.data()?['status'] as String?)?.toLowerCase() ?? '';
    if (_estadosFinalesPedido.contains(status)) {
      return;
    }

    await ref.update({
      'status': 'cancelado',
      'cancelledAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'cancelReason': motivo,
    });
  }
}
