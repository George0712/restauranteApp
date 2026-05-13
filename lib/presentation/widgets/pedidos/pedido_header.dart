import 'package:flutter/material.dart';
import 'package:restaurante_app/data/models/pedido.dart';
import 'pedido_common_widgets.dart';

class PedidoHeader extends StatelessWidget {
  final Pedido pedido;
  final Color statusColor;

  const PedidoHeader({
    super.key,
    required this.pedido,
    required this.statusColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                'Pedido #${pedido.friendlyId}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                ),
              ),
            ),
            PedidoStatusPill(
              label: PedidoStatus.label(pedido.status),
              color: statusColor,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 4,
          children: [
            _buildTimeInfo(
              icon: Icons.access_time_rounded,
              text: pedido.timeDisplay,
            ),
            _buildTimeInfo(
              icon: Icons.calendar_today_outlined,
              text: pedido.createdDisplay,
              isSecondary: true,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTimeInfo({
    required IconData icon,
    required String text,
    bool isSecondary = false,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: isSecondary ? 13 : 14,
          color: Colors.white.withValues(alpha: isSecondary ? 0.45 : 0.6),
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            style: TextStyle(
              color: Colors.white.withValues(alpha: isSecondary ? 0.55 : 0.75),
              fontSize: isSecondary ? 11.5 : 12,
              fontWeight: isSecondary ? FontWeight.w500 : FontWeight.w600,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
