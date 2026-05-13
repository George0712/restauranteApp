import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restaurante_app/data/models/mesa_model.dart';
import 'package:restaurante_app/data/models/pedido.dart';

class ReservaMesaBottomSheet extends ConsumerStatefulWidget {
  final MesaModel mesa;

  const ReservaMesaBottomSheet({
    super.key,
    required this.mesa,
  });

  @override
  ConsumerState<ReservaMesaBottomSheet> createState() =>
      _ReservaMesaBottomSheetState();
}

class _ReservaMesaBottomSheetState
    extends ConsumerState<ReservaMesaBottomSheet> {
  final TextEditingController nombreCtrl = TextEditingController();
  TimeOfDay? horaSeleccionada;

  @override
  void dispose() {
    nombreCtrl.dispose();
    super.dispose();
  }

  Future<void> seleccionarHora() async {
    final TimeOfDay? nuevaHora = await showTimePicker(
      context: context,
      initialTime: horaSeleccionada ?? TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            timePickerTheme: TimePickerThemeData(
              dialHandColor: const Color(0xFF8B5CF6),
              dialBackgroundColor: const Color(0xFF1F2937),
              hourMinuteTextColor: Colors.white,
              dayPeriodTextColor: Colors.white70,
              backgroundColor: const Color(0xFF1A1A2E),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
            ),
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFF8B5CF6),
              onSurface: Colors.white,
              surface: Color(0xFF1A1A2E),
            ),
          ),
          child: child!,
        );
      },
    );
    if (nuevaHora != null) {
      setState(() {
        horaSeleccionada = nuevaHora;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorEstado = Color(MesaEstado.color(widget.mesa.estado));
    final iconoEstado = widget.mesa.estado == MesaEstado.disponible 
        ? Icons.check_circle 
        : widget.mesa.estado == MesaEstado.ocupada 
            ? Icons.people 
            : Icons.event_available;
    final estadoTexto = MesaEstado.label(widget.mesa.estado);

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF1A1A2E),
            Color(0xFF14162B),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white30,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 24,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header (Identical to quick actions)
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: colorEstado.withValues(alpha: 0.15),
                        child: Icon(
                          iconoEstado,
                          color: colorEstado,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Mesa ${widget.mesa.id}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$estadoTexto · ${widget.mesa.capacidad} personas',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 32),
                  
                  // Form Fields
                  _buildLabel('Nombre del cliente'),
                  const SizedBox(height: 10),
                  _buildTextField(
                    controller: nombreCtrl,
                    hint: 'Ej: Juan Pérez',
                    icon: Icons.person_outline_rounded,
                  ),
                  
                  const SizedBox(height: 24),
                  
                  _buildLabel('Hora de la reserva'),
                  const SizedBox(height: 10),
                  _buildTimeSelector(),
                  
                  const SizedBox(height: 40),
                  
                  // Action Buttons
                  _buildAccionPrincipal(
                    titulo: 'Confirmar reserva',
                    icono: Icons.check_rounded,
                    color: const Color(0xFF8B5CF6),
                    onPressed: () {
                      if (horaSeleccionada == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Por favor selecciona una hora'),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                        return;
                      }
                      Navigator.of(context).pop({
                        'cliente': nombreCtrl.text.trim(),
                        'hora': horaSeleccionada!.format(context),
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  _buildAccionSecundaria(
                    titulo: 'Cancelar',
                    icono: Icons.close_rounded,
                    onPressed: () => Navigator.of(context).pop(null),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: Colors.white70,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
  }) {
    return TextField(
      controller: controller,
      style: const TextStyle(color: Colors.white, fontSize: 16),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white30, fontSize: 15),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.05),
        prefixIcon: Icon(icon, color: Colors.white54, size: 20),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFF8B5CF6), width: 1.5),
        ),
      ),
    );
  }

  Widget _buildTimeSelector() {
    final horaTexto = horaSeleccionada != null
        ? horaSeleccionada!.format(context)
        : 'Selecciona el horario';

    return InkWell(
      onTap: seleccionarHora,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: horaSeleccionada != null
                ? const Color(0xFF8B5CF6).withValues(alpha: 0.5)
                : Colors.white.withValues(alpha: 0.1),
            width: horaSeleccionada != null ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.access_time_rounded,
              size: 20,
              color: horaSeleccionada != null ? const Color(0xFF8B5CF6) : Colors.white54,
            ),
            const SizedBox(width: 12),
            Text(
              horaTexto,
              style: TextStyle(
                color: horaSeleccionada != null ? Colors.white : Colors.white38,
                fontSize: 16,
                fontWeight: horaSeleccionada != null ? FontWeight.w500 : FontWeight.normal,
              ),
            ),
            const Spacer(),
            const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.white24),
          ],
        ),
      ),
    );
  }

  Widget _buildAccionPrincipal({
    required String titulo,
    required IconData icono,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icono, size: 22),
        label: Text(
          titulo,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
      ),
    );
  }

  Widget _buildAccionSecundaria({
    required String titulo,
    required IconData icono,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icono, size: 20, color: Colors.white),
        label: Text(
          titulo,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.2), width: 1.5),
        ),
      ),
    );
  }
}
