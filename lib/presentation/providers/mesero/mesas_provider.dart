import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restaurante_app/data/models/mesa_model.dart';
import 'package:restaurante_app/data/models/pedido.dart';

class MesaActions {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> editarMesa(MesaModel mesa) async {
    try {
      final querySnapshot = await _firestore
          .collection('mesa')
          .where('id', isEqualTo: mesa.id)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        final documentId = querySnapshot.docs.first.id;
        await _firestore.collection('mesa').doc(documentId).update(mesa.toMap());
      }
    } catch (e) {
      developer.log('Error al editar mesa: $e', error: e);
    }
  }

  Future<void> eliminarMesa(int id) async {
    try {
      final querySnapshot = await _firestore
          .collection('mesa')
          .where('id', isEqualTo: id)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        final documentId = querySnapshot.docs.first.id;
        await _firestore.collection('mesa').doc(documentId).delete();
      }
    } catch (e) {
      developer.log('Error al eliminar mesa: $e', error: e);
    }
  }
}

final mesaActionsProvider = Provider((ref) => MesaActions());


// Provider para obtener mesas en tiempo real desde Firestore
final mesasStreamProvider = StreamProvider<List<MesaModel>>((ref) {
  final firestore = FirebaseFirestore.instance;
  return firestore.collection('mesa').snapshots().map((snapshot) {
    final mesas = snapshot.docs.map((doc) {
      final data = doc.data();
      final rawEstado = (data['estado'] ?? '').toString().toLowerCase();
      
      // Normalización de estados heredados
      String normalizedEstado = MesaEstado.disponible;
      if (rawEstado == 'ocupada' || rawEstado == 'en uso' || rawEstado == 'en servicio' || rawEstado == 'activo' || rawEstado == 'asignada') {
        normalizedEstado = MesaEstado.ocupada;
      } else if (rawEstado == 'reservada') {
        normalizedEstado = MesaEstado.reservada;
      }
      
      return MesaModel.fromMap({...data, 'estado': normalizedEstado}, doc.id);
    }).toList();
    
    // Ordenar las mesas por ID numérico ascendente
    mesas.sort((a, b) => a.id.compareTo(b.id));
    return mesas;
  });
});
