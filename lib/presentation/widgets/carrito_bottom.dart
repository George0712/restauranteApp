import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restaurante_app/presentation/controllers/mesero/carrito_controller.dart';
import 'package:restaurante_app/presentation/providers/admin/admin_provider.dart';
import 'package:restaurante_app/presentation/providers/login/auth_service.dart';
import 'package:restaurante_app/presentation/providers/mesero/pedidos_provider.dart';
import 'carrito/carrito_summary_card.dart';
import 'carrito/carrito_items_list.dart';
import 'carrito/carrito_actions_panel.dart';

class CarritoBottomSheet extends ConsumerWidget {
  final VoidCallback onConfirmarSinPagar;
  final VoidCallback onConfirmarYPagar;
  final VoidCallback onRegistrarPago;
  final VoidCallback onModificarPedido;
  final VoidCallback onCancelarPedido;
  final VoidCallback onActualizarPedido;
  final VoidCallback onReportIssue;
  final VoidCallback onGenerarTicket;
  final VoidCallback? onVerTicket;
  final VoidCallback? onConfirmarYPagarTakeaway;
  final VoidCallback? onConfirmarYPagarDelivery;
  final String? pedidoId;
  final String? orderMode;

  const CarritoBottomSheet({
    super.key,
    required this.onConfirmarSinPagar,
    required this.onConfirmarYPagar,
    required this.onRegistrarPago,
    required this.onModificarPedido,
    required this.onCancelarPedido,
    required this.onActualizarPedido,
    required this.onReportIssue,
    required this.onGenerarTicket,
    this.onVerTicket,
    this.onConfirmarYPagarTakeaway,
    this.onConfirmarYPagarDelivery,
    this.pedidoId,
    this.orderMode,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final carrito = ref.watch(carritoProvider);
    final adicionalesAsync = ref.watch(additionalProvider);
    final carritoController = ref.watch(carritoControllerProvider);
    final isAdmin = ref.watch(isAdminProvider);
    final pedidoAsync = ref.watch(pedidoPorIdProvider(pedidoId));
    
    final totalItems = carrito.fold<int>(0, (total, item) => total + item.cantidad);
    final heightFactor = totalItems >= 4 ? 0.96 : 0.82;

    return FractionallySizedBox(
      heightFactor: heightFactor,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF1A1A2E), Color(0xFF14162B)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDragHandle(),
                const SizedBox(height: 20),
                _buildTitulo(),
                const SizedBox(height: 12),
                Expanded(
                  child: adicionalesAsync.when(
                    data: (adicionales) => ListView(
                      padding: EdgeInsets.zero,
                      children: [
                        CarritoSummaryCard(
                          total: carritoController.calcularTotal(),
                          cantidadTotal: totalItems,
                        ),
                        const SizedBox(height: 16),
                        CarritoItemsList(
                          carrito: carrito,
                          adicionales: adicionales,
                          pedidoId: pedidoId,
                          pedidoAsync: pedidoAsync,
                        ),
                      ],
                    ),
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (error, _) => Center(child: Text('Error: $error')),
                  ),
                ),
                const SizedBox(height: 12),
                CarritoActionsPanel(
                  pedidoId: pedidoId,
                  orderMode: orderMode,
                  carrito: carrito,
                  isAdmin: isAdmin,
                  pedidoAsync: pedidoAsync,
                  onConfirmarSinPagar: onConfirmarSinPagar,
                  onConfirmarYPagar: onConfirmarYPagar,
                  onRegistrarPago: onRegistrarPago,
                  onModificarPedido: onModificarPedido,
                  onCancelarPedido: onCancelarPedido,
                  onActualizarPedido: onActualizarPedido,
                  onReportIssue: onReportIssue,
                  onGenerarTicket: onGenerarTicket,
                  onConfirmarYPagarTakeaway: onConfirmarYPagarTakeaway,
                  onConfirmarYPagarDelivery: onConfirmarYPagarDelivery,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDragHandle() {
    return Center(
      child: Container(
        width: 40,
        height: 5,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  Widget _buildTitulo() {
    const titleStyle = TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white);
    if (pedidoId == null) return const Text('Carrito del pedido', style: titleStyle);

    final shortId = pedidoId!.length > 8 ? pedidoId!.substring(0, 8) : pedidoId!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Resumen del pedido', style: titleStyle),
        const SizedBox(height: 4),
        Text('ID: $shortId', style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.7), fontWeight: FontWeight.w500)),
      ],
    );
  }
}
