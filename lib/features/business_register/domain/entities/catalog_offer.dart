import 'package:equatable/equatable.dart';

import 'catalog_item_draft.dart';
import 'promotion_draft.dart';

enum CatalogOfferStatus { active, scheduled, expired, paused }

/// One item inside a stored combo.
class OfferComboItem extends Equatable {
  const OfferComboItem({required this.itemId, required this.quantity});

  final String itemId;
  final int quantity;

  @override
  List<Object?> get props => [itemId, quantity];
}

/// A stored offer (flash, discount, quantity or combo) of the business.
class CatalogOffer extends Equatable {
  const CatalogOffer({
    required this.id,
    required this.itemId,
    required this.itemName,
    required this.normalPrice,
    required this.flashPrice,
    required this.schedule,
    required this.isActive,
    this.imageUrl,
    this.imagePath,
    this.promoType = PromotionType.flash,
    this.discountMode = DiscountMode.fixedAmount,
    this.discountValue = 0,
    this.buyQuantity,
    this.payQuantity,
    this.comboPrice,
    this.comboItems = const [],
  });

  final String id;

  /// Null for combos and legacy business-wide offers.
  final String? itemId;
  final String itemName;
  final double normalPrice;
  final double flashPrice;

  /// Validity window and daily hours; [FlashOffer.price] equals [flashPrice].
  final FlashOffer schedule;
  final bool isActive;
  final String? imageUrl;

  /// Bucket path behind [imageUrl] (null for external URLs).
  final String? imagePath;

  final PromotionType promoType;

  /// Raw `discount_type` / `discount_value` of the row.
  final DiscountMode discountMode;
  final double discountValue;

  /// Quantity promotions: "lleva [buyQuantity] y paga [payQuantity]".
  final int? buyQuantity;
  final int? payQuantity;

  /// Combos: special price and the items they bundle.
  final double? comboPrice;
  final List<OfferComboItem> comboItems;

  DateTime get startsAt => _at(
    schedule.startDate,
    schedule.startTime.hour,
    schedule.startTime.minute,
  );

  DateTime get endsAt =>
      _at(schedule.endDate, schedule.endTime.hour, schedule.endTime.minute);

  CatalogOfferStatus statusAt(DateTime now) {
    if (!isActive) return CatalogOfferStatus.paused;
    if (endsAt.isBefore(now)) return CatalogOfferStatus.expired;
    if (startsAt.isAfter(now)) return CatalogOfferStatus.scheduled;
    return CatalogOfferStatus.active;
  }

  static DateTime _at(DateTime day, int hour, int minute) =>
      DateTime(day.year, day.month, day.day, hour, minute);

  @override
  List<Object?> get props => [
    id,
    itemId,
    itemName,
    normalPrice,
    flashPrice,
    schedule,
    isActive,
    imageUrl,
    imagePath,
    promoType,
    discountMode,
    discountValue,
    buyQuantity,
    payQuantity,
    comboPrice,
    comboItems,
  ];
}
