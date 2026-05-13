import 'package:restaurante_app/data/models/product_model.dart';
export 'package:restaurante_app/core/value_objects/value_objects.dart';

class ComboModel {
  final String id;
  final String name;
  final MoneyAmount price;
  final int timePreparation;
  final List<ProductModel> products;
  final String? photo;  
  final bool? disponible;

  ComboModel({
    required this.id,
    required this.name,
    required this.price,
    this.photo,
    this.timePreparation = 0,
    this.products = const [],
    this.disponible = true,
  });

  // Convert ComboModel to Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'price': price.value,
      'photo': photo,
      'timePreparation': timePreparation,
      'products': products.map((product) => product.toMap()).toList(),  
      'disponible': disponible,
    };
  }

  // Create ComboModel from Map
  factory ComboModel.fromMap(Map<String, dynamic> map, String id) {
    return ComboModel(
      id: id,
      name: map['name'] ?? '',
      price: MoneyAmount((map['price'] ?? 0).toDouble()),
      photo: map['photo'],
      timePreparation: map['timePreparation'] ?? 0,
      products: (map['products'] as List?)
              ?.map((p) => ProductModel.fromMap(p, p['id'] ?? ''))
              .toList() ??
          [],
      disponible: map['disponible'] ?? true,
    );
  }

  // CopyWith method
  ComboModel copyWith({
    String? id,
    String? name,
    MoneyAmount? price,
    String? photo,
    int? timePreparation,
    List<ProductModel>? products,
    bool? disponible,
  }) {
    return ComboModel(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
      photo: photo ?? this.photo,
      timePreparation: timePreparation ?? this.timePreparation,
      products: products ?? this.products,
      disponible: disponible ?? this.disponible,
    );
  }
}
