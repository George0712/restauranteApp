import 'dart:developer' as developer;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:restaurante_app/core/helpers/snackbar_helper.dart';
import 'package:restaurante_app/data/models/additonal_model.dart';
import 'package:restaurante_app/data/models/incidencia_model.dart';
import 'package:restaurante_app/data/models/item_carrito_model.dart';
import 'package:restaurante_app/data/models/product_model.dart';
import 'package:restaurante_app/data/models/user_model.dart';
import 'package:restaurante_app/presentation/controllers/mesero/carrito_controller.dart';
import 'package:restaurante_app/presentation/providers/admin/admin_provider.dart';
import 'package:restaurante_app/presentation/providers/login/auth_service.dart';
import 'package:restaurante_app/presentation/providers/mesero/pedidos_provider.dart';
import 'package:restaurante_app/presentation/screens/mesero/pedidos/detalle_producto_screen.dart';
import 'package:restaurante_app/presentation/widgets/carrito_bottom.dart';
import 'package:restaurante_app/presentation/widgets/payment_bottom_sheet.dart';
import 'package:restaurante_app/data/models/mesa_model.dart';
import 'package:restaurante_app/presentation/providers/mesero/mesas_provider.dart';
import 'package:restaurante_app/presentation/widgets/search_text.dart';
import 'package:restaurante_app/presentation/widgets/cloudinary_image_widget.dart';
import 'package:restaurante_app/presentation/widgets/carrito/carrito_summary_card.dart';
import 'package:restaurante_app/presentation/widgets/carrito/carrito_items_list.dart';
import 'package:restaurante_app/presentation/widgets/carrito/carrito_actions_panel.dart';
import 'package:uuid/uuid.dart';

class SeleccionProductosScreen extends ConsumerStatefulWidget {
  final String pedidoId;
  final String? mesaId;
  final String? mesaNombre;
  final String? clienteNombre;
  final String orderMode;
  final String? clienteTelefono;
  final String? clienteDireccion;
  final String? clienteReferencia;

  const SeleccionProductosScreen({
    super.key,
    required this.pedidoId,
    this.mesaId,
    this.mesaNombre,
    this.clienteNombre,
    this.orderMode = 'mesa',
    this.clienteTelefono,
    this.clienteDireccion,
    this.clienteReferencia,
  });

  @override
  ConsumerState<SeleccionProductosScreen> createState() =>
      _SeleccionProductosScreenState();
}

class _SeleccionProductosScreenState
    extends ConsumerState<SeleccionProductosScreen>
    with TickerProviderStateMixin {
  TabController? _tabController;
  String categoriaSeleccionada = 'Todas';
  String categoriaIdSeleccionada = '';
  String filtroTexto = '';
  bool pedidoConfirmado = false;
  bool _agregandoExtras = false;
  bool _isScrolled = false;
  bool _isLoadingCarrito = false;

  @override
  void initState() {
    super.initState();

    // Cargar carrito cuando se inicia la pantalla
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _cargarCarritoDelPedido();
    });

    final categoriasAsync = ref.read(categoryDisponibleProvider);
    categoriasAsync.whenData((categorias) {
      final nombresCategorias = [
        'Todas',
        ...categorias.map((c) => c.name).toList()
      ];
      _tabController?.dispose();
      _tabController =
          TabController(length: nombresCategorias.length, vsync: this);
    });
  }

  Future<void> _cargarCarritoDelPedido() async {
    if (!mounted) return;

    setState(() {
      _isLoadingCarrito = true;
    });

    try {
      final productos = await ref.read(productsProvider.future);
      final adicionales = await ref.read(additionalProvider.future);

      await ref.read(carritoProvider.notifier).cargarDesdeFirestore(
            widget.pedidoId,
            productos,
            adicionales,
          );
    } catch (e) {
      developer.log('Error cargando carrito del pedido: $e', error: e);
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingCarrito = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final productosAsync = ref.watch(productsProvider);
    final carrito = ref.watch(carritoProvider);
    final pedidoAsync = ref.watch(pedidoPorIdProvider(widget.pedidoId));

    final esSoloCobro = pedidoAsync.maybeWhen(
      data: (pedidoData) {
        if (pedidoData == null) return false;
        final status =
            (pedidoData['status'] as String?)?.toLowerCase().trim() ?? '';
        final pagado = pedidoData['pagado'] == true;
        const estadosQueRequierenCobro = {
          'terminado',
          'entregado',
          'completado'
        };
        return !pagado && estadosQueRequierenCobro.contains(status);
      },
      orElse: () => false,
    );

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon:
              const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => Navigator.of(context).maybePop(),
          tooltip: 'Volver',
        ),
        actions: [
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: const Icon(
                  Icons.shopping_cart_outlined,
                  color: Colors.white,
                ),
                onPressed: () => _mostrarCarrito(context),
                tooltip: 'Ver carrito',
              ),
              if (carrito.isNotEmpty)
                Positioned(
                  right: 6,
                  top: 8,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF8B5CF6),
                          Color(0xFF7C3AED),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF8B5CF6).withValues(alpha: 0.4),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      carrito
                          .fold(0, (total, item) => total + item.cantidad)
                          .toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      extendBodyBehindAppBar: true,
      body: Container(
        width: double.infinity,
        height: double.infinity,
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
        child: SafeArea(
          child: productosAsync.when(
            data: (productos) {
              final categorias = [
                'Todas',
                ...productos.map((p) => p.category).toSet().toList()
              ];

              if (_isLoadingCarrito) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: Color(0xFF8B5CF6),
                  ),
                );
              }

              if (esSoloCobro) {
                return _buildSoloCobroView(context, productos);
              }

              return Column(
                children: [
                  _buildHeader(esSoloCobro),
                  _buildSearchBar(),
                  _buildCategorias(categorias),
                  if (_agregandoExtras) _buildExtrasBanner(),
                  Expanded(
                    child: NotificationListener<ScrollNotification>(
                      onNotification: (ScrollNotification scrollInfo) {
                        if (scrollInfo is ScrollUpdateNotification) {
                          final pixels = scrollInfo.metrics.pixels;
                          // Usar histéresis para evitar rebotes
                          final shouldBeScrolled =
                              _isScrolled ? pixels > 20 : pixels > 40;

                          if (shouldBeScrolled != _isScrolled) {
                            setState(() {
                              _isScrolled = shouldBeScrolled;
                            });
                          }
                        }
                        return false;
                      },
                      child: _buildProductosGrid(productos),
                    ),
                  ),
                ],
              );
            },
            loading: () => const Center(
              child: CircularProgressIndicator(
                color: Color(0xFF8B5CF6),
              ),
            ),
            error: (error, stack) => Center(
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
                    'Error al cargar productos',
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
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: esSoloCobro ? null : _buildCarritoBottomBar(context, carrito),
    );
  }

  Widget _buildHeader(bool esSoloCobro) {
    final orderMode = widget.orderMode.toLowerCase();
    final clienteNombreDecoded = _decodeIfNeeded(widget.clienteNombre);
    final clienteTelefono = _decodeIfNeeded(widget.clienteTelefono);
    final clienteDireccion = _decodeIfNeeded(widget.clienteDireccion);
    final clienteReferencia = _decodeIfNeeded(widget.clienteReferencia);
    final hasClienteNombre =
        clienteNombreDecoded != null && clienteNombreDecoded.trim().isNotEmpty;
    final hasDeliveryInfo = orderMode == 'domicilio' &&
        ((clienteTelefono?.trim().isNotEmpty ?? false) ||
            (clienteDireccion?.trim().isNotEmpty ?? false) ||
            (clienteReferencia?.trim().isNotEmpty ?? false));
    final displayRecipient = hasClienteNombre
        ? clienteNombreDecoded
        : (orderMode == 'domicilio' ? 'el domicilio' : 'el pedido');

    return Padding(
      padding: esSoloCobro
          ? const EdgeInsets.only(top: 8) // Un pequeño respiro superior si es necesario
          : const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (!esSoloCobro) ...[
                const Text(
                  'Seleccionar Productos',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 12),
              ],
              if (orderMode == 'mesa' && widget.mesaNombre != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.16),
                    ),
                  ),
                  child: Text(
                    widget.mesaNombre!,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              if (orderMode == 'domicilio')
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.16),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.delivery_dining_rounded,
                          size: 14, color: Colors.white70),
                      SizedBox(width: 6),
                      Text(
                        'Domicilio',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (!esSoloCobro) ...[
            const SizedBox(height: 8),
            Text(
              hasClienteNombre
                  ? 'Agregando productos para ${displayRecipient[0].toUpperCase()}${displayRecipient.substring(1)}'
                  : (orderMode == 'domicilio'
                      ? 'Agrega productos a este domicilio'
                      : 'Agregar productos al pedido'),
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.65),
                fontSize: 13,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
          if (hasDeliveryInfo) ...[
            const SizedBox(height: 8),
            if (clienteTelefono != null && clienteTelefono.trim().isNotEmpty)
              _buildDeliveryInfoRow(Icons.phone_rounded, clienteTelefono),
            if (clienteDireccion != null && clienteDireccion.trim().isNotEmpty)
              _buildDeliveryInfoRow(
                  Icons.location_on_rounded, clienteDireccion),
            if (clienteReferencia != null &&
                clienteReferencia.trim().isNotEmpty)
              _buildDeliveryInfoRow(Icons.push_pin_outlined, clienteReferencia),
          ],
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  Widget _buildDeliveryInfoRow(IconData icon, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 14, color: Colors.white.withValues(alpha: 0.7)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.75),
                fontSize: 12.5,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return SearchBarText(
      onChanged: (value) => setState(() => filtroTexto = value),
      hintText: 'Buscar Productos...',
    );
  }

  Widget _buildExtrasBanner() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF8B5CF6).withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(14),
          border:
              Border.all(color: const Color(0xFF8B5CF6).withValues(alpha: 0.3)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.add_circle_outline, color: Color(0xFF8B5CF6), size: 20),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Agregando productos al pedido en preparación',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Estos artículos se sumarán al pedido ya enviado a cocina. Los productos actuales no podrán modificarse ni eliminarse.',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      height: 1.35,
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

  Widget _buildCategorias(List<String> categorias) {
    final categoriasAsync = ref.watch(categoryDisponibleProvider);

    return categoriasAsync.when(
      data: (categoriasList) {
        final nombresCategorias = [
          'Todas',
          ...categoriasList.map((c) => c.name).toList()
        ];

        return Container(
          height: 50,
          margin: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: nombresCategorias.length,
            itemBuilder: (context, index) {
              final categoria = nombresCategorias[index];
              final isSelected = categoriaSeleccionada == categoria;

              return GestureDetector(
                onTap: () {
                  setState(() {
                    categoriaSeleccionada = categoria;
                    if (index == 0) {
                      categoriaIdSeleccionada = '';
                    } else {
                      categoriaIdSeleccionada = categoriasList[index - 1].id;
                    }
                  });
                },
                child: Container(
                  margin: const EdgeInsets.only(right: 12),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF8B5CF6)
                        : Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(25),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFF8B5CF6)
                          : Colors.white.withValues(alpha: 0.2),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isSelected
                            ? const Color(0xFF8B5CF6).withValues(alpha: 0.3)
                            : Colors.black.withValues(alpha: 0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    categoria,
                    style: TextStyle(
                      color: isSelected
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.8),
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w500,
                      fontSize: 14,
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Text('Error: $error'),
    );
  }

  Widget _buildProductosGrid(List<ProductModel> productos) {
    final productosFiltrados = productos.where((producto) {
      final matchesCategoria = categoriaIdSeleccionada.isEmpty ||
          producto.category == categoriaIdSeleccionada;
      final matchesTexto = filtroTexto.isEmpty ||
          producto.name.toLowerCase().contains(filtroTexto.toLowerCase());
      return matchesCategoria && matchesTexto;
    }).toList();

    if (productosFiltrados.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              'No se encontraron productos',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey.shade300,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    final isTablet = MediaQuery.of(context).size.width > 600;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GridView.builder(
        itemCount: productosFiltrados.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: isTablet ? 3 : 2,
          childAspectRatio: isTablet ? 0.75 : 0.7,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
        ),
        itemBuilder: (context, index) {
          final producto = productosFiltrados[index];
          return _buildProductoCard(producto);
        },
      ),
    );
  }

  Widget _buildProductoCard(ProductModel producto) {
    return GestureDetector(
      onTap: () => _mostrarDetalleProducto(producto),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.grey.shade800.withValues(alpha: 0.2),
              Colors.grey.shade900.withValues(alpha: 0.4),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: producto.disponible
                ? const Color(0xFF6366F1).withValues(alpha: 0.5)
                : const Color(0xFFEF4444).withValues(alpha: 0.4),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
            BoxShadow(
              color: producto.disponible
                  ? const Color(0xFF6366F1).withValues(alpha: 0.05)
                  : Colors.transparent,
              blurRadius: 15,
              spreadRadius: 1,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // SECCIÓN DE IMAGEN - 70% del espacio
            Expanded(
              flex: 5,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.grey.shade800,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(18),
                    topRight: Radius.circular(18),
                  ),
                ),
                child: Stack(
                  children: [
                    if (producto.photo != null && producto.photo!.isNotEmpty)
                      ClipRRect(
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(18),
                          topRight: Radius.circular(18),
                        ),
                        child: CloudinaryImageWidget(
                          imageUrl: producto.photo,
                          width: double.infinity,
                          height: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      )
                    else
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              const Color(0xFF6366F1).withValues(alpha: 0.15),
                              const Color(0xFF8B5CF6).withValues(alpha: 0.08),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.fastfood_rounded,
                            size: 52,
                            color: Color(0xFF6366F1),
                          ),
                        ),
                      ),
                    // Positioned(
                    //   top: 10,
                    //   left: 10,
                    //   child: Expanded(
                    //     child: Container(
                    //       padding: const EdgeInsets.symmetric(
                    //           horizontal: 6, vertical: 4),
                    //       decoration: BoxDecoration(
                    //         gradient: const LinearGradient(
                    //           colors: [
                    //             Color(0xFF6366F1),
                    //             Color(0xFF8B5CF6),
                    //           ],
                    //           begin: Alignment.topLeft,
                    //           end: Alignment.bottomRight,
                    //         ),
                    //         borderRadius: BorderRadius.circular(99),
                    //         boxShadow: [
                    //           BoxShadow(
                    //             color: const Color(0xFF6366F1)
                    //                 .withValues(alpha: 0.3),
                    //             blurRadius: 8,
                    //             offset: const Offset(0, 2),
                    //           ),
                    //         ],
                    //       ),
                    //       child: Row(
                    //         mainAxisSize: MainAxisSize.min,
                    //         children: [
                    //           const Icon(
                    //             Icons.attach_money_rounded,
                    //             color: Colors.white,
                    //             size: 18,
                    //           ),
                    //           Flexible(
                    //             child: Text(
                    //               producto.price.value
                    //                   .toStringAsFixed(0)
                    //                   .replaceAllMapped(
                    //                     RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
                    //                     (Match m) => '${m[1]}.',
                    //                   ),
                    //               style: const TextStyle(
                    //                 color: Colors.white,
                    //                 fontWeight: FontWeight.w900,
                    //                 fontSize: 14,
                    //                 letterSpacing: 0.5,
                    //                 shadows: [
                    //                   Shadow(
                    //                     color: Colors.black26,
                    //                     offset: Offset(0, 1),
                    //                     blurRadius: 2,
                    //                   ),
                    //                 ],
                    //               ),
                    //               maxLines: 1,
                    //               overflow: TextOverflow.ellipsis,
                    //             ),
                    //           ),
                    //         ],
                    //       ),
                    //     ),
                    //   ),
                    // ),
                  ],
                ),
              ),
            ),
            // SECCIÓN DE INFORMACIÓN - 30% del espacio
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF6366F1).withValues(alpha: 0.15),
                    const Color(0xFF8B5CF6).withValues(alpha: 0.08),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(18),
                  bottomRight: Radius.circular(18),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // NOMBRE DEL PRODUCTO - permite múltiples líneas
                  Text(
                    producto.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: Colors.white,
                      height: 1.3,
                      letterSpacing: 0.3,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 10),
                  // PRECIO - más prominente
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF10B981),
                          Color(0xFF059669),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF10B981).withValues(alpha: 0.4),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.attach_money_rounded,
                          color: Colors.white,
                          size: 16,
                        ),
                        Text(
                          producto.price.value.toStringAsFixed(0).replaceAllMapped(
                                RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
                                (Match m) => '${m[1]}.',
                              ),
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            fontSize: 16,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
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

  Widget? _buildCarritoBottomBar(
      BuildContext context, List<ItemCarrito> carrito) {
    // Siempre mostrar el footer si no estamos en modo solo cobro
    // para que el usuario pueda ver el total y acceder al resumen

    final total = carrito.fold<double>(0, (accumulator, item) {
      final precioBase = item.precioUnitario.value * item.cantidad;
      final precioAdicionales = item.adicionales?.fold<double>(
            0,
            (adicionalTotal, adicional) =>
                adicionalTotal + (adicional.price.value * item.cantidad),
          ) ??
          0;
      return accumulator + precioBase + precioAdicionales;
    });
    final cantidadTotal =
        carrito.fold(0, (total, item) => total + item.cantidad);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF1A1A2E),
            Color(0xFF16213E),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        border: Border(
          top: BorderSide(
            color: Colors.white.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$cantidadTotal ${cantidadTotal == 1 ? 'artículo' : 'artículos'}',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                  Text(
                    '\$${total.toStringAsFixed(0).replaceAllMapped(
                          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
                          (Match m) => '${m[1]}.',
                        )}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            ElevatedButton.icon(
              onPressed: () => _mostrarCarrito(context),
              icon: const Icon(Icons.shopping_cart, size: 20),
              label: const Text(
                'Ver Carrito',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
              style: ElevatedButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                backgroundColor: const Color(0xFF8B5CF6),
                foregroundColor: Colors.white,
                elevation: 4,
                shadowColor: const Color(0xFF8B5CF6).withValues(alpha: 0.4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSoloCobroView(
      BuildContext context, List<ProductModel> productos) {
    final carrito = ref.watch(carritoProvider);
    final adicionalesAsync = ref.watch(additionalProvider);
    final isAdmin = ref.watch(isAdminProvider);
    final pedidoAsync = ref.watch(pedidoPorIdProvider(widget.pedidoId));

    return adicionalesAsync.when(
      data: (adicionales) {
        return pedidoAsync.when(
          data: (pedidoData) {
            if (pedidoData == null) {
              return const Center(child: CircularProgressIndicator());
            }

            // Extraer datos del pedido de Firestore para asegurar consistencia
            final itemsRaw = (pedidoData['items'] as List?) ?? [];
            final subtotalPedido =
                (pedidoData['subtotal'] ?? pedidoData['total'] ?? 0.0)
                    .toDouble();
            final totalPedido =
                (pedidoData['total'] ?? subtotalPedido).toDouble();
            final cantidadTotal = itemsRaw.fold<int>(
                0, (sum, item) => sum + (item['quantity'] as int? ?? 0));

            // Si el carrito local está vacío, mapeamos los items de Firestore para la vista
            List<ItemCarrito> itemsParaMostrar = carrito;
            if (carrito.isEmpty && itemsRaw.isNotEmpty) {
              itemsParaMostrar = itemsRaw.map((item) {
                final producto = productos.firstWhere(
                  (p) => p.id == item['productId'],
                  orElse: () => ProductModel(
                    id: item['productId'],
                    name: item['name'] ?? 'Producto',
                    price: MoneyAmount((item['price'] ?? 0.0).toDouble()),
                    category: '',
                    disponible: true,
                    tiempoPreparacion: 0,
                    ingredientes: '',
                  ),
                );

                final adicionalesItem = <AdditionalModel>[];
                if (item['adicionales'] != null) {
                  for (final ad in item['adicionales']) {
                    adicionalesItem.add(adicionales.firstWhere(
                      (a) => a.id == ad['id'],
                      orElse: () => AdditionalModel(
                        id: ad['id'],
                        name: ad['name'] ?? ad['id'],
                        price: MoneyAmount((ad['price'] ?? 0.0).toDouble()),
                      ),
                    ));
                  }
                }

                return ItemCarrito(
                  producto: producto,
                  cantidad: item['quantity'] ?? 1,
                  precioUnitario: MoneyAmount((item['price'] ?? 0.0).toDouble()),
                  notas: item['notes'] ?? '',
                  adicionales:
                      adicionalesItem.isEmpty ? null : adicionalesItem,
                  modificacionesSeleccionadas:
                      adicionalesItem.map((a) => a.id).toList(),
                );
              }).toList();
            }

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(true),
                  const SizedBox(height: 20),
                  const Text(
                    'Cobro de Pedido',
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Colors.white),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.zero,
                      children: [
                        CarritoSummaryCard(
                          total: totalPedido,
                          cantidadTotal: cantidadTotal,
                        ),
                        const SizedBox(height: 16),
                        CarritoItemsList(
                          carrito: itemsParaMostrar,
                          adicionales: adicionales,
                          pedidoId: widget.pedidoId,
                          pedidoAsync: pedidoAsync,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  CarritoActionsPanel(
                    pedidoId: widget.pedidoId,
                    orderMode: widget.orderMode,
                    carrito: itemsParaMostrar,
                    isAdmin: isAdmin,
                    pedidoAsync: pedidoAsync,
                    onConfirmarSinPagar: () => _confirmarPedidoSinPagar(context),
                    onConfirmarYPagar: () => _confirmarPedidoYPagar(context),
                    onRegistrarPago: () => _registrarPago(context),
                    onModificarPedido: () => _modificarPedido(context),
                    onCancelarPedido: () => _cancelarPedido(context),
                    onActualizarPedido: () =>
                        _actualizarPedidoExistente(context),
                    onReportIssue: () => _reportarProblema(context),
                    onGenerarTicket: () => _mostrarTicketDesdeCarrito(context),
                    onConfirmarYPagarTakeaway: () =>
                        _confirmarYPagarTakeaway(context),
                    onConfirmarYPagarDelivery: () =>
                        _confirmarYPagarDelivery(context),
                  ),
                ],
              ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(child: Text('Error: $error')),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(child: Text('Error: $error')),
    );
  }

  void _mostrarDetalleProducto(ProductModel producto) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => DetalleProductoScreen(
        producto: producto,
        pedidoId: widget.pedidoId,
      ),
    );
  }

  void _mostrarCarrito(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => CarritoBottomSheet(
        pedidoId: widget.pedidoId,
        orderMode: widget.orderMode,
        onConfirmarSinPagar: () => _confirmarPedidoSinPagar(context),
        onConfirmarYPagar: () => _confirmarPedidoYPagar(context),
        onConfirmarYPagarTakeaway: () => _confirmarYPagarTakeaway(context),
        onConfirmarYPagarDelivery: () => _confirmarYPagarDelivery(context),
        onRegistrarPago: () {
          _registrarPago(context, isBottomSheet: true);
        },
        onModificarPedido: () => _modificarPedido(context),
        onCancelarPedido: () => _cancelarPedido(context),
        onActualizarPedido: () {
          _actualizarPedidoExistente(context);
        },
        onReportIssue: () => _reportarProblema(context),
        onGenerarTicket: () => _mostrarTicketDesdeCarrito(context),
      ),
    );
  }

  Future<void> _confirmarPedidoSinPagar(BuildContext sheetContext) async {
    final carrito = ref.read(carritoProvider);
    if (carrito.isEmpty) {
      _mostrarError(context, 'Agrega productos antes de enviar el pedido.');
      return;
    }
    try {
      await _crearActualizarPedido(carrito, 'pendiente', false);
      if (!mounted) return;
      if (sheetContext.mounted) {
        Navigator.of(sheetContext).pop();
      }
      if (!mounted) return;
    } catch (e) {
      _mostrarError(context, 'Error al confirmar pedido: $e');
    }
  }

  Future<void> _confirmarPedidoYPagar(BuildContext sheetContext) async {
    final carrito = ref.read(carritoProvider);
    if (carrito.isEmpty) {
      _mostrarError(context, 'Agrega productos antes de generar el ticket.');
      return;
    }
    try {
      await _crearActualizarPedido(carrito, 'pendiente', false);
      if (!mounted) return;
      final ticketInfo =
          await _generarTicketFactura(context, mostrarMensaje: false);
      context.pop();
      if (!mounted) return;
      await _abrirTicketPreview(ticketId: ticketInfo?['ticketId'] as String?);
    } catch (e) {
      if (!mounted) return;
      _mostrarError(context, 'Error al confirmar y generar ticket: $e');
    }
  }

  // Método específico para pedidos para llevar: envía a cocina y procesa pago inmediatamente
  Future<void> _confirmarYPagarTakeaway(BuildContext sheetContext) async {
    final carrito = ref.read(carritoProvider);
    if (carrito.isEmpty) {
      _mostrarError(context, 'Agrega productos antes de confirmar el pedido.');
      return;
    }

    try {
      // 1. Guardar el pedido con status='nuevo' para que el modal de pago lo detecte
      // pero no se envíe a cocina aún.
      await _crearActualizarPedido(carrito, 'nuevo', false);
      
      if (!mounted) return;

      // 2. Cerrar el carrito
      if (sheetContext.mounted) {
        Navigator.of(sheetContext).pop();
      }

      if (!mounted) return;

      // 4. Abrir el diálogo de pago inmediatamente
      final pagoCompletado = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        isDismissible: true,
        builder: (_) => PaymentBottomSheet(
          pedidoId: widget.pedidoId,
          onPaid: () => ref.read(carritoProvider.notifier).limpiarCarrito(),
        ),
      );

      // 5. Si el pago fue completado, actualizar estado a pendiente, generar el ticket y mostrar
      if (pagoCompletado == true && mounted) {
        // Enviar a cocina
        await FirebaseFirestore.instance.collection('pedido').doc(widget.pedidoId).update({
          'status': 'pendiente',
        });

        await _cargarCarritoDelPedido();

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pago registrado correctamente')),
        );

        // Generar y mostrar el ticket, reemplazando la pantalla actual
        // para que al cerrar el ticket se vuelva a la pantalla anterior (takeaway list)
        final ticketInfo =
            await _generarTicketFactura(context, mostrarMensaje: false);
        await _abrirTicketPreviewYCerrarPedido(
            ticketId: ticketInfo?['ticketId'] as String?);
      }
    } catch (e) {
      if (!mounted) return;
      _mostrarError(context, 'Error al procesar el pedido: $e');
    }
  }

  // Método específico para pedidos domiciliarios: muestra opciones de pago antes de enviar a cocina
  Future<void> _confirmarYPagarDelivery(BuildContext sheetContext) async {
    final carrito = ref.read(carritoProvider);
    if (carrito.isEmpty) {
      _mostrarError(context, 'Agrega productos antes de confirmar el pedido.');
      return;
    }

    try {
      // 1. Cerrar el carrito primero
      Navigator.of(sheetContext).pop();

      if (!mounted) return;

      // 2. Mostrar las opciones de pago (cash o paga al recibir)
      final pagoResult = await showModalBottomSheet<Map<String, dynamic>>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        isDismissible: true,
        builder: (_) => _DeliveryPaymentOptionsSheet(
          pedidoId: widget.pedidoId,
          total: ref.read(carritoControllerProvider).calcularTotal(),
        ),
      );

      if (pagoResult == null || !mounted) return;

      final paymentMethod = pagoResult['method'] as String;
      final shouldProceed = pagoResult['proceed'] as bool? ?? false;

      if (!shouldProceed) return;

      // 3. Guardar el pedido con el método de pago seleccionado
      await _crearActualizarPedido(carrito, 'pendiente', false);

      if (!mounted) return;

      // 4. Actualizar el estado de pago según la selección
      final user = await ref.read(userModelProvider.future);
      final processedByName = '${user.nombre} ${user.apellidos}'.trim();

      if (paymentMethod == 'pay_on_delivery') {
        // Paga al recibir - pedido con pago pendiente
        final paymentData = <String, dynamic>{
          'method': 'pay_on_delivery',
          'status': 'pending',
          'amount': ref.read(carritoControllerProvider).calcularTotal(),
          'processedAt': FieldValue.serverTimestamp(),
        };

        paymentData['processedBy'] = user.uid;
        paymentData['processedByName'] = processedByName;

        await FirebaseFirestore.instance
            .collection('pedido')
            .doc(widget.pedidoId)
            .update({
          'pagado': false,
          'paymentStatus': 'pending',
          'payment': paymentData,
          // NO actualizar updatedAt para mantener el orden de llegada
        });

        await _cargarCarritoDelPedido();

        if (!mounted) return;

        // Volver a la pantalla anterior
        if (mounted) {
          context.pop();
        }
      } else if (paymentMethod == 'cash') {
        // Pago en efectivo - procesar pago inmediatamente
        final paymentData = <String, dynamic>{
          'method': 'cash',
          'status': 'completed',
          'amount': ref.read(carritoControllerProvider).calcularTotal(),
          'processedAt': FieldValue.serverTimestamp(),
        };

        paymentData['processedBy'] = user.uid;
        paymentData['processedByName'] = processedByName;

        await FirebaseFirestore.instance
            .collection('pedido')
            .doc(widget.pedidoId)
            .update({
          'pagado': true,
          'paymentStatus': 'paid',
          'paidAt': FieldValue.serverTimestamp(),
          'payment': paymentData,
          // NO actualizar updatedAt para mantener el orden de llegada
        });

        await _cargarCarritoDelPedido();

        if (!mounted) return;

        SnackbarHelper.showSuccess(
          'Pago en efectivo registrado correctamente',
        );

        // Generar y mostrar el ticket, reemplazando la pantalla actual
        // para que al cerrar el ticket se vuelva a la pantalla anterior (delivery list)
        final ticketInfo =
            await _generarTicketFactura(context, mostrarMensaje: false);
        await _abrirTicketPreviewYCerrarPedido(
            ticketId: ticketInfo?['ticketId'] as String?);
      }
    } catch (e) {
      if (!mounted) return;
      _mostrarError(context, 'Error al procesar el pedido: $e');
    }
  }

  Future<void> _actualizarPedidoExistente(BuildContext sheetContext) async {
    final carrito = ref.read(carritoProvider);
    if (carrito.isEmpty) {
      _mostrarError(context, 'No hay cambios para enviar a cocina.');
      return;
    }
    try {
      final pedidoDoc = await FirebaseFirestore.instance
          .collection('pedido')
          .doc(widget.pedidoId)
          .get();
      final data = pedidoDoc.data();
      final estadoActual = (data?['status'] ?? 'pendiente').toString();
      final pagadoActual = data?['pagado'] == true;
      await _crearActualizarPedido(carrito, estadoActual, pagadoActual);
      if (!mounted) return;
      if (sheetContext.mounted) {
        Navigator.of(sheetContext).pop();
      }
      if (!mounted) return;
      SnackbarHelper.showSuccess(
        'Pedido actualizado y enviado a cocina',
      );
    } catch (e) {
      _mostrarError(context, 'Error al actualizar el pedido: $e');
    }
  }

  Future<void> _registrarPago(BuildContext contextToUse, {bool isBottomSheet = false}) async {
    Map<String, dynamic>? pedidoData;
    try {
      final pedidoSnapshot = await FirebaseFirestore.instance
          .collection('pedido')
          .doc(widget.pedidoId)
          .get();
      if (!pedidoSnapshot.exists) {
        if (!mounted) return;
        _mostrarError(context, 'No encontramos informacion del pedido.');
        return;
      }
      pedidoData = pedidoSnapshot.data() as Map<String, dynamic>;
      final estado =
          (pedidoData['status'] ?? 'pendiente').toString().toLowerCase();
      final estadoNormalizado = estado.replaceAll(' ', '_');
      final pagado = pedidoData['pagado'] == true;
      final esEstadoTerminado = estadoNormalizado == 'terminado' ||
          estadoNormalizado == 'entregado' ||
          estadoNormalizado == 'completado';
      if (!pagado && !esEstadoTerminado) {
        if (!mounted) return;
        SnackbarHelper.showInfo(
          'Debes marcar el pedido como terminado antes de registrar el pago.',
        );
        return;
      }
    } catch (e) {
      if (!mounted) return;
      _mostrarError(context, 'No se pudo preparar el pago: $e');
      return;
    }
    if (!mounted) return;
    if (isBottomSheet && contextToUse.mounted) {
      Navigator.of(contextToUse).pop();
    }
    try {
      if (!mounted) return;
      final pagoCompletado = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => PaymentBottomSheet(
          pedidoId: widget.pedidoId,
          onPaid: () => ref.read(carritoProvider.notifier).limpiarCarrito(),
        ),
      );
      if (pagoCompletado == true) {
        await _cargarCarritoDelPedido();
        if (!mounted) return;
        SnackbarHelper.showSuccess(
          'Pago registrado correctamente.',
        );
        if (!mounted) return;
        final ticketInfo =
            await _generarTicketFactura(context, mostrarMensaje: false);

        // Liberar mesa antes de navegar al ticket
        if (widget.orderMode.toLowerCase() == 'mesa') {
          await _liberarMesaTrasPago(pedidoData: pedidoData);
        }

        // Navegar al ticket y remover la pantalla actual del stack
        // para que al cerrar el ticket se vuelva a mesas
        if (!mounted) return;
        await _abrirTicketPreviewYCerrarPedido(
            ticketId: ticketInfo?['ticketId'] as String?);
      }
    } catch (e) {
      developer.log('EXCEPCION EN REGISTRAR PAGO: $e', error: e);
      if (!mounted) return;
      _mostrarError(context, 'Error al registrar el pago: $e');
    }
  }

  Future<bool> _liberarMesaTrasPago({Map<String, dynamic>? pedidoData}) async {
    try {
      Map<String, dynamic>? data = pedidoData;
      if (data == null) {
        final pedidoSnapshot = await FirebaseFirestore.instance
            .collection('pedido')
            .doc(widget.pedidoId)
            .get();
        data = pedidoSnapshot.data();
      }
      final mesaIdRaw = widget.mesaId ?? data?['mesaId']?.toString();
      final mesaIdInt = mesaIdRaw is String
          ? int.tryParse(mesaIdRaw)
          : (mesaIdRaw is int ? mesaIdRaw : null);
      if (mesaIdInt == null) {
        return false;
      }
      MesaModel? mesaActual;
      final mesas = ref.read(mesasStreamProvider).value ?? [];
      for (final mesa in mesas) {
        if (mesa.id == mesaIdInt) {
          mesaActual = mesa;
          break;
        }
      }
      mesaActual ??= await _obtenerMesaDesdeFirestore(mesaIdInt);
      if (mesaActual == null) {
        return false;
      }
      final mesaActualizada = mesaActual.copyWith(
        estado: 'disponible',
        cliente: null,
        tiempo: null,
        total: null,
        pedidoId: null,
        horaOcupacion: null,
        fechaReserva: null,
      );
      await ref.read(mesaActionsProvider).editarMesa(mesaActualizada);
      return true;
    } catch (e) {
      debugPrint('No se pudo liberar la mesa tras el pago: $e');
      return false;
    }
  }

  Future<MesaModel?> _obtenerMesaDesdeFirestore(int mesaId) async {
    try {
      final query = await FirebaseFirestore.instance
          .collection('mesa')
          .where('id', isEqualTo: mesaId)
          .limit(1)
          .get();
      if (query.docs.isEmpty) {
        return null;
      }
      final doc = query.docs.first;
      return MesaModel.fromMap(doc.data(), doc.id);
    } catch (e) {
      debugPrint('No se encontro la mesa $mesaId para liberar: $e');
      return null;
    }
  }

  Future<void> _mostrarTicketDesdeCarrito(BuildContext sheetContext) async {
    if (!mounted) return;
    final ticketInfo =
        await _generarTicketFactura(context, mostrarMensaje: true);
    if (ticketInfo == null) {
      return;
    }
    if (!mounted) return;
    if (sheetContext.mounted) {
      Navigator.of(sheetContext).pop();
    }
    await _abrirTicketPreview(ticketId: ticketInfo['ticketId'] as String?);
  }

  Future<void> _abrirTicketPreview({String? ticketId}) async {
    if (!mounted) return;
    final queryParams = <String, String>{};
    if (widget.mesaId != null && widget.mesaId!.isNotEmpty) {
      queryParams['mesaId'] = widget.mesaId!;
    }
    final mesaNombre = _decodeIfNeeded(widget.mesaNombre);
    final clienteNombre = _decodeIfNeeded(widget.clienteNombre);
    if (mesaNombre != null && mesaNombre.isNotEmpty) {
      queryParams['mesaNombre'] = mesaNombre;
    }
    if (clienteNombre != null && clienteNombre.isNotEmpty) {
      queryParams['clienteNombre'] = clienteNombre;
    }
    if (ticketId != null && ticketId.isNotEmpty) {
      queryParams['ticketId'] = ticketId;
    }
    final uri = Uri(
      path: '/mesero/pedidos/ticket/${widget.pedidoId}',
      queryParameters: queryParams.isEmpty ? null : queryParams,
    );
    context.push(uri.toString());
  }

  /// Navega al ticket preview y cierra la pantalla actual de pedido
  Future<void> _abrirTicketPreviewYCerrarPedido({String? ticketId}) async {
    if (!mounted) return;
    final queryParams = <String, String>{};
    if (widget.mesaId != null && widget.mesaId!.isNotEmpty) {
      queryParams['mesaId'] = widget.mesaId!;
    }
    final mesaNombre = _decodeIfNeeded(widget.mesaNombre);
    final clienteNombre = _decodeIfNeeded(widget.clienteNombre);
    if (mesaNombre != null && mesaNombre.isNotEmpty) {
      queryParams['mesaNombre'] = mesaNombre;
    }
    if (clienteNombre != null && clienteNombre.isNotEmpty) {
      queryParams['clienteNombre'] = clienteNombre;
    }
    if (ticketId != null && ticketId.isNotEmpty) {
      queryParams['ticketId'] = ticketId;
    }
    final uri = Uri(
      path: '/mesero/pedidos/ticket/${widget.pedidoId}',
      queryParameters: queryParams.isEmpty ? null : queryParams,
    );
    context.pushReplacement(uri.toString());
  }

  Future<void> _actualizarMesaTrasCancelacion({
    required int mesaIdInt,
    required String nuevoPedidoId,
    String? clienteNombre,
  }) async {
    try {
      final mesas = ref.read(mesasStreamProvider).value ?? [];
      MesaModel? mesaActual;
      for (final mesa in mesas) {
        if (mesa.id == mesaIdInt) {
          mesaActual = mesa;
          break;
        }
      }
      if (mesaActual == null) {
        return;
      }
      final mesaActualizada = mesaActual.copyWith(
        estado: 'ocupada',
        pedidoId: nuevoPedidoId,
        cliente: clienteNombre ?? mesaActual.cliente,
        horaOcupacion: mesaActual.horaOcupacion ?? DateTime.now(),
      );
      await ref.read(mesaActionsProvider).editarMesa(mesaActualizada);
    } catch (e) {
      debugPrint('No se pudo actualizar la mesa tras cancelacion: $e');
    }
  }

  void _volverAPantallaDeMesas() {
    if (!mounted) {
      return;
    }
    final router = GoRouter.of(context);
    final fallbackRoute = widget.orderMode.toLowerCase() == 'domicilio'
        ? '/mesero/pedidos/domicilio'
        : '/mesero/pedidos/mesas';
    if (router.canPop()) {
      router.pop();
    } else {
      router.go(fallbackRoute);
    }
  }

  Future<Map<String, dynamic>?> _generarTicketFactura(BuildContext context,
      {bool mostrarMensaje = true}) async {
    try {
      final pedidoRef =
          FirebaseFirestore.instance.collection('pedido').doc(widget.pedidoId);
      final pedidoSnapshot = await pedidoRef.get();
      if (!pedidoSnapshot.exists) {
        if (mostrarMensaje && context.mounted) {
          _mostrarError(
              context, 'Aun no hay un pedido para generar un ticket.');
        }
        return null;
      }
      final data = pedidoSnapshot.data() as Map<String, dynamic>;
      final items = (data['items'] as List?) ?? [];
      if (items.isEmpty) {
        if (mostrarMensaje && context.mounted) {
          _mostrarError(
            context,
            'Agrega productos al pedido antes de generar un ticket.',
          );
        }
        return null;
      }
      final totalPedido = _asDouble(data['total'] ?? data['subtotal'] ?? 0);
      final subtotalPedido = _asDouble(data['subtotal'] ?? totalPedido);
      final pagado = data['pagado'] == true;
      final estado = (data['status'] ?? 'pendiente').toString();
      final numeroTicket =
          '${widget.pedidoId}-${DateTime.now().millisecondsSinceEpoch}';
      final ticketForFirestore = {
        'numeroTicket': numeroTicket,
        'pedidoId': widget.pedidoId,
        'createdAt': FieldValue.serverTimestamp(),
        'mesaId': data['mesaId'],
        'mesaNombre': data['mesaNombre'],
        'clienteNombre': data['clienteNombre'],
        'subtotal': subtotalPedido,
        'total': totalPedido,
        'pagado': pagado,
        'paymentStatus': pagado ? 'paid' : 'pending',
        'estadoPedido': estado,
        'items': items,
      };
      final ticketRef =
          await pedidoRef.collection('tickets').add(ticketForFirestore);
      await pedidoRef.set({
        'ultimoTicketGeneradoAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return {
        'ticketId': ticketRef.id,
      };
    } catch (e) {
      if (mostrarMensaje && context.mounted) {
        _mostrarError(context, 'Error al generar ticket: $e');
      } else {
        debugPrint('Error al generar ticket: $e');
      }
      return null;
    }
  }

  void _modificarPedido(BuildContext sheetContext) {
    Navigator.of(sheetContext).pop();
    if (!mounted) return;
    setState(() {
      _agregandoExtras = false;
    });
  }

  Future<void> _cancelarPedido(BuildContext sheetContext) async {
    final shouldCancel = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancelar Pedido'),
        content:
            const Text('Estas seguro de que quieres cancelar este pedido?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Si, cancelar'),
          ),
        ],
      ),
    );
    if (shouldCancel == true) {
      try {
        final pedidoRef = FirebaseFirestore.instance
            .collection('pedido')
            .doc(widget.pedidoId);
        final pedidoSnapshot = await pedidoRef.get();
        final pedidoData = pedidoSnapshot.data();
        UserModel? user;
        try {
          user = await ref.read(userModelProvider.future);
        } catch (_) {
          user = null;
        }
        final updateData = <String, dynamic>{
          'status': 'cancelado',
          'pagado': false,
          'paymentStatus': 'void',
          'cancelledAt': FieldValue.serverTimestamp(),
          // NO actualizar updatedAt para mantener el orden de llegada
        };
        if (user != null) {
          updateData['cancelledBy'] = user.uid;
          updateData['cancelledByName'] =
              '${user.nombre} ${user.apellidos}'.trim();
        }
        updateData['payment'] = FieldValue.delete();
        updateData['paidAt'] = FieldValue.delete();
        await pedidoRef.update(updateData);
        ref.read(carritoProvider.notifier).limpiarCarrito();
        final mesaIdInt = widget.mesaId != null
            ? int.tryParse(widget.mesaId!)
            : pedidoData?['mesaId'] as int?;
        final mesaNombre = _decodeIfNeeded(
          widget.mesaNombre ?? pedidoData?['mesaNombre']?.toString(),
        );
        final clienteNombre = _decodeIfNeeded(
          widget.clienteNombre ?? pedidoData?['clienteNombre']?.toString(),
        );
        if (mesaIdInt != null) {
          final nuevoPedidoId = const Uuid().v4();
          final etiquetaMesa =
              (mesaNombre != null && mesaNombre.trim().isNotEmpty)
                  ? mesaNombre
                  : 'Mesa $mesaIdInt';
          final nuevoPedidoData = <String, dynamic>{
            'id': nuevoPedidoId,
            'items': const [],
            'initialItems': const [],
            'subtotal': 0,
            'total': 0,
            'status': 'nuevo',
            'pagado': false,
            'paymentStatus': 'pending',
            'mode': pedidoData?['mode'] ?? 'mesa',
            'tableNumber': etiquetaMesa,
            'meseroId': user?.uid ?? pedidoData?['meseroId'],
            'meseroNombre': user != null
                ? user.meseroNombreParaPedido()
                : pedidoData?['meseroNombre'],
            'mesaId': mesaIdInt,
            'mesaNombre': etiquetaMesa,
            'clienteNombre': clienteNombre,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          };
          await FirebaseFirestore.instance
              .collection('pedido')
              .doc(nuevoPedidoId)
              .set(nuevoPedidoData);
          await _actualizarMesaTrasCancelacion(
            mesaIdInt: mesaIdInt,
            nuevoPedidoId: nuevoPedidoId,
            clienteNombre: clienteNombre,
          );
          if (!mounted) return;
          if (sheetContext.mounted) {
            Navigator.of(sheetContext).pop();
          }
          if (!mounted) return;
          setState(() {
            _agregandoExtras = false;
            pedidoConfirmado = false;
          });
        } else {
          if (!mounted) return;
          if (sheetContext.mounted) {
            Navigator.of(sheetContext).pop();
          }
          if (!mounted) return;
          setState(() {
            _agregandoExtras = false;
            pedidoConfirmado = false;
          });
          _mostrarError(context, 'Pedido cancelado.');
        }
        if (!mounted) return;
        _volverAPantallaDeMesas();
      } catch (e) {
        if (!mounted) return;
        _mostrarError(context, 'Error al cancelar pedido: $e');
      }
    }
  }

  Future<void> _crearActualizarPedido(
      List<ItemCarrito> carrito, String status, bool pagado) async {
    final adicionalesAsync = await ref.read(additionalProvider.future);
    // Obtener informacion del mesero
    UserModel? user;
    bool isAdmin = false;
    try {
      user = await ref.read(userModelProvider.future);
      isAdmin = user?.rol.toLowerCase() == 'admin';
    } catch (e) {
      user = null;
      isAdmin = ref.read(isAdminProvider);
    }
    // ... codigo de items y totales igual ...
    final items = carrito.map((item) {
      final adicionales = item.modificacionesSeleccionadas
          .map((id) => adicionalesAsync.firstWhere((a) => a.id == id))
          .toList();
      return {
        'productId': item.producto.id,
        'name': item.producto.name,
        'price': item.precioUnitario.value,
        'quantity': item.cantidad,
        'notes': item.notas,
        'adicionales': adicionales.map((a) => a.toMap()).toList(),
      };
    }).toList();
    final subtotal = carrito.fold<double>(0, (accumulator, item) {
      final precioBase = item.precioUnitario.value * item.cantidad;
      final precioAdicionales = item.adicionales?.fold<double>(
            0,
            (adicionalTotal, adicional) =>
                adicionalTotal + (adicional.price.value * item.cantidad),
          ) ??
          0;
      return accumulator + precioBase + precioAdicionales;
    });
    final orderMode = widget.orderMode.toLowerCase();
    final mesaIdInt = (orderMode == 'mesa' && widget.mesaId != null)
        ? int.tryParse(widget.mesaId!)
        : null;
    final mesaNombre = _decodeIfNeeded(widget.mesaNombre);
    final clienteNombre = _decodeIfNeeded(widget.clienteNombre);
    final clienteTelefono = _decodeIfNeeded(widget.clienteTelefono);
    final clienteDireccion = _decodeIfNeeded(widget.clienteDireccion);
    final clienteReferencia = _decodeIfNeeded(widget.clienteReferencia);
    final tableNumber = orderMode == 'mesa'
        ? (mesaNombre ??
            (mesaIdInt != null ? 'Mesa $mesaIdInt' : null) ??
            widget.pedidoId)
        : null;

    // Verificar si el pedido ya existe para no sobrescribir createdAt
    final pedidoRef =
        FirebaseFirestore.instance.collection('pedido').doc(widget.pedidoId);
    final pedidoExistente = await pedidoRef.get();
    final esNuevo = !pedidoExistente.exists;

    final pedidoData = <String, dynamic>{
      'id': widget.pedidoId,
      'items': items,
      'subtotal': subtotal,
      'total': subtotal,
      'status': status,
      'pagado': pagado,
      'paymentStatus': pagado ? 'paid' : 'pending',
      'mode': orderMode,
      'meseroId': user?.uid,
      'meseroNombre': user != null
          ? user.meseroNombreParaPedido()
          : (isAdmin ? 'Admin' : 'Mesero desconocido'),
    };

    // Solo agregar timestamps si es un pedido nuevo
    if (esNuevo) {
      pedidoData['createdAt'] = FieldValue.serverTimestamp();
      pedidoData['updatedAt'] = FieldValue.serverTimestamp();
    }
    // Si ya existe, NO actualizar updatedAt para mantener el orden de llegada
    if (tableNumber != null) {
      pedidoData['tableNumber'] = tableNumber;
    }
    if (orderMode == 'mesa' && mesaIdInt != null) {
      pedidoData['mesaId'] = mesaIdInt;
    }
    if (mesaNombre != null && mesaNombre.trim().isNotEmpty) {
      pedidoData['mesaNombre'] = mesaNombre;
    }
    if (clienteNombre != null && clienteNombre.trim().isNotEmpty) {
      pedidoData['clienteNombre'] = clienteNombre;
      pedidoData['cliente'] = clienteNombre;
    }
    if (orderMode == 'domicilio') {
      if (clienteTelefono != null && clienteTelefono.trim().isNotEmpty) {
        pedidoData['clienteTelefono'] = clienteTelefono;
        pedidoData['phone'] = clienteTelefono;
      }
      if (clienteDireccion != null && clienteDireccion.trim().isNotEmpty) {
        pedidoData['clienteDireccion'] = clienteDireccion;
        pedidoData['address'] = clienteDireccion;
      }
      if (clienteReferencia != null && clienteReferencia.trim().isNotEmpty) {
        pedidoData['clienteReferencia'] = clienteReferencia;
        pedidoData['reference'] = clienteReferencia;
      }
    }

    await pedidoRef.set(pedidoData, SetOptions(merge: true));
    setState(() {
      pedidoConfirmado = status != 'nuevo';
    });
  }

  double _asDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }

  String? _decodeIfNeeded(String? value) {
    if (value == null) return null;
    try {
      return Uri.decodeComponent(value);
    } catch (_) {
      return value;
    }
  }

  void _mostrarError(BuildContext context, String mensaje) {
    if (mounted) {
      SnackbarHelper.showError(mensaje);
    }
  }

  Future<void> _reportarProblema(BuildContext context) async {
    final TextEditingController reportController = TextEditingController();
    bool isLoading = false;

    // Obtener información del pedido desde Firestore
    DocumentSnapshot? pedidoDoc;
    try {
      pedidoDoc = await FirebaseFirestore.instance
          .collection('pedido')
          .doc(widget.pedidoId)
          .get();
    } catch (e) {
      SnackbarHelper.showError('Error al obtener información del pedido');
      return;
    }

    final pedidoData = pedidoDoc.data() as Map<String, dynamic>?;
    final pedidoNumero = _generateFriendlyId(widget.pedidoId);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Container(
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            gradient: const LinearGradient(
              colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
            left: 20,
            right: 20,
            top: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.report_problem_outlined,
                      color: Color(0xFFEF4444),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Reportar problema',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Pedido #$pedidoNumero',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.6),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: isLoading
                        ? null
                        : () => Navigator.of(context).pop(),
                    icon: Icon(
                      Icons.close_rounded,
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              // Descripción
              Text(
                'Describe el problema con este pedido:',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 12),
              // Campo de texto
              TextField(
                controller: reportController,
                maxLines: 4,
                enabled: !isLoading,
                decoration: InputDecoration(
                  hintText: 'Ej: Cliente canceló, producto no disponible, error en el pedido, problema con el pago...',
                  hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.4)),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.05),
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
                    borderSide: const BorderSide(color: Color(0xFFEF4444), width: 2),
                  ),
                  contentPadding: const EdgeInsets.all(16),
                ),
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 24),
              // Botones
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: isLoading
                          ? null
                          : () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: isLoading
                          ? null
                          : () async {
                              if (reportController.text.trim().isEmpty) {
                                SnackbarHelper.showWarning(
                                    'Por favor describe el problema');
                                return;
                              }
                              setState(() => isLoading = true);
                              try {
                                await _submitReport(
                                    context, reportController.text.trim(), pedidoData);
                                if (context.mounted) {
                                  Navigator.of(context).pop();
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  SnackbarHelper.showError(
                                      'Error al reportar: $e');
                                }
                              } finally {
                                if (context.mounted) {
                                  setState(() => isLoading = false);
                                }
                              }
                            },
                      icon: isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : const Icon(Icons.send_rounded, size: 18),
                      label: Text(isLoading ? 'Enviando...' : 'Enviar reporte'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFEF4444),
                        foregroundColor: Colors.white,
                        disabledBackgroundColor:
                            const Color(0xFFEF4444).withValues(alpha: 0.5),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submitReport(BuildContext context, String descripcion,
      Map<String, dynamic>? pedidoData) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('No hay usuario autenticado');
      }

      // Obtener información del mesero
      final userDoc = await FirebaseFirestore.instance
          .collection('usuario')
          .doc(user.uid)
          .get();

      final userData = userDoc.data();
      if (userData == null) {
        throw Exception('Usuario no encontrado en Firestore');
      }
      final actor = UserModel.fromMap(userData, user.uid);
      final meseroNombre = actor.meseroNombreParaPedido();

      // Obtener información de la mesa si existe
      String? mesaId;
      String? mesaNombre;
      if (widget.orderMode.toLowerCase() == 'mesa') {
        if (widget.mesaId != null) {
          mesaId = widget.mesaId;
        } else if (pedidoData != null && pedidoData['mesaId'] != null) {
          mesaId = pedidoData['mesaId'].toString();
        }
        mesaNombre = widget.mesaNombre ??
            pedidoData?['mesaNombre']?.toString() ??
            (mesaId != null ? 'Mesa $mesaId' : null);
      }

      // Crear la incidencia
      final incidencia = Incidencia(
        tipo: 'cocina',
        categoria: 'normal',
        asunto: 'Problema con pedido #${_generateFriendlyId(widget.pedidoId)}',
        descripcion: descripcion,
        meseroId: user.uid,
        meseroNombre: meseroNombre,
        mesaId: mesaId,
        mesaNombre: mesaNombre,
        pedidoId: widget.pedidoId,
        createdAt: DateTime.now(),
      );

      // Guardar en Firebase
      await FirebaseFirestore.instance
          .collection('incidencia')
          .add(incidencia.toJson());

      if (!context.mounted) return;

      SnackbarHelper.showSuccess(
          'Problema reportado exitosamente. El administrador será notificado.');
    } catch (e) {
      if (!context.mounted) return;
      rethrow;
    }
  }

  String _generateFriendlyId(String? fullId) {
    if (fullId == null || fullId.isEmpty) return 'N/A';
    final hash = fullId.hashCode.abs();
    return (hash % 10000).toString().padLeft(4, '0');
  }
}

// Widget para mostrar opciones de pago para pedidos domiciliarios
class _DeliveryPaymentOptionsSheet extends StatefulWidget {
  final String pedidoId;
  final double total;

  const _DeliveryPaymentOptionsSheet({
    required this.pedidoId,
    required this.total,
  });

  @override
  State<_DeliveryPaymentOptionsSheet> createState() =>
      _DeliveryPaymentOptionsSheetState();
}

class _DeliveryPaymentOptionsSheetState
    extends State<_DeliveryPaymentOptionsSheet> {
  String _selectedMethod = 'cash';

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF1A1B23),
            Color(0xFF2D2E37),
          ],
        ),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).padding.bottom + 20,
        top: 20,
        left: 24,
        right: 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.grey.shade600,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const Text(
            'Seleccionar método de pago',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Elige cómo se procesará el pago de este pedido',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade400,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Container(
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
                  'Total del pedido',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '\$${widget.total.toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Theme(
            data: ThemeData(
              unselectedWidgetColor: Colors.grey.shade600,
            ),
            child: RadioListTile<String>(
              value: 'cash',
              groupValue: _selectedMethod,
              onChanged: (value) {
                setState(() {
                  _selectedMethod = value ?? 'cash';
                });
              },
              title: const Text(
                'Pago inmediato en efectivo',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                'El pago se registra ahora y se envía a cocina',
                style: TextStyle(color: Colors.grey.shade400),
              ),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              activeColor: const Color(0xFF22C55E),
            ),
          ),
          const SizedBox(height: 12),
          Theme(
            data: ThemeData(
              unselectedWidgetColor: Colors.grey.shade600,
            ),
            child: RadioListTile<String>(
              value: 'pay_on_delivery',
              groupValue: _selectedMethod,
              onChanged: (value) {
                setState(() {
                  _selectedMethod = value ?? 'pay_on_delivery';
                });
              },
              title: const Text(
                'Paga al recibir',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                'El cliente pagará cuando reciba el pedido',
                style: TextStyle(color: Colors.grey.shade400),
              ),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              activeColor: const Color(0xFFF59E0B),
            ),
          ),
          const SizedBox(height: 28),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    foregroundColor: Colors.white,
                    side: BorderSide(color: Colors.grey.shade600),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Cancelar'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop({
                      'method': _selectedMethod,
                      'proceed': true,
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: _selectedMethod == 'cash'
                        ? const Color(0xFF22C55E)
                        : const Color(0xFFF59E0B),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    _selectedMethod == 'cash'
                        ? 'Confirmar y enviar'
                        : 'Enviar con pago pendiente',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
