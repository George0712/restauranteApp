import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:restaurante_app/core/helpers/snackbar_helper.dart';
import 'package:restaurante_app/data/models/mesa_model.dart';
import 'package:restaurante_app/presentation/providers/admin/admin_provider.dart';
import 'package:restaurante_app/presentation/providers/mesero/mesa_cleanup_provider.dart';

class AdminMesasScreen extends ConsumerStatefulWidget {
  const AdminMesasScreen({super.key});

  @override
  ConsumerState<AdminMesasScreen> createState() => _AdminMesasScreenState();
}

class _AdminMesasScreenState extends ConsumerState<AdminMesasScreen>
    with TickerProviderStateMixin {
  String filtro = 'Todas';

  @override
  Widget build(BuildContext context) {
    final mesasAsync = ref.watch(mesasProvider);
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;

    return mesasAsync.when(
      data: (mesas) {
        final mesasFiltradas = filtro == 'Todas'
            ? mesas
            : mesas.where((m) => m.estado == filtro).toList();

        return Scaffold(
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            elevation: 0,
            scrolledUnderElevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_outlined,
                  color: Colors.white),
              onPressed: () => context.pop(),
            ),
          ),
          extendBodyBehindAppBar: true,
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xFF0F0F23),
                  Color(0xFF1A1A2E),
                  Color(0xFF16213E),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Align(
              alignment: Alignment.topCenter,
              child: SafeArea(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isTablet ? 32 : 16,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Administrar Mesas',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Gestiona las mesas del restaurante, crea nuevas mesas y edita la información existente.',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.white70,
                          ),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: () =>
                              context.push('/admin/manage/mesa/create-mesa'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF8B5CF6),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.add, color: Colors.white),
                              SizedBox(width: 8),
                              Text(
                                'Nueva Mesa',
                                style: TextStyle(
                                    color: Colors.white, fontSize: 16),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        _buildGridMesas(mesasFiltradas),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
      loading: () => const Scaffold(
        body: Center(
          child: CircularProgressIndicator(
            color: Color(0xFF8B5CF6),
          ),
        ),
      ),
      error: (error, stack) => Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_outlined,
                color: Colors.white),
            onPressed: () => context.pop(),
          ),
        ),
        extendBodyBehindAppBar: true,
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(0xFF0F0F23),
                Color(0xFF1A1A2E),
                Color(0xFF16213E),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.error_outline,
                  color: Colors.red,
                  size: 64,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Error al cargar las mesas',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  error.toString(),
                  style: const TextStyle(color: Colors.white70),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => ref.refresh(mesasProvider),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF8B5CF6),
                  ),
                  child: const Text(
                    'Reintentar',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGridMesas(List<MesaModel> mesas) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final crossAxisCount = _gridColumnCount(width);
        const spacing = 10.0;
        final tileWidth =
            (width - spacing * (crossAxisCount - 1)) / crossAxisCount;
        final compact = tileWidth < 168;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: mesas
              .map(
                (mesa) => SizedBox(
                  width: tileWidth,
                  child: _buildMesaCard(mesa, compact: compact),
                ),
              )
              .toList(),
        );
      },
    );
  }

  int _gridColumnCount(double width) {
    if (width >= 1200) return 4;
    if (width >= 900) return 3;
    if (width >= 600) return 3;
    if (width < 340) return 1;
    return 2;
  }

  Widget _buildMesaCard(MesaModel mesa, {required bool compact}) {
    const headerGradient = LinearGradient(
      colors: [
        Color(0xFF8B5CF6),
        Color(0xFF6366F1),
      ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

    final borderRadius = compact ? 14.0 : 16.0;
    final headerPadding = compact
        ? const EdgeInsets.symmetric(horizontal: 10, vertical: 8)
        : const EdgeInsets.symmetric(horizontal: 12, vertical: 10);
    final bodyPadding = compact
        ? const EdgeInsets.fromLTRB(10, 8, 10, 8)
        : const EdgeInsets.fromLTRB(12, 10, 12, 10);
    final titleSize = compact ? 14.0 : 15.0;
    final capacitySize = compact ? 18.0 : 20.0;
    final secondarySize = compact ? 10.0 : 11.0;
    final referencia = _buildReferenciaMesa(mesa);

    return GestureDetector(
      onTap: () => _mostrarOpcionesMesa(mesa),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color(0xFF20223C),
              Color(0xFF191A2D),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(borderRadius),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.08),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: compact ? 10 : 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: headerPadding,
              decoration: BoxDecoration(
                gradient: headerGradient,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(borderRadius),
                  topRight: Radius.circular(borderRadius),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Mesa ${mesa.id}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: titleSize,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    referencia,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.72),
                      fontSize: secondarySize,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.4,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: bodyPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        height: compact ? 28 : 32,
                        width: compact ? 28 : 32,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.people_alt_outlined,
                          color: Colors.white70,
                          size: compact ? 15 : 17,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Capacidad',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.6),
                                fontSize: secondarySize,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              '${mesa.capacidad} personas',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: capacitySize,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: compact ? 6 : 8),
                  _buildEstadoChip(mesa.estado, compact: compact),
                  SizedBox(height: compact ? 8 : 10),
                  Text(
                    'Toca para editar',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white54,
                      fontSize: secondarySize,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEstadoChip(String estado, {required bool compact}) {
    final color = _colorPorEstado(estado);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        _estadoLabel(estado),
        style: TextStyle(
          color: color,
          fontSize: compact ? 10 : 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  String _estadoLabel(String estado) {
    switch (estado.toLowerCase()) {
      case 'ocupada':
        return 'Ocupada';
      case 'reservada':
        return 'Reservada';
      default:
        return 'Disponible';
    }
  }

  Color _colorPorEstado(String estado) {
    switch (estado.toLowerCase()) {
      case 'ocupada':
        return const Color(0xFFF87171);
      case 'reservada':
        return const Color(0xFFFBBF24);
      default:
        return const Color(0xFF34D399);
    }
  }

  String _buildReferenciaMesa(MesaModel mesa) {
    final id = mesa.docId;
    if (id == null || id.trim().isEmpty) {
      return 'Pendiente de sincronización';
    }
    return id.length <= 6
        ? id.toUpperCase()
        : id.substring(id.length - 6).toUpperCase();
  }

  Widget _buildAdminMesaDetail({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 32,
          width: 32,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: Colors.white70, size: 16),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.65),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _mostrarOpcionesMesa(MesaModel mesa) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => _buildOpcionesBottomSheet(mesa),
    );
  }

  Widget _buildOpcionesBottomSheet(MesaModel mesa) {
    const accentColor = Color(0xFF8B5CF6);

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
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white70,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.table_restaurant,
                  color: accentColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mesa ${mesa.id}',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Capacidad • ${mesa.capacidad} personas',
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildAdminMesaDetail(
            icon: Icons.qr_code_2,
            label: 'Referencia interna',
            value: _buildReferenciaMesa(mesa),
          ),
          const SizedBox(height: 12),
          _buildEstadoChip(mesa.estado, compact: false),
          const SizedBox(height: 24),
          if (_puedeLiberar(mesa)) ...[
            SizedBox(
              width: double.infinity,
              child: _buildBotonOpcionAdmin(
                'Liberar mesa',
                Icons.lock_open_outlined,
                Colors.orange,
                () => _confirmarLiberacion(mesa),
              ),
            ),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              Expanded(
                child: _buildBotonOpcionAdmin(
                  'Editar',
                  Icons.edit_outlined,
                  const Color(0xFF8B5CF6),
                  () {
                    Navigator.pop(context);
                    _mostrarFormularioMesa(mesa: mesa);
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildBotonOpcionAdmin(
                  'Eliminar',
                  Icons.delete_outline,
                  Colors.red,
                  () => _confirmarEliminacion(mesa),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildBotonOpcionAdmin(
      String texto, IconData icono, Color color, VoidCallback onPressed) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icono, size: 20),
      label: Text(texto),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        elevation: 4,
      ),
    );
  }

  void _mostrarFormularioMesa({MesaModel? mesa, bool nueva = false}) {
    showDialog(
      context: context,
      builder: (context) => _FormularioMesaDialog(
        mesa: mesa,
        esNueva: nueva,
        onGuardar: (mesaActualizada) async {
          final mesaController = ref.read(mesaControllerProvider);
          String? error;

          if (nueva) {
            // Crear nueva mesa
            error = await mesaController.crearMesa(
              numeroMesa: mesaActualizada.id,
              capacidad: mesaActualizada.capacidad,
            );
          } else {
            // Actualizar mesa
            if (mesa != null) {
              error = await mesaController.actualizarMesa(
                documentId: mesa.docId!,
                numeroMesa: mesaActualizada.id,
                capacidad: mesaActualizada.capacidad,
              );
            } else {
              error = 'Datos de mesa inválidos';
            }
          }

          if (error != null) {
            _mostrarError(error);
            return;
          }
          if (context.mounted) {
            context.pop();
          }
        },
      ),
    );
  }

  bool _puedeLiberar(MesaModel mesa) {
    final estado = mesa.estado.toLowerCase();
    return estado == 'ocupada' || estado == 'reservada';
  }

  void _confirmarLiberacion(MesaModel mesa) {
    Navigator.pop(context);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A2E),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Row(
          children: [
            Icon(Icons.lock_open_outlined, color: Colors.orange, size: 28),
            SizedBox(width: 12),
            Text(
              'Liberar Mesa',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Text(
          '¿Desea liberar la Mesa ${mesa.id}? Se cancelará el pedido activo si existe.',
          style: const TextStyle(color: Colors.white70, fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text(
              'Cancelar',
              style: TextStyle(color: Colors.white70),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogContext);

              final mesaController = ref.read(mesaControllerProvider);
              final cleanupService = ref.read(mesaCleanupServiceProvider);
              final error = await mesaController.liberarMesa(
                mesa,
                cleanupService,
              );

              if (!mounted) return;
              if (error == null) {
                SnackbarHelper.showSuccess('Mesa ${mesa.id} liberada');
              } else {
                SnackbarHelper.showError(error);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Liberar',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  void _mostrarError(String mensaje) {
    SnackbarHelper.showError(mensaje);
  }

  void _confirmarEliminacion(MesaModel mesa) {
    Navigator.pop(context);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A2E),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Row(
          children: [
            Icon(Icons.warning, color: Colors.red, size: 28),
            SizedBox(width: 12),
            Text(
              'Eliminar Mesa',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '¿Está seguro que desea eliminar la Mesa ${mesa.id}?',
              style: const TextStyle(color: Colors.white70, fontSize: 16),
            ),
            const SizedBox(height: 12),
            if (mesa.estado != 'disponible') ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border:
                      Border.all(color: Colors.orange.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber,
                        color: Colors.orange, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'La mesa está ${mesa.estado}. Esta acción liberará la mesa.',
                        style: TextStyle(
                            color: Colors.orange.shade300, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 8),
            const Text(
              'Esta acción no se puede deshacer.',
              style: TextStyle(
                color: Colors.red,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => context.pop(),
            child: const Text(
              'Cancelar',
              style: TextStyle(color: Colors.white70),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              final mesaController = ref.read(mesaControllerProvider);

              final error = await mesaController.eliminarMesa(mesa.docId!);
              if (error != null) {
                _mostrarError(error);
                return;
              }
              if (context.mounted) {
                context.pop();
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Eliminar',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

// Dialog para formulario de mesa - ADMIN VERSION
class _FormularioMesaDialog extends ConsumerStatefulWidget {
  final MesaModel? mesa;
  final bool esNueva;
  final Function(MesaModel) onGuardar;

  const _FormularioMesaDialog({
    this.mesa,
    required this.esNueva,
    required this.onGuardar,
  });

  @override
  ConsumerState<_FormularioMesaDialog> createState() =>
      _FormularioMesaDialogState();
}

class _FormularioMesaDialogState extends ConsumerState<_FormularioMesaDialog> {
  late TextEditingController _idController;
  late TextEditingController _capacidadController;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _idController =
        TextEditingController(text: widget.mesa?.id.toString() ?? '');
    _capacidadController =
        TextEditingController(text: widget.mesa?.capacidad.toString() ?? '');
  }

  @override
  void dispose() {
    _idController.dispose();
    _capacidadController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF8B5CF6).withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              widget.esNueva ? Icons.add : Icons.edit,
              color: const Color(0xFF8B5CF6),
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            widget.esNueva ? 'Nueva Mesa' : 'Editar Mesa',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 20,
              color: Colors.white,
            ),
          ),
        ],
      ),
      backgroundColor: const Color(0xFF1A1A2E),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _idController,
              decoration: InputDecoration(
                labelText: 'Número de Mesa',
                labelStyle: const TextStyle(color: Colors.white70),
                prefixIcon: const Icon(Icons.table_restaurant,
                    color: Color(0xFF8B5CF6)),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      BorderSide(color: Colors.white.withValues(alpha: 0.3)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      BorderSide(color: Colors.white.withValues(alpha: 0.3)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      const BorderSide(color: Color(0xFF8B5CF6), width: 2),
                ),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.1),
              ),
              style: const TextStyle(color: Colors.white),
              keyboardType: TextInputType.number,
              validator: (value) {
                if (value?.isEmpty ?? true) return 'Ingrese el número de mesa';
                if (int.tryParse(value!) == null) {
                  return 'Ingrese un número válido';
                }
                if (int.parse(value) <= 0) {
                  return 'El número debe ser mayor a 0';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _capacidadController,
              decoration: InputDecoration(
                labelText: 'Capacidad (personas)',
                labelStyle: const TextStyle(color: Colors.white70),
                prefixIcon: const Icon(Icons.people, color: Color(0xFF8B5CF6)),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      BorderSide(color: Colors.white.withValues(alpha: 0.3)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      BorderSide(color: Colors.white.withValues(alpha: 0.3)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      const BorderSide(color: Color(0xFF8B5CF6), width: 2),
                ),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.1),
              ),
              style: const TextStyle(color: Colors.white),
              keyboardType: TextInputType.number,
              validator: (value) {
                if (value?.isEmpty ?? true) return 'Ingrese la capacidad';
                final capacidad = int.tryParse(value!);
                if (capacidad == null) return 'Ingrese un número válido';
                if (capacidad <= 0) return 'La capacidad debe ser mayor a 0';
                if (capacidad > 20) return 'La capacidad máxima es 20 personas';
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(
            foregroundColor: Colors.white70,
          ),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _guardarMesa,
          style: ElevatedButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            backgroundColor: const Color(0xFF8B5CF6),
            foregroundColor: Colors.white,
            elevation: 4,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.esNueva ? Icons.add : Icons.save, size: 20),
              const SizedBox(width: 8),
              Text(widget.esNueva ? 'Crear Mesa' : 'Actualizar'),
            ],
          ),
        ),
      ],
    );
  }

  void _guardarMesa() {
    if (_formKey.currentState!.validate()) {
      final mesa = MesaModel(
        id: int.parse(_idController.text),
        capacidad: int.parse(_capacidadController.text),
        estado: widget.mesa?.estado ?? 'disponible',
        cliente: widget.mesa?.cliente,
        tiempo: widget.mesa?.tiempo,
        total: widget.mesa?.total,
        pedidoId: widget.mesa?.pedidoId,
        fechaReserva: widget.mesa?.fechaReserva,
        horaOcupacion: widget.mesa?.horaOcupacion,
      );

      widget.onGuardar(mesa);
      context.pop();
    }
  }
}
