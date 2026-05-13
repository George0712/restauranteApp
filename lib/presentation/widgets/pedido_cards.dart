import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restaurante_app/core/helpers/snackbar_helper.dart';
import 'package:restaurante_app/data/models/incidencia_model.dart';
import 'package:restaurante_app/data/models/user_model.dart';
import 'package:restaurante_app/data/models/pedido.dart';
import 'package:restaurante_app/presentation/providers/cocina/cocina_provider.dart';
import 'pedidos/pedido_header.dart';
import 'pedidos/pedido_items_list.dart';
import 'pedidos/pedido_actions_panel.dart';
import 'pedidos/pedido_common_widgets.dart';

class PedidoCard extends ConsumerWidget {
  final Pedido pedido;
  final bool isCompact;
  final bool isStackBackground;

  const PedidoCard({
    super.key,
    required this.pedido,
    this.isCompact = false,
    this.isStackBackground = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isProcessing = ref.watch(cocinaNotifierProvider);
    final statusColor = Color(PedidoStatus.color(pedido.status));

    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: isCompact ? 2 : 4,
        vertical: isCompact ? 8 : 12,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(isCompact ? 18 : 20),
        gradient: const LinearGradient(
          colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: statusColor.withValues(alpha: 0.25), width: 1.4),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(isCompact ? 18 : 20),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: isCompact ? 12 : 16,
            vertical: isCompact ? 12 : 16,
          ),
          decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.18)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PedidoHeader(pedido: pedido, statusColor: statusColor),
              const SizedBox(height: 12),
              _buildMetaInfo(),
              const SizedBox(height: 12),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PedidoItemsList(pedido: pedido, statusColor: statusColor),
                      if (pedido.notas != null &&
                          pedido.notas!.trim().isNotEmpty &&
                          !isStackBackground) ...[
                        const SizedBox(height: 12),
                        _buildNotes(),
                      ],
                    ],
                  ),
                ),
              ),
              if (!isStackBackground) ...[
                const SizedBox(height: 12),
                PedidoActionsPanel(
                  pedido: pedido,
                  isProcessing: isProcessing,
                  onReportIssue: () => _showReportDialog(context, ref),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetaInfo() {
    final chips = <Widget>[
      PedidoInfoChip(
        icon: _getModeIcon(pedido.mode),
        label: _getModeText(pedido.mode),
        color: const Color(0xFF38BDF8),
      ),
    ];

    final location = _getLocationDisplay();
    if (location != null && location.trim().isNotEmpty) {
      chips.add(
        PedidoInfoChip(
          icon: Icons.location_on_outlined,
          label: location.trim(),
          color: const Color(0xFFFACC15),
        ),
      );
    }

    if (pedido.meseroNombre != null && pedido.meseroNombre!.trim().isNotEmpty) {
      chips.add(
        PedidoInfoChip(
          icon: Icons.person_outline,
          label: pedido.meseroNombre!.trim(),
          color: const Color(0xFF60A5FA),
        ),
      );
    }

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: chips,
    );
  }

  Widget _buildNotes() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFACC15).withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFACC15).withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.notes_rounded, size: 16, color: Color(0xFFFACC15)),
              SizedBox(width: 8),
              Text(
                'Notas del pedido',
                style: TextStyle(
                  color: Color(0xFFFACC15),
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            pedido.notas!,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  String? _getLocationDisplay() {
    if (pedido.mode.toLowerCase() == 'mesa') {
      final mesa = pedido.mesaNombre;
      final cliente = pedido.clienteNombre ?? pedido.cliente;
      final clienteLimpio = cliente?.trim().isNotEmpty == true ? cliente!.trim() : null;

      if (mesa != null && clienteLimpio != null) {
        return '$mesa • $clienteLimpio';
      }
      return mesa ?? clienteLimpio;
    }

    final cliente = pedido.clienteNombre ?? pedido.cliente;
    return cliente?.trim().isNotEmpty == true ? cliente!.trim() : null;
  }

  IconData _getModeIcon(String? mode) {
    switch (mode?.toLowerCase()) {
      case 'mesa': return Icons.table_restaurant;
      case 'domicilio': return Icons.delivery_dining;
      case 'parallevar': return Icons.shopping_bag_outlined;
      default: return Icons.restaurant;
    }
  }

  String _getModeText(String mode) {
    switch (mode.toLowerCase()) {
      case 'mesa': return 'Mesa';
      case 'domicilio': return 'Domicilio';
      case 'parallevar': return 'Para llevar';
      default: return 'Sin definir';
    }
  }

  // --- Diálogos y Lógica de Reporte ---
  void _showReportDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0F172A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Row(
          children: [
            Icon(Icons.report_problem_outlined, color: Colors.orangeAccent, size: 24),
            SizedBox(width: 8),
            Text('Reportar Problema', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Describe brevemente el inconveniente con este pedido.',
              style: TextStyle(color: Color(0xFFCBD5F5), fontSize: 14),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              maxLines: 3,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Ej: Plato devuelto, falta ingrediente...',
                hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.3)),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.05),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.all(16),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.trim().isEmpty) return;
              await _submitReport(context, ref, controller.text.trim());
              if (context.mounted) Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orangeAccent, foregroundColor: Colors.black),
            child: const Text('Enviar reporte'),
          ),
        ],
      ),
    );
  }

  Future<void> _submitReport(BuildContext context, WidgetRef ref, String descripcion) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('No hay usuario autenticado');

      final userDoc = await FirebaseFirestore.instance.collection('usuario').doc(user.uid).get();
      final userData = userDoc.data();
      if (userData == null) throw Exception('Usuario no encontrado');
      final actor = UserModel.fromMap(userData, user.uid);
      final usuarioNombre = actor.meseroNombreParaPedido();

      String? mesaId;
      String? mesaNombre;
      if (pedido.mode.toLowerCase() == 'mesa') {
        if (pedido.mesaId.hasTable) mesaId = pedido.mesaId.value.toString();
        mesaNombre = pedido.mesaNombre ?? (pedido.mesaId.hasTable ? 'Mesa ${pedido.mesaId.value}' : null);
      }

      final incidencia = Incidencia(
        tipo: 'cocina',
        categoria: 'normal',
        asunto: 'Problema con pedido #${pedido.friendlyId}',
        descripcion: descripcion,
        meseroId: user.uid,
        meseroNombre: usuarioNombre,
        mesaId: mesaId,
        mesaNombre: mesaNombre,
        pedidoId: pedido.id.value,
        createdAt: DateTime.now(),
      );

      await FirebaseFirestore.instance.collection('incidencia').add(incidencia.toJson());
      if (context.mounted) SnackbarHelper.showSuccess('Problema reportado exitosamente.');
    } catch (e) {
      if (context.mounted) SnackbarHelper.showError('Error al reportar problema: $e');
    }
  }
}
