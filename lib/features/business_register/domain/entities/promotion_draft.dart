import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart' show TimeOfDay;

import 'catalog_item.dart';

/// Kind of promotion the owner creates from "Crear oferta".
enum PromotionType { flash, discount, quantity, combo }

extension PromotionTypeX on PromotionType {
  /// Value of `offers.promo_type`.
  String get remoteName => name;

  String get title => switch (this) {
    PromotionType.flash => 'Oferta flash',
    PromotionType.discount => 'Descuento',
    PromotionType.quantity => 'Promoción por cantidad',
    PromotionType.combo => 'Combo',
  };

  /// "¡Combo creado exitosamente!" and friends.
  String get createdMessage => switch (this) {
    PromotionType.flash => '¡Oferta flash creada exitosamente!',
    PromotionType.discount => '¡Descuento creado exitosamente!',
    PromotionType.quantity => '¡Promoción creada exitosamente!',
    PromotionType.combo => '¡Combo creado exitosamente!',
  };

  static PromotionType fromRemote(String? value) =>
      PromotionType.values.firstWhere(
        (type) => type.name == value,
        orElse: () => PromotionType.flash,
      );
}

/// How a [PromotionType.discount] is expressed.
enum DiscountMode { percentage, fixedAmount }

/// Validity of a promotion: dates, hours and (flash only) repeat weekdays.
class OfferWindow extends Equatable {
  const OfferWindow({
    required this.startDate,
    required this.endDate,
    required this.startTime,
    required this.endTime,
    this.repeatWeekdays = const {},
  });

  final DateTime startDate;
  final DateTime endDate;
  final TimeOfDay startTime;
  final TimeOfDay endTime;

  /// Weekdays a flash offer repeats on ([DateTime.monday]..[DateTime.sunday]).
  final Set<int> repeatWeekdays;

  DateTime get startsAt => DateTime(
    startDate.year,
    startDate.month,
    startDate.day,
    startTime.hour,
    startTime.minute,
  );

  DateTime get endsAt => DateTime(
    endDate.year,
    endDate.month,
    endDate.day,
    endTime.hour,
    endTime.minute,
  );

  @override
  List<Object?> get props => [
    startDate,
    endDate,
    startTime,
    endTime,
    repeatWeekdays,
  ];
}

/// One selected item of a promotion.
class PromotionLine extends Equatable {
  const PromotionLine({required this.item, this.offerPrice, this.quantity = 1});

  final CatalogItem item;

  /// Flash only: the special price of [item].
  final double? offerPrice;

  /// Combo only: units of [item] included.
  final int quantity;

  @override
  List<Object?> get props => [item, offerPrice, quantity];
}

/// Everything the owner configured in the create/edit promotion flow.
///
/// Flash, discount and quantity promotions become one offer per line; a
/// combo is a single offer grouping all lines.
class PromotionDraft extends Equatable {
  const PromotionDraft({
    required this.type,
    required this.window,
    required this.lines,
    this.discountMode = DiscountMode.percentage,
    this.discountValue = 0,
    this.buyQuantity = 2,
    this.payQuantity = 1,
    this.comboPrice = 0,
    this.comboTitle = '',
    this.imagePath,
    this.existingImagePath,
  });

  final PromotionType type;
  final OfferWindow window;
  final List<PromotionLine> lines;

  /// Discount only.
  final DiscountMode discountMode;
  final double discountValue;

  /// Quantity only: "lleva [buyQuantity] y paga [payQuantity]".
  final int buyQuantity;
  final int payQuantity;

  /// Combo only.
  final double comboPrice;
  final String comboTitle;

  /// Combo only: local path of a newly picked photo.
  final String? imagePath;

  /// Combo edit: bucket path of the stored photo to keep (null = none).
  final String? existingImagePath;

  /// Regular price of all combo lines together.
  double get comboRegularPrice =>
      lines.fold(0, (sum, line) => sum + line.item.price * line.quantity);

  /// Price of [item] after this draft's discount.
  double discountedPrice(CatalogItem item) {
    final price = switch (discountMode) {
      DiscountMode.percentage => item.price * (1 - discountValue / 100),
      DiscountMode.fixedAmount => item.price - discountValue,
    };
    return price < 0 ? 0 : price;
  }

  @override
  List<Object?> get props => [
    type,
    window,
    lines,
    discountMode,
    discountValue,
    buyQuantity,
    payQuantity,
    comboPrice,
    comboTitle,
    imagePath,
    existingImagePath,
  ];
}
