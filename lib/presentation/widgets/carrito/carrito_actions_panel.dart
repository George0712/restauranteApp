import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restaurante_app/data/models/item_carrito_model.dart';
import 'package:restaurante_app/data/models/pedido.dart';

class CarritoActionsPanel extends StatelessWidget {
  final String? pedidoId;
  final String? orderMode;
  final List<ItemCarrito> carrito;
  final bool isAdmin;
  final AsyncValue<Map<String, dynamic>?> pedidoAsync;
  
  final VoidCallback onConfirmarSinPagar;
  final VoidCallback onConfirmarYPagar;
  final VoidCallback onRegistrarPago;
  final VoidCallback onModificarPedido;
  final VoidCallback onCancelarPedido;
  final VoidCallback onActualizarPedido;
  final VoidCallback onReportIssue;
  final VoidCallback onGenerarTicket;
  final VoidCallback? onConfirmarYPagarTakeaway;
  final VoidCallback? onConfirmarYPagarDelivery;

  const CarritoActionsPanel({
    super.key,
    this.pedidoId,
    this.orderMode,
    required this.carrito,
    required this.isAdmin,
    required this.pedidoAsync,
    required this.onConfirmarSinPagar,
    required this.onConfirmarYPagar,
    required this.onRegistrarPago,
    required this.onModificarPedido,
    required this.onCancelarPedido,
    required this.onActualizarPedido,
    required this.onReportIssue,
    required this.onGenerarTicket,
    this.onConfirmarYPagarTakeaway,
    this.onConfirmarYPagarDelivery,
  });

  @override
  Widget build(BuildContext context) {
    if (pedidoId == null) return _buildNuevoPedidoActions(context);

    return pedidoAsync.when(
      data: (pedidoData) => _buildExistingPedidoActions(context, pedidoData),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Error: $err', style: const TextStyle(color: Colors.red))),
    );
  }

  Widget _buildNuevoPedidoActions(BuildContext context) {
    if (carrito.isEmpty) return const SizedBox.shrink();

    return _ActionButton(
      icon: Icons.local_fire_department,
      label: 'Enviar pedido a cocina',
      onPressed: onConfirmarSinPagar,
      color: Theme.of(context).primaryColor,
    );
  }

  Widget _buildExistingPedidoActions(BuildContext context, Map<String, dynamic>? pedidoData) {
    if (pedidoData == null) return _buildNuevoPedidoActions(context);
    final estado = (pedidoData['status'] ?? 'pendiente').toString().toLowerCase();
    final estadoNormalizado = estado.replaceAll(' ', '_');
    final pagado = pedidoData['pagado'] == true;
    final pedidoItems = (pedidoData['items'] as List?) ?? [];
    final mode = (pedidoData['mode'] ?? orderMode ?? '').toString().toLowerCase();

    if (pedidoItems.isEmpty && estadoNormalizado == 'nuevo') {
      return _buildPrimerEnvioActions(context, mode);
    }

    final hayCambios = _tieneCambiosEnCarrito(carrito, pedidoItems);
    
    // Configuración de estados permitidos
    final permiteActualizar = estadoNormalizado == PedidoStatus.pendiente;
    final permiteEditar = {PedidoStatus.nuevo, PedidoStatus.pendiente}.contains(estadoNormalizado);
    final permiteCancelar = {PedidoStatus.nuevo, PedidoStatus.pendiente, PedidoStatus.preparando}.contains(estadoNormalizado);
    final finalizado = {PedidoStatus.terminado, PedidoStatus.entregado, PedidoStatus.pagado}.contains(estadoNormalizado);

    final acciones = <Widget>[];

    if (hayCambios && permiteActualizar) {
      acciones.add(_ActionButton(
        icon: Icons.local_fire_department,
        label: 'Enviar actualización a cocina',
        onPressed: onActualizarPedido,
        color: Theme.of(context).primaryColor,
      ));
      acciones.add(const SizedBox(height: 12));
    }

    acciones.add(const _SectionTitle(icon: Icons.attach_money, title: 'Cobro y comprobantes'));
    acciones.add(const SizedBox(height: 8));

    acciones.add(_SecondaryButton(icon: Icons.receipt_long, label: 'Ver ticket / factura', onPressed: onGenerarTicket));
    acciones.add(const SizedBox(height: 6));
    acciones.add(const _InfoText(text: 'Generar el ticket no marca el pedido como pagado.'));
    acciones.add(const SizedBox(height: 16));

    if (!pagado && finalizado) {
      acciones.add(_ActionButton(icon: Icons.payments, label: 'Registrar pago del pedido', onPressed: onRegistrarPago, color: Colors.green));
      acciones.add(const SizedBox(height: 16));
    }

    if (pagado) {
      acciones.add(const _StatusInfoBox(icon: Icons.verified_outlined, message: 'El pedido ya está pagado.', color: Colors.green));
      acciones.add(const SizedBox(height: 16));
    }

    if (!pagado && permiteEditar) {
      acciones.add(_SecondaryButton(icon: Icons.edit_outlined, label: 'Seguir modificando el pedido', onPressed: onModificarPedido));
      acciones.add(const SizedBox(height: 12));
    }

    if (isAdmin && !pagado && permiteCancelar) {
      acciones.add(_DangerButton(icon: Icons.cancel_outlined, label: 'Cancelar pedido', onPressed: onCancelarPedido));
      acciones.add(const SizedBox(height: 12));
    }

    if (finalizado) {
      acciones.add(_DangerButton(icon: Icons.report_problem_outlined, label: 'Notificar problema', onPressed: onReportIssue));
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: acciones);
  }

  Widget _buildPrimerEnvioActions(BuildContext context, String mode) {
    if (carrito.isEmpty) return const SizedBox.shrink();

    if (mode == 'parallevar') {
      return Column(children: [
        _ActionButton(icon: Icons.payments, label: 'Cobrar y enviar a cocina', onPressed: onConfirmarYPagarTakeaway ?? onConfirmarYPagar, color: const Color(0xFF22C55E)),
        const SizedBox(height: 12),
        _ActionButton(icon: Icons.local_fire_department, label: 'Enviar a cocina sin cobrar', onPressed: onConfirmarSinPagar, color: Theme.of(context).primaryColor),
        const SizedBox(height: 6),
        const _InfoText(text: 'Puedes cobrarlo inmediatamente o enviarlo a cocina y cobrarlo despues.', centered: true),
      ]);
    }

    if (mode == 'domicilio') {
      return Column(children: [
        _ActionButton(icon: Icons.delivery_dining, label: 'Confirmar pedido domiciliario', onPressed: onConfirmarYPagarDelivery ?? onConfirmarYPagar, color: const Color(0xFF3B82F6)),
        const SizedBox(height: 6),
        const _InfoText(text: 'Elige el método de pago y envía el pedido a cocina.', centered: true),
      ]);
    }

    return Column(children: [
      _ActionButton(icon: Icons.local_fire_department, label: 'Enviar pedido a cocina', onPressed: onConfirmarSinPagar, color: Theme.of(context).primaryColor),
      const SizedBox(height: 12),
      _ActionButton(icon: Icons.receipt_long, label: 'Enviar y generar ticket', onPressed: onConfirmarYPagar, color: Colors.green),
      const SizedBox(height: 6),
      const _InfoText(text: 'Generar el ticket no marca el pedido como pagado.'),
    ]);
  }

  bool _tieneCambiosEnCarrito(List<ItemCarrito> carrito, List<dynamic> pedidoItems) {
    if (pedidoItems.isEmpty) return carrito.isNotEmpty;

    double asDouble(dynamic value) => (value is num) ? value.toDouble() : (double.tryParse(value?.toString() ?? '') ?? 0.0);

    final carritoCanonico = carrito.map((item) {
      final adicionales = [...item.modificacionesSeleccionadas]..sort();
      return '${item.producto.id}|${item.cantidad}|${item.precioUnitario.value.toStringAsFixed(2)}|${item.notas ?? ''}|${adicionales.join(',')}';
    }).toList()..sort();

    final pedidoCanonico = pedidoItems.map((item) {
      final data = item as Map<String, dynamic>;
      final adicionales = (data['adicionales'] as List?)?.map((a) => (a['id'] ?? '').toString()).toList() ?? [];
      adicionales.sort();
      return '${data['productId']}|${data['quantity']}|${asDouble(data['price']).toStringAsFixed(2)}|${data['notes'] ?? ''}|${adicionales.join(',')}';
    }).toList()..sort();

    if (carritoCanonico.length != pedidoCanonico.length) return true;
    for (var i = 0; i < carritoCanonico.length; i++) {
      if (carritoCanonico[i] != pedidoCanonico[i]) return true;
    }
    return false;
  }
}

// Widgets de soporte privados (pueden extraerse a common_widgets si se desea)

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final Color color;
  const _ActionButton({required this.icon, required this.label, required this.onPressed, required this.color});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      label: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        minimumSize: const Size(double.infinity, 48),
      ),
    );
  }
}

class _SecondaryButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  const _SecondaryButton({required this.icon, required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      label: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

class _DangerButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  const _DangerButton({required this.icon, required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, color: Colors.redAccent, size: 20),
      label: Text(label, style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600)),
      style: TextButton.styleFrom(
        backgroundColor: Colors.redAccent.withValues(alpha: 0.1),
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final IconData icon;
  final String title;
  const _SectionTitle({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Icon(icon, size: 16, color: Colors.white70),
      const SizedBox(width: 8),
      Text(title, style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold)),
    ]);
  }
}

class _InfoText extends StatelessWidget {
  final String text;
  final bool centered;
  const _InfoText({required this.text, this.centered = false});

  @override
  Widget build(BuildContext context) {
    return Text(text, textAlign: centered ? TextAlign.center : TextAlign.left, style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.6)));
  }
}

class _StatusInfoBox extends StatelessWidget {
  final IconData icon;
  final String message;
  final Color color;
  const _StatusInfoBox({required this.icon, required this.message, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withValues(alpha: 0.3))),
      child: Row(children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 12),
        Expanded(child: Text(message, style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w500))),
      ]),
    );
  }
}
