import 'package:restaurante_app/data/models/pedido.dart';

/// Ubicación [GoRouter] para pantalla de detalle/pedido del mesero.
///
/// Debe coincidir con las rutas en [app_routes.dart]:
/// - `/mesero/pedidos/detalle/domicilio/:pedidoId`
/// - `/mesero/pedidos/detalle/para-llevar/:pedidoId`
/// - `/mesero/pedidos/detalle/:mesaId/:pedidoId`
String meseroPedidoDetailLocation(Pedido pedido) {
  final pid = pedido.id.value;
  final modeNorm = pedido.mode
      .toLowerCase()
      .replaceAll('_', '')
      .replaceAll('-', '')
      .replaceAll(' ', '');

  if (modeNorm == 'domicilio') {
    return '/mesero/pedidos/detalle/domicilio/$pid';
  }
  if (modeNorm == 'parallevar') {
    return '/mesero/pedidos/detalle/para-llevar/$pid';
  }

  final mesaSegment = pedido.mesaId.value != null
      ? pedido.mesaId.value.toString()
      : ((pedido.tableNumber?.trim().isNotEmpty ?? false)
          ? pedido.tableNumber!.trim()
          : 'mesa');

  final qp = <String, String>{
    if (pedido.mesaId.value != null) 'mesaId': pedido.mesaId.value.toString(),
    if (pedido.mesaNombre != null && pedido.mesaNombre!.trim().isNotEmpty)
      'mesaNombre': pedido.mesaNombre!.trim(),
    if (pedido.clienteNombre != null && pedido.clienteNombre!.trim().isNotEmpty)
      'clienteNombre': pedido.clienteNombre!.trim(),
    'orderMode': 'mesa',
    if (pedido.clienteTelefono != null &&
        pedido.clienteTelefono!.trim().isNotEmpty)
      'clienteTelefono': pedido.clienteTelefono!.trim(),
    if (pedido.clienteDireccion != null &&
        pedido.clienteDireccion!.trim().isNotEmpty)
      'clienteDireccion': pedido.clienteDireccion!.trim(),
    if (pedido.clienteReferencia != null &&
        pedido.clienteReferencia!.trim().isNotEmpty)
      'clienteReferencia': pedido.clienteReferencia!.trim(),
  };

  final uri = Uri(
    path: '/mesero/pedidos/detalle/$mesaSegment/$pid',
    queryParameters: qp.isEmpty ? null : qp,
  );
  return uri.toString();
}
