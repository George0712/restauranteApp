import 'package:restaurante_app/data/models/product_model.dart';
import 'package:restaurante_app/data/models/additonal_model.dart';
export 'package:restaurante_app/core/value_objects/value_objects.dart';

class ItemCarrito {
  final ProductModel producto;
  int cantidad;
  final List<String> modificacionesSeleccionadas;
  final MoneyAmount precioUnitario;
  final String? notas;
  final List<AdditionalModel>? adicionales;

  ItemCarrito({
    required this.producto,
    this.cantidad = 1,
    this.modificacionesSeleccionadas = const [],
    this.precioUnitario = const MoneyAmount(0.0),
    this.notas,
    this.adicionales,
  });

  MoneyAmount get subtotal {
    MoneyAmount precioBase = precioUnitario * cantidad;
    double precioAdicionalesRaw = 0.0;
    
    if (adicionales != null) {
      precioAdicionalesRaw = adicionales!.fold(0.0, (sum, adicional) => sum + adicional.price.value) * cantidad;
    }
    
    return precioBase + MoneyAmount(precioAdicionalesRaw);
  }
}
