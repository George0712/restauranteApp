import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restaurante_app/data/models/pedido.dart';
import 'package:restaurante_app/presentation/providers/cocina/cocina_provider.dart';

class PedidoActionsPanel extends ConsumerWidget {
  final Pedido pedido;
  final bool isProcessing;
  final VoidCallback onReportIssue;

  const PedidoActionsPanel({
    super.key,
    required this.pedido,
    required this.isProcessing,
    required this.onReportIssue,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (isProcessing) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 4),
          child: CircularProgressIndicator(color: Color(0xFFF97316)),
        ),
      );
    }

    switch (pedido.status.toLowerCase()) {
      case PedidoStatus.pendiente:
        return _buildPendienteActions(ref);
      case PedidoStatus.preparando:
        return _buildPreparandoActions(ref);
      case PedidoStatus.cancelado:
        return _buildCanceladoActions(ref);
      default:
        return _buildDefaultStatusInfo();
    }
  }

  Widget _buildPendienteActions(WidgetRef ref) {
    return Row(
      children: [
        Expanded(
          child: _ActionButton(
            label: 'Preparar todo',
            icon: Icons.done_all_rounded,
            color: const Color(0xFFF97316),
            onPressed: () async {
              await ref.read(cocinaNotifierProvider.notifier).startPreparation(pedido.id.value);
              await ref.read(cocinaNotifierProvider.notifier).prepareAllItems(pedido.id.value, pedido.items.length);
            },
          ),
        ),
        const SizedBox(width: 12),
        _ReportButton(onPressed: onReportIssue),
      ],
    );
  }

  Widget _buildPreparandoActions(WidgetRef ref) {
    final allPrepared = pedido.items.every((item) => item.isPrepared);
    final preparedCount = pedido.items.where((item) => item.isPrepared).length;
    final totalCount = pedido.items.length;

    return Column(
      children: [
        if (!allPrepared)
          _ProgressIndicator(preparedCount: preparedCount, totalCount: totalCount),
        Row(
          children: [
            Expanded(
              child: _ActionButton(
                label: 'Marcar terminado',
                icon: Icons.check_circle_outline,
                color: const Color(0xFF10B981),
                onPressed: allPrepared
                    ? () => ref.read(cocinaNotifierProvider.notifier).finishOrder(pedido.id.value, ref)
                    : null,
              ),
            ),
            const SizedBox(width: 12),
            _ReportButton(onPressed: onReportIssue),
          ],
        ),
      ],
    );
  }

  Widget _buildCanceladoActions(WidgetRef ref) {
    final canReactivate = pedido.cancelledBy == 'cocina';
    if (!canReactivate) return const _StatusMessage(message: 'Pedido cancelado por el mesero', icon: Icons.block_rounded, color: Color(0xFFEF4444));

    return SizedBox(
      width: double.infinity,
      child: _ActionButton(
        label: 'Reactivar pedido',
        icon: Icons.refresh_rounded,
        color: const Color(0xFF38BDF8),
        onPressed: () => ref.read(cocinaNotifierProvider.notifier).reactivateOrder(pedido.id.value),
      ),
    );
  }

  Widget _buildDefaultStatusInfo() {
    return _StatusMessage(
      message: 'Estado: ${PedidoStatus.label(pedido.status)}',
      icon: Icons.info_outline_rounded,
      color: Colors.blueGrey,
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback? onPressed;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        disabledBackgroundColor: Colors.grey.withValues(alpha: 0.3),
        disabledForegroundColor: Colors.white.withValues(alpha: 0.5),
        padding: const EdgeInsets.symmetric(vertical: 14),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

class _ReportButton extends StatelessWidget {
  final VoidCallback onPressed;
  const _ReportButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.redAccent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.redAccent.withValues(alpha: 0.3)),
      ),
      child: IconButton(
        onPressed: onPressed,
        icon: const Icon(Icons.warning_rounded, size: 22),
        color: Colors.redAccent,
        tooltip: 'Reportar problema',
        padding: const EdgeInsets.all(14),
      ),
    );
  }
}

class _ProgressIndicator extends StatelessWidget {
  final int preparedCount;
  final int totalCount;

  const _ProgressIndicator({required this.preparedCount, required this.totalCount});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF97316).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF97316).withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: Color(0xFFF97316), size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Items preparados: $preparedCount de $totalCount',
              style: const TextStyle(color: Color(0xFFFFD9A8), fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusMessage extends StatelessWidget {
  final String message;
  final IconData icon;
  final Color color;

  const _StatusMessage({required this.message, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color.withValues(alpha: 0.8), size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: color.withValues(alpha: 0.9), fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
