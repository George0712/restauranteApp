import 'package:flutter/material.dart';

class DiscountSection extends StatelessWidget {
  final TextEditingController controller;
  final double maxDiscountPercentage;
  final bool hasError;
  final VoidCallback onChanged;

  const DiscountSection({
    super.key,
    required this.controller,
    required this.maxDiscountPercentage,
    required this.hasError,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF363740).withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade700),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.percent, color: Color(0xFF6366F1), size: 20),
              const SizedBox(width: 8),
              const Text(
                'Aplicar descuento',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              _buildMaxBadge(),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => onChanged(),
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Porcentaje de descuento',
              labelStyle: TextStyle(
                color: hasError ? Colors.red.shade300 : Colors.grey.shade400,
              ),
              hintText: 'Ej: 10',
              hintStyle: TextStyle(color: Colors.grey.shade600),
              errorText: hasError
                  ? 'El porcentaje no puede superar el ${maxDiscountPercentage.toInt()}%'
                  : null,
              errorStyle: TextStyle(
                color: Colors.red.shade300,
                fontSize: 12,
              ),
              prefixIcon: const Icon(Icons.local_offer_outlined, size: 20),
              filled: true,
              fillColor: Colors.black.withValues(alpha: 0.2),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade700),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade700),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFF6366F1)),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.red.shade700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMaxBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.orange.shade900.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.orange.shade700),
      ),
      child: Text(
        'Max ${maxDiscountPercentage.toInt()}%',
        style: const TextStyle(
          color: Colors.orange,
          fontWeight: FontWeight.w600,
          fontSize: 11,
        ),
      ),
    );
  }
}
