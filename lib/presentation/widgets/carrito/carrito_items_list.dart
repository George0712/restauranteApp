import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restaurante_app/data/models/additonal_model.dart';
import 'package:restaurante_app/data/models/item_carrito_model.dart';
import 'package:restaurante_app/presentation/widgets/carrito_item_slide.dart';

class CarritoItemsList extends StatelessWidget {
  final List<ItemCarrito> carrito;
  final List<AdditionalModel> adicionales;
  final String? pedidoId;
  final AsyncValue<Map<String, dynamic>?> pedidoAsync;

  const CarritoItemsList({
    super.key,
    required this.carrito,
    required this.adicionales,
    this.pedidoId,
    required this.pedidoAsync,
  });

  @override
  Widget build(BuildContext context) {
    if (carrito.isEmpty) return _buildCarritoVacio();

    return Column(
      children: carrito.asMap().entries.map((entry) {
        final index = entry.key;
        final item = entry.value;

        final nombresAdicionales = item.modificacionesSeleccionadas.map((id) {
          final adicional = adicionales.firstWhere(
            (a) => a.id == id,
            orElse: () => AdditionalModel(id: id, name: id, price: const MoneyAmount(0.0)),
          );
          return adicional.name;
        }).toList();

        final isReadOnly = _checkIfReadOnly();

        return CarritoItemSlide(
          item: item,
          nombresAdicionales: nombresAdicionales,
          index: index,
          isReadOnly: isReadOnly,
        );
      }).toList(),
    );
  }

  bool _checkIfReadOnly() {
    if (pedidoId == null || !pedidoAsync.hasValue || pedidoAsync.value == null) {
      return false;
    }

    final pedidoData = pedidoAsync.value!;
    final estado = (pedidoData['status'] ?? 'pendiente').toString().toLowerCase();
    final estadoNormalizado = estado.replaceAll(' ', '_');

    const estadosFinalizados = {
      'terminado',
      'entregado',
      'completado',
      'pagado',
      'finalizado',
      'cerrado',
      'listo_para_pago',
    };

    return estadosFinalizados.contains(estadoNormalizado);
  }

  Widget _buildCarritoVacio() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        children: [
          Icon(Icons.shopping_bag_outlined,
              size: 48, color: Colors.white.withValues(alpha: 0.6)),
          const SizedBox(height: 12),
          const Text(
            'Aún no has agregado productos',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 16,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Selecciona artículos para poder enviar el pedido a cocina o generar un ticket.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
