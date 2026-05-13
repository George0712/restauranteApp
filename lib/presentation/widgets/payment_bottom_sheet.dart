import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restaurante_app/core/helpers/snackbar_helper.dart';
import 'package:restaurante_app/data/models/user_model.dart';
import 'package:restaurante_app/presentation/providers/login/auth_service.dart';
import 'payment/payment_summary_card.dart';
import 'payment/discount_section.dart';
import 'payment/payment_method_selector.dart';

// Límite máximo de descuento por porcentaje permitido
const double _kMaxDiscountPercentage = 20.0;

class PaymentBottomSheet extends ConsumerStatefulWidget {
  final String pedidoId;
  final VoidCallback? onPaid;

  const PaymentBottomSheet({
    super.key,
    required this.pedidoId,
    this.onPaid,
  });

  @override
  ConsumerState<PaymentBottomSheet> createState() => _PaymentBottomSheetState();
}

class _PaymentBottomSheetState extends ConsumerState<PaymentBottomSheet> {
  String _selectedMethod = 'cash';
  bool _processing = false;
  String? _errorMessage;

  // Descuento
  final TextEditingController _descuentoController = TextEditingController();

  @override
  void dispose() {
    _descuentoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1A1B23), Color(0xFF2D2E37)],
        ),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom),
      child: SafeArea(
        top: false,
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('pedido')
              .doc(widget.pedidoId)
              .snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const SizedBox(
                height: 260,
                child: Center(child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF6366F1)))),
              );
            }

            final pedidoSnapshot = snapshot.data!;
            if (!pedidoSnapshot.exists) {
              return const SizedBox(
                height: 200,
                child: Center(child: Text('No encontramos este pedido.', style: TextStyle(color: Colors.white))),
              );
            }

            final data = pedidoSnapshot.data() ?? {};
            final total = (data['total'] as num?)?.toDouble() ?? 0.0;
            final subtotal = (data['subtotal'] as num?)?.toDouble() ?? total;
            final extras = (total - subtotal).clamp(0.0, double.infinity);
            final pagado = data['pagado'] == true;
            final paymentInfo = data['payment'] as Map<String, dynamic>?;

            final descuentoValor = _calcularDescuento(total);
            final totalConDescuento = (total - descuentoValor).clamp(0.0, double.infinity);
            final hasDiscountError = _hasDiscountError();

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildDragHandle(),
                  const Text(
                    'Registrar pago',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Confirma el cobro para completar el pedido.',
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade400),
                  ),
                  const SizedBox(height: 20),
                  if (!pagado) ...[
                    DiscountSection(
                      controller: _descuentoController,
                      maxDiscountPercentage: _kMaxDiscountPercentage,
                      hasError: hasDiscountError,
                      onChanged: () => setState(() {}),
                    ),
                    const SizedBox(height: 20),
                  ],
                  PaymentSummaryCard(
                    subtotal: subtotal,
                    extras: extras,
                    total: total,
                    descuento: descuentoValor,
                    totalFinal: totalConDescuento,
                    pagado: pagado,
                    paymentInfo: paymentInfo,
                  ),
                  const SizedBox(height: 20),
                  PaymentMethodSelector(
                    selectedMethod: _selectedMethod,
                    pagado: pagado,
                    onMethodSelected: (method) {
                      setState(() {
                        _selectedMethod = method;
                        _errorMessage = null;
                      });
                    },
                  ),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 12),
                    _buildErrorBox(_errorMessage!),
                  ],
                  const SizedBox(height: 24),
                  _buildActionButtons(context, pagado, hasDiscountError, total, descuentoValor, totalConDescuento),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildDragHandle() {
    return Container(
      width: 40,
      height: 4,
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.grey.shade600,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }

  Widget _buildErrorBox(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.shade900.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.shade700),
      ),
      child: Text(message, style: TextStyle(color: Colors.red.shade300)),
    );
  }

  Widget _buildActionButtons(BuildContext context, bool pagado, bool hasDiscountError, double total, double descuento, double totalFinal) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: _processing ? null : () => Navigator.of(context).pop(false),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              foregroundColor: Colors.white,
              side: BorderSide(color: Colors.grey.shade600),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Cancelar'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton(
            onPressed: pagado || _processing || hasDiscountError
                ? null
                : () => _registrarPago(total, descuento, totalFinal),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: const Color(0xFF6366F1),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: _processing
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation<Color>(Colors.white)),
                  )
                : const Text('Confirmar pago'),
          ),
        ),
      ],
    );
  }

  bool _hasDiscountError() {
    final descuentoTexto = _descuentoController.text.trim();
    if (descuentoTexto.isEmpty) return false;
    final porcentajeIngresado = double.tryParse(descuentoTexto);
    return porcentajeIngresado != null && porcentajeIngresado > _kMaxDiscountPercentage;
  }

  double _calcularDescuento(double total) {
    final descuentoTexto = _descuentoController.text.trim();
    if (descuentoTexto.isEmpty) return 0.0;
    final porcentaje = double.tryParse(descuentoTexto) ?? 0.0;
    if (porcentaje <= 0) return 0.0;
    final porcentajeLimitado = porcentaje.clamp(0.0, _kMaxDiscountPercentage);
    return (total * porcentajeLimitado / 100).clamp(0.0, total);
  }

  Future<void> _registrarPago(double totalOriginal, double descuento, double totalFinal) async {
    if (_selectedMethod != 'cash') {
      setState(() => _errorMessage = 'Por ahora solo es posible cobrar en efectivo.');
      return;
    }

    setState(() {
      _processing = true;
      _errorMessage = null;
    });

    try {
      UserModel? user;
      try {
        user = await ref.read(userModelProvider.future);
      } catch (_) {
        user = null;
      }

      final processedByName = user != null ? '${user.nombre} ${user.apellidos}'.trim() : null;

      final paymentData = <String, dynamic>{
        'method': 'cash',
        'status': 'completed',
        'amount': totalFinal,
        'originalAmount': totalOriginal,
        'processedAt': FieldValue.serverTimestamp(),
      };

      if (user != null) {
        paymentData['processedBy'] = user.uid;
        paymentData['processedByName'] = processedByName;
      }

      if (descuento > 0) {
        final porcentajeAplicado = double.tryParse(_descuentoController.text.trim()) ?? 0.0;
        paymentData['discount'] = {
          'type': 'porcentaje',
          'percentage': porcentajeAplicado.clamp(0.0, _kMaxDiscountPercentage),
          'amount': descuento,
        };
      }

      final updateData = <String, dynamic>{
        'pagado': true,
        'paymentStatus': 'paid',
        'paidAt': FieldValue.serverTimestamp(),
        'payment': paymentData,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (descuento > 0) {
        updateData['totalOriginal'] = totalOriginal;
        updateData['total'] = totalFinal;
        updateData['descuento'] = descuento;
      }

      await FirebaseFirestore.instance.collection('pedido').doc(widget.pedidoId).update(updateData);
      widget.onPaid?.call();
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = 'No pudimos registrar el pago. Intenta nuevamente.');
      SnackbarHelper.showError('Error al registrar pago: $e');
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }
}
