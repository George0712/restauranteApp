import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restaurante_app/data/models/pedido.dart';
import 'package:restaurante_app/presentation/providers/cocina/cocina_provider.dart';

class PedidoItemsList extends ConsumerWidget {
  final Pedido pedido;
  final Color statusColor;

  const PedidoItemsList({
    super.key,
    required this.pedido,
    required this.statusColor,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final baseItems = pedido.initialItems.isNotEmpty ? pedido.initialItems : pedido.items;
    final extras = pedido.extras;
    final hasExtras = extras.isNotEmpty;

    final baseContainer = Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.02),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        children: [
          _buildItemsHeader(hasExtras, baseItems.length),
          ...baseItems.asMap().entries.map((entry) {
            return _buildItemRow(
              item: entry.value,
              statusColor: statusColor,
              ref: ref,
              itemIndex: entry.key,
            );
          }).toList(),
        ],
      ),
    );

    if (!hasExtras) return baseContainer;

    return Column(
      children: [
        baseContainer,
        ...List.generate(
          extras.length,
          (index) => _buildExtraSection(extras[index], index, ref),
        ),
      ],
    );
  }

  Widget _buildItemsHeader(bool hasExtras, int count) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Icon(Icons.restaurant_menu,
              size: 18, color: statusColor.withValues(alpha: 0.9)),
          const SizedBox(width: 8),
          Text(
            hasExtras ? 'Pedido inicial ($count)' : 'Productos ($count)',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          const Spacer(),
          Icon(Icons.timer_outlined,
              size: 16, color: Colors.white.withValues(alpha: 0.55)),
          const SizedBox(width: 4),
          Text(
            '${pedido.totalPreparationTime} min',
            style: const TextStyle(
              color: Color(0xFFCBD5F5),
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemRow({
    required ItemPedido item,
    required Color statusColor,
    required WidgetRef ref,
    bool isExtra = false,
    int? itemIndex,
  }) {
    final accent = isExtra ? const Color(0xFF2563EB) : statusColor;
    final canInteract = !isExtra &&
        itemIndex != null &&
        (pedido.status == PedidoStatus.pendiente ||
            pedido.status == PedidoStatus.preparando);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.05)),
        ),
        color: item.isPrepared
            ? const Color(0xFF10B981).withValues(alpha: 0.08)
            : Colors.transparent,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildItemQuantity(item, accent),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.nombre,
                  style: TextStyle(
                    color: item.isPrepared ? const Color(0xFFD1FAE5) : Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                if (item.adicionales != null && item.adicionales!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      item.adicionales!.map((a) => a['name'] ?? a['nombre']).join(', '),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.5),
                        fontSize: 12,
                      ),
                    ),
                  ),
                if (item.notas != null && item.notas!.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Nota: ${item.notas}',
                      style: const TextStyle(
                        color: Color(0xFFFACC15),
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (canInteract)
            IconButton(
              icon: Icon(
                item.isPrepared ? Icons.check_circle : Icons.radio_button_unchecked,
                color: item.isPrepared ? const Color(0xFF10B981) : accent,
                size: 22,
              ),
              onPressed: () => ref
                  .read(cocinaNotifierProvider.notifier)
                  .toggleItemPreparation(pedido.id.value, itemIndex),
            ),
        ],
      ),
    );
  }

  Widget _buildItemQuantity(ItemPedido item, Color accent) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: item.isPrepared
            ? const Color(0xFF10B981).withValues(alpha: 0.25)
            : accent.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Center(
        child: item.isPrepared
            ? const Icon(Icons.check, color: Color(0xFF10B981), size: 18)
            : Text(
                '${item.cantidad}x',
                style: TextStyle(
                  color: accent,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
      ),
    );
  }

  Widget _buildExtraSection(PedidoAdicion extra, int index, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF2563EB).withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2563EB).withValues(alpha: 0.15)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                const Icon(Icons.add_circle_outline, size: 16, color: Color(0xFF60A5FA)),
                const SizedBox(width: 8),
                Text(
                  'Adición #${index + 1}',
                  style: const TextStyle(
                    color: Color(0xFF60A5FA),
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const Spacer(),
                if (extra.createdAt != null)
                  Text(
                    _formatExtraTime(extra.createdAt!),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.4),
                      fontSize: 11,
                    ),
                  ),
              ],
            ),
          ),
          ...extra.items.map((item) => _buildItemRow(
                item: item,
                statusColor: statusColor,
                ref: ref,
                isExtra: true,
              )),
        ],
      ),
    );
  }

  String _formatExtraTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);
    if (diff.inMinutes < 1) return 'Ahora';
    return '+${diff.inMinutes}m';
  }
}
