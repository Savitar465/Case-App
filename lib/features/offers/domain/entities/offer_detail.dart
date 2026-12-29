import 'dart:math' as math;

import 'package:equatable/equatable.dart';

import 'discount_type.dart';

/// An active offer with the business and item data the "Ofertas" tab shows:
/// prices, stock, category, location and WhatsApp contact.
class OfferDetail extends Equatable {
  const OfferDetail({
    required this.id,
    required this.businessId,
    required this.businessName,
    required this.title,
    required this.discountType,
    required this.discountValue,
    required this.endDate,
    this.startDate,
    this.description = '',
    this.imageUrl,
    this.categoryName,
    this.categoryIcon,
    this.businessWhatsapp,
    this.businessLatitude,
    this.businessLongitude,
    this.originalPrice,
    this.currency = 'Bs',
    this.stock,
    this.dailyStartMinute,
    this.dailyEndMinute,
    this.repeatWeekdays = const [],
    this.buyQuantity,
    this.payQuantity,
    this.isCombo = false,
  });

  final String id;
  final String businessId;
  final String businessName;
  final String title;
  final String description;
  final DiscountType discountType;
  final double discountValue;

  /// First moment the offer is valid (local time).
  final DateTime? startDate;

  /// Last moment the offer is valid (local time).
  final DateTime endDate;
  final String? imageUrl;
  final String? categoryName;

  /// Material icon code point as stored in `categories.icon` (`0xe532`).
  final String? categoryIcon;
  final String? businessWhatsapp;
  final double? businessLatitude;
  final double? businessLongitude;

  /// Price of the linked item before the discount, when there is one.
  final double? originalPrice;
  final String currency;

  /// Units left of the linked item; `null` when the business doesn't track it.
  final int? stock;

  /// Daily window of flash offers, in minutes since midnight.
  final int? dailyStartMinute;
  final int? dailyEndMinute;

  /// `DateTime.weekday` values the flash window repeats on (empty = every day).
  final List<int> repeatWeekdays;

  /// "Lleva [buyQuantity] y paga [payQuantity]" promotions; null otherwise.
  final int? buyQuantity;
  final int? payQuantity;

  /// Several items sold together at one price.
  final bool isCombo;

  bool get isFlash => dailyEndMinute != null;

  bool get isQuantityPromo => buyQuantity != null && payQuantity != null;

  /// "3x1" for quantity promotions.
  String? get quantityLabel =>
      isQuantityPromo ? '${buyQuantity}x$payQuantity' : null;

  /// Price after the discount, when the offer is linked to a priced item.
  /// Null for quantity promotions: the unit price itself doesn't change.
  double? get finalPrice {
    final price = originalPrice;
    if (price == null || isQuantityPromo) return null;
    final result = switch (discountType) {
      DiscountType.percentage => price * (1 - discountValue / 100),
      DiscountType.fixedAmount => price - discountValue,
      DiscountType.unknown => price,
    };
    return math.max(0, result);
  }

  /// Discount as a whole percentage for the "-20%" badge, if computable.
  int? get discountPercent {
    if (discountType == DiscountType.percentage) return discountValue.round();
    final price = originalPrice;
    if (discountType == DiscountType.fixedAmount &&
        price != null &&
        price > 0) {
      return (discountValue / price * 100).round();
    }
    return null;
  }

  /// The period in which the offer can be taken that is open at [now], or the
  /// next one if none is. Null once the offer is over for good.
  ///
  /// Regular offers have a single period; flash offers have one per allowed
  /// day, between their daily start and end times.
  ({DateTime start, DateTime end})? _windowAt(DateTime now) {
    if (!now.isBefore(endDate)) return null;
    final first = startDate;
    final endMinute = dailyEndMinute;
    if (endMinute == null) return (start: first ?? now, end: endDate);

    final startMinute = dailyStartMinute ?? 0;
    // A window such as 20:00-02:00 closes on the following day.
    final closeMinute = endMinute > startMinute
        ? endMinute
        : endMinute + Duration.minutesPerDay;
    final base = first != null && first.isAfter(now) ? first : now;
    // From the day before (its window may still be open) to a week ahead,
    // which covers every weekday the offer can repeat on.
    for (var offset = -1; offset <= 7; offset++) {
      final day = DateTime(base.year, base.month, base.day + offset);
      if (repeatWeekdays.isNotEmpty && !repeatWeekdays.contains(day.weekday)) {
        continue;
      }
      var start = DateTime(day.year, day.month, day.day, 0, startMinute);
      var end = DateTime(day.year, day.month, day.day, 0, closeMinute);
      if (first != null && start.isBefore(first)) start = first;
      if (end.isAfter(endDate)) end = endDate;
      if (start.isBefore(end) && now.isBefore(end)) {
        return (start: start, end: end);
      }
    }
    return null;
  }

  /// Whether customers should see the offer at [now]: it can be taken right
  /// away or will be later on.
  bool isVisibleAt(DateTime now) => _windowAt(now) != null;

  /// Whether the offer can be taken at [now].
  bool isAvailableAt(DateTime now) {
    final window = _windowAt(now);
    return window != null && !window.start.isAfter(now);
  }

  /// When the offer opens, or null if it is already open (or over).
  DateTime? startsAt(DateTime now) {
    final start = _windowAt(now)?.start;
    return start != null && start.isAfter(now) ? start : null;
  }

  /// When the current (or next) period of the offer ends.
  DateTime endsAt(DateTime now) => _windowAt(now)?.end ?? endDate;

  /// Great-circle distance to the business, or `null` without coordinates.
  double? distanceMetersTo(double latitude, double longitude) {
    final lat = businessLatitude;
    final lng = businessLongitude;
    if (lat == null || lng == null) return null;
    const earthRadius = 6371000.0;
    double rad(double deg) => deg * math.pi / 180;
    final dLat = rad(latitude - lat);
    final dLng = rad(longitude - lng);
    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(lat)) *
            math.cos(rad(latitude)) *
            math.pow(math.sin(dLng / 2), 2);
    return earthRadius * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  @override
  List<Object?> get props => [
    id,
    businessId,
    businessName,
    title,
    description,
    discountType,
    discountValue,
    startDate,
    endDate,
    imageUrl,
    categoryName,
    categoryIcon,
    businessWhatsapp,
    businessLatitude,
    businessLongitude,
    originalPrice,
    currency,
    stock,
    dailyStartMinute,
    dailyEndMinute,
    repeatWeekdays,
    buyQuantity,
    payQuantity,
    isCombo,
  ];
}
