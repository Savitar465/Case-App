import 'package:equatable/equatable.dart';

class Plan extends Equatable {
  const Plan({
    required this.id,
    required this.name,
    required this.price,
    this.isActive = true,
    this.maxItems,
  });

  static const int defaultFreeMaxItems = 10;

  final String id;
  final String name;
  final double price;
  final bool isActive;
  final int? maxItems;

  /// Maximum number of products or services allowed by this plan.
  int get effectiveMaxItems {
    if (maxItems != null) return maxItems!;
    final lower = name.toLowerCase();
    if (lower.contains('premium') || lower.contains('anual')) return 40;
    if (lower.contains('pro') ||
        lower.contains('trimestral') ||
        lower.contains('mensual')) {
      return 30;
    }
    return defaultFreeMaxItems;
  }

  Plan copyWith({
    String? id,
    String? name,
    double? price,
    bool? isActive,
    int? maxItems,
  }) {
    return Plan(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
      isActive: isActive ?? this.isActive,
      maxItems: maxItems ?? this.maxItems,
    );
  }

  @override
  List<Object?> get props => [id, name, price, isActive, maxItems];
}
