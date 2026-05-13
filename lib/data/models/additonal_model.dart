import 'package:restaurante_app/core/value_objects/value_objects.dart';
export 'package:restaurante_app/core/value_objects/value_objects.dart';

class AdditionalModel {
  final String id;
  final String name;
  final MoneyAmount price;
  final bool disponible;

  AdditionalModel({
    required this.id,
    required this.name,
    required this.price,
    this.disponible = true,
  });

  // Convert Additional to Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'price': price.value,
      'disponible': disponible,
    };
  }

  // Create Additional from Map
  factory AdditionalModel.fromMap(Map<String, dynamic> map, String id) {
    return AdditionalModel(
      id: id,
      name: map['name'] ?? '',
      price: MoneyAmount((map['price'] ?? 0).toDouble()),
      disponible: map['disponible'] ?? true,
    );
  }

  // CopyWith method
  AdditionalModel copyWith({
    String? id,
    String? name,
    MoneyAmount? price,
    bool? disponible,
  }) {
    return AdditionalModel(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
      disponible: disponible ?? this.disponible,
    );
  }
}
