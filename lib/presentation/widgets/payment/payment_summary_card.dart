import 'package:flutter/material.dart';
import 'package:restaurante_app/core/utils/currency_formatter.dart';

class PaymentSummaryCard extends StatelessWidget {
  final double subtotal;
  final double extras;
  final double total;
  final double descuento;
  final double totalFinal;
  final bool pagado;
  final Map<String, dynamic>? paymentInfo;

  const PaymentSummaryCard({
    super.key,
    required this.subtotal,
    required this.extras,
    required this.total,
    required this.descuento,
    required this.totalFinal,
    required this.pagado,
    this.paymentInfo,
  });

  @override
  Widget build(BuildContext context) {
    final metodo = (paymentInfo?['method'] ?? '').toString();
    final procesadoPor = (paymentInfo?['processedByName'] ?? '').toString();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF363740).withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade700),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Detalle del cobro',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          _buildResumenRow('Subtotal', CurrencyFormatter.format(subtotal)),
          if (extras > 0) ...[
            const SizedBox(height: 6),
            _buildResumenRow('Extras agregados', CurrencyFormatter.format(extras)),
          ],
          const SizedBox(height: 6),
          _buildResumenRow('Total', CurrencyFormatter.format(total)),
          if (descuento > 0) ...[
            const SizedBox(height: 6),
            _buildResumenRow(
              'Descuento aplicado',
              '- ${CurrencyFormatter.format(descuento)}',
              isDiscount: true,
            ),
          ],
          const SizedBox(height: 12),
          Divider(height: 1, color: Colors.grey.shade600),
          const SizedBox(height: 12),
          _buildResumenRow(
            pagado ? 'Total cobrado' : 'Total a cobrar',
            CurrencyFormatter.format(totalFinal),
            highlight: true,
          ),
          if (pagado) ...[
            const SizedBox(height: 12),
            _buildPaidInfo(metodo, procesadoPor),
          ],
        ],
      ),
    );
  }

  Widget _buildResumenRow(String label, String value,
      {bool highlight = false, bool isDiscount = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: highlight ? 16 : 14,
            fontWeight: highlight ? FontWeight.w600 : FontWeight.w400,
            color: isDiscount
                ? Colors.green.shade300
                : (highlight ? Colors.white : Colors.grey.shade400),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: highlight ? 18 : 14,
            fontWeight: highlight ? FontWeight.w700 : FontWeight.w500,
            color: isDiscount
                ? Colors.green.shade300
                : (highlight ? Colors.white : Colors.grey.shade300),
          ),
        ),
      ],
    );
  }

  Widget _buildPaidInfo(String metodo, String procesadoPor) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.green.shade900.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green.shade700),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Este pedido ya fue pagado.',
            style: TextStyle(
              color: Colors.green.shade300,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (metodo.isNotEmpty)
            Text(
              'Método: $metodo',
              style: TextStyle(color: Colors.green.shade300),
            ),
          if (procesadoPor.isNotEmpty)
            Text(
              'Registrado por: $procesadoPor',
              style: TextStyle(color: Colors.green.shade300),
            ),
        ],
      ),
    );
  }
}
