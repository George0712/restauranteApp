import 'package:equatable/equatable.dart';

abstract class ValueObject<T> extends Equatable {
  final T value;
  const ValueObject(this.value);

  @override
  List<Object?> get props => [value];

  @override
  String toString() => value.toString();
}

class OrderId extends ValueObject<String> {
  const OrderId(super.value);

  bool get isValid => value.isNotEmpty;
  String get short => value.length > 8 ? value.substring(0, 8).toUpperCase() : value.toUpperCase();
}

class TableId extends ValueObject<int?> {
  const TableId(super.value);

  bool get hasTable => value != null && value! > 0;
  String get display => hasTable ? 'Mesa $value' : 'Sin mesa';
}

class MoneyAmount extends ValueObject<double> {
  const MoneyAmount(super.value);

  MoneyAmount operator +(MoneyAmount other) => MoneyAmount(value + other.value);
  MoneyAmount operator -(MoneyAmount other) => MoneyAmount((value - other.value).clamp(0.0, double.infinity));
  MoneyAmount operator *(num factor) => MoneyAmount(value * factor);
  
  bool get isZero => value == 0;
  bool get isPositive => value > 0;
}
