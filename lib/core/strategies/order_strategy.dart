import 'package:flutter/material.dart';

abstract class OrderStrategy {
  String get name;
  IconData get icon;
  Color get color;
  bool get requiresPaymentBeforeKitchen;
  String get confirmationMessage;

  void onConfirm();
}

class MesaStrategy implements OrderStrategy {
  @override
  String get name => 'Mesa';
  @override
  IconData get icon => Icons.table_restaurant;
  @override
  Color get color => const Color(0xFF38BDF8);
  @override
  bool get requiresPaymentBeforeKitchen => false;
  @override
  String get confirmationMessage => 'El pedido se enviará a cocina.';
  
  @override
  void onConfirm() {
    // Lógica específica para mesa
  }
}

class TakeawayStrategy implements OrderStrategy {
  @override
  String get name => 'Para llevar';
  @override
  IconData get icon => Icons.shopping_bag_outlined;
  @override
  Color get color => const Color(0xFF22C55E);
  @override
  bool get requiresPaymentBeforeKitchen => true;
  @override
  String get confirmationMessage => 'El pedido se cobrará y enviará a cocina.';

  @override
  void onConfirm() {
    // Lógica específica para para llevar
  }
}

class DeliveryStrategy implements OrderStrategy {
  @override
  String get name => 'Domicilio';
  @override
  IconData get icon => Icons.delivery_dining;
  @override
  Color get color => const Color(0xFF3B82F6);
  @override
  bool get requiresPaymentBeforeKitchen => true;
  @override
  String get confirmationMessage => 'Confirma el método de pago para enviar el domicilio.';

  @override
  void onConfirm() {
    // Lógica específica para domicilio
  }
}

class OrderStrategyFactory {
  static OrderStrategy getStrategy(String mode) {
    switch (mode.toLowerCase()) {
      case 'para_llevar':
      case 'parallevar':
        return TakeawayStrategy();
      case 'domicilio':
        return DeliveryStrategy();
      default:
        return MesaStrategy();
    }
  }
}
