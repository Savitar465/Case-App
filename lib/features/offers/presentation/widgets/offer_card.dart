import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../favorites/domain/entities/favorite_kind.dart';
import '../../../favorites/presentation/widgets/favorite_button.dart';
import '../../domain/entities/discount_type.dart';
import '../../domain/entities/offer_detail.dart';

/// Text and icon formatting shared by the offer card and the detail sheet.
abstract final class OfferFormat {
  /// "2 h 18 min", "45 min", "3 d 4 h".
  static String countdown(Duration left) {
    if (left.isNegative) return 'Finalizada';
    final days = left.inDays;
    final hours = left.inHours % 24;
    final minutes = left.inMinutes % 60;
    if (days > 0) return '$days d $hours h';
    if (left.inHours > 0) return '${left.inHours} h $minutes min';
    return '${minutes < 1 ? 1 : minutes} min';
  }

  /// "Bs 40", "Bs 12.50".
  static String price(double value, String currency) {
    final text = value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(2);
    return '$currency $text';
  }

  static String distance(double meters) => meters < 1000
      ? '${(meters / 10).round() * 10} m'
      : '${(meters / 1000).toStringAsFixed(1)} km';

  /// Badge text: "-20%", or the amount off when no percentage is computable.
  static String badge(OfferDetail offer) {
    final quantity = offer.quantityLabel;
    if (quantity != null) return quantity;
    final percent = offer.discountPercent;
    if (percent != null && percent > 0) return '-$percent%';
    if (offer.discountType == DiscountType.fixedAmount) {
      return '-${price(offer.discountValue, offer.currency)}';
    }
    return 'Oferta';
  }

  /// Type badge of the offer card: "20% DTO.", "2x1", "Combo".
  static String typeLabel(OfferDetail offer) {
    if (offer.isCombo) return 'Combo';
    final percent = offer.discountPercent;
    if (!offer.isQuantityPromo && percent != null && percent > 0) {
      return '$percent% DTO.';
    }
    return badge(offer);
  }

  static String _ddmm(DateTime t) => '${t.day}/${t.month}';

  /// "Hasta 20/12", "Hasta las 21:00" on the last day, or
  /// "Desde 13/12 08:00" when the offer hasn't opened yet.
  static String shortValidity(OfferDetail offer, DateTime now) {
    final start = offer.startsAt(now);
    if (start != null) return 'Desde ${_ddmm(start)} ${_hhmm(start)}';
    final end = offer.endsAt(now);
    return DateUtils.isSameDay(end, now)
        ? 'Hasta las ${_hhmm(end)}'
        : 'Hasta ${_ddmm(end)}';
  }

  static const _months = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];

  static String _hhmm(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  /// "Válido hoy hasta las 23:00", "Válido hasta mañana 18:00",
  /// "Válido hasta el 3 nov".
  static String validity(OfferDetail offer, DateTime now) {
    final start = offer.startsAt(now);
    if (start != null) {
      return 'Válido desde el ${start.day} ${_months[start.month - 1]} '
          '${_hhmm(start)}';
    }
    final end = offer.endsAt(now);
    final today = DateTime(now.year, now.month, now.day);
    final endDay = DateTime(end.year, end.month, end.day);
    final days = endDay.difference(today).inDays;
    if (days <= 0) return 'Válido hoy hasta las ${_hhmm(end)}';
    if (days == 1) return 'Válido hasta mañana ${_hhmm(end)}';
    return 'Válido hasta el ${end.day} ${_months[end.month - 1]}';
  }

  /// Category icon from its stored Material code point (`0xe532`).
  static IconData categoryIcon(String? iconHex) {
    if (iconHex == null || iconHex.isEmpty) return Icons.storefront;
    final clean = iconHex.startsWith('0x') ? iconHex.substring(2) : iconHex;
    final codePoint = int.tryParse(clean, radix: 16);
    if (codePoint == null) return Icons.storefront;
    // Code point comes from the database, so it can't be const.
    // ignore: non_const_argument_for_const_parameter
    return IconData(codePoint, fontFamily: 'MaterialIcons');
  }
}

/// Pink "-20%" pill drawn over offer photos.
class OfferDiscountBadge extends StatelessWidget {
  const OfferDiscountBadge({
    super.key,
    required this.offer,
    this.fontSize = 13,
  });

  final OfferDetail offer;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.offerPink,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        OfferFormat.badge(offer),
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: fontSize,
        ),
      ),
    );
  }
}

/// Clock + remaining time chip.
class OfferCountdownChip extends StatelessWidget {
  const OfferCountdownChip({
    super.key,
    required this.left,
    this.urgent = false,
  });

  final Duration left;

  /// Solid red variant used in the detail sheet.
  final bool urgent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: urgent
            ? AppColors.offerRed
            : Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            urgent ? Icons.timer_outlined : Icons.schedule,
            size: 13,
            color: Colors.white,
          ),
          const SizedBox(width: 4),
          Text(
            OfferFormat.countdown(left),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

/// Offer photo, or a purple background while loading or when missing.
class OfferImage extends StatelessWidget {
  const OfferImage({super.key, required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    const placeholder = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.purple, AppColors.purpleDeep],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.local_offer_outlined,
          size: 36,
          color: Colors.white38,
        ),
      ),
    );
    if (url == null) return placeholder;
    return Image.network(
      url!,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, progress) =>
          progress == null ? child : placeholder,
      errorBuilder: (_, _, _) => placeholder,
    );
  }
}

/// Strike-through original price followed by the discounted price, or the
/// discount itself when the offer isn't linked to a priced item.
class OfferPriceRow extends StatelessWidget {
  const OfferPriceRow({
    super.key,
    required this.offer,
    this.large = false,
    this.finalFirst = false,
  });

  final OfferDetail offer;
  final bool large;

  /// Detail sheet order: "Bs 40  Bs 50" instead of "Bs 50  Bs 40".
  final bool finalFirst;

  @override
  Widget build(BuildContext context) {
    final original = offer.originalPrice;
    final finalPrice = offer.finalPrice;
    final mainStyle = TextStyle(
      color: AppColors.purple,
      fontWeight: FontWeight.w900,
      fontSize: large ? 30 : 20,
      height: 1.1,
    );
    if (original == null || finalPrice == null) {
      return Text(
        _discountText,
        style: mainStyle.copyWith(fontSize: large ? 24 : 17),
      );
    }
    final struck = Text(
      OfferFormat.price(original, offer.currency),
      style: TextStyle(
        color: context.palette.textMuted,
        fontSize: large ? 18 : 13,
        fontWeight: FontWeight.w600,
        decoration: TextDecoration.lineThrough,
        decorationColor: context.palette.textMuted,
      ),
    );
    final main = Text(
      OfferFormat.price(finalPrice, offer.currency),
      style: mainStyle,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: finalFirst
          ? [main, const SizedBox(width: 8), struck]
          : [struck, const SizedBox(width: 8), Flexible(child: main)],
    );
  }

  String get _discountText {
    if (offer.isQuantityPromo) {
      return 'Lleva ${offer.buyQuantity} y paga ${offer.payQuantity}';
    }
    final percent = offer.discountPercent;
    if (percent != null && percent > 0) return '$percent% de descuento';
    return '${OfferFormat.price(offer.discountValue, offer.currency)} de descuento';
  }
}

/// Offer card used by the home, the "Ofertas" tab and the business profile:
/// full-bleed photo with the offer's type, price, name, business and dates.
class OfferCard extends StatelessWidget {
  const OfferCard({
    super.key,
    required this.offer,
    required this.now,
    required this.onTap,
    this.showBusiness = true,
  });

  static const double width = 168;
  static const double height = 184;

  static const gridDelegate = SliverGridDelegateWithMaxCrossAxisExtent(
    maxCrossAxisExtent: 240,
    mainAxisExtent: height,
    crossAxisSpacing: 12,
    mainAxisSpacing: 12,
  );

  final OfferDetail offer;
  final DateTime now;
  final VoidCallback onTap;

  /// Hidden on the business's own profile, where it would be redundant.
  final bool showBusiness;

  @override
  Widget build(BuildContext context) {
    return Material(
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          OfferImage(url: offer.imageUrl),
          // Keeps the white text readable over any photo.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x33000000),
                  Color(0x00000000),
                  Color(0xD9000000),
                ],
                stops: [0, 0.3, 0.8],
              ),
            ),
          ),
          Positioned(
            left: 10,
            right: 10,
            bottom: 10,
            child: _OfferSummary(
              offer: offer,
              now: now,
              showBusiness: showBusiness,
            ),
          ),
          // Above the texts for the ripple, below the heart for its taps.
          Material(
            type: MaterialType.transparency,
            child: InkWell(onTap: onTap),
          ),
          Positioned(
            left: 8,
            top: 8,
            right: 44,
            child: Align(
              alignment: Alignment.topLeft,
              child: _OfferTypeBadge(offer: offer),
            ),
          ),
          Positioned(
            right: 4,
            top: 4,
            child: FavoriteButton(
              kind: FavoriteKind.offer,
              targetId: offer.id,
              size: 22,
              onSurface: false,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _OfferTypeBadge extends StatelessWidget {
  const _OfferTypeBadge({required this.offer});

  final OfferDetail offer;

  @override
  Widget build(BuildContext context) {
    final icon = offer.isQuantityPromo || offer.isCombo
        ? Icons.card_giftcard
        : offer.isFlash
        ? Icons.bolt
        : Icons.local_offer;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.purpleDeep,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Colors.white),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              OfferFormat.typeLabel(offer),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OfferSummary extends StatelessWidget {
  const _OfferSummary({
    required this.offer,
    required this.now,
    required this.showBusiness,
  });

  final OfferDetail offer;
  final DateTime now;
  final bool showBusiness;

  static const _small = TextStyle(color: Colors.white, fontSize: 11);

  @override
  Widget build(BuildContext context) {
    final finalPrice = offer.finalPrice;
    final original = offer.originalPrice;
    final business = Row(
      children: [
        CircleAvatar(
          radius: 9,
          backgroundColor: AppColors.purpleDeep,
          child: Icon(
            OfferFormat.categoryIcon(offer.categoryIcon),
            size: 11,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            offer.businessName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _small,
          ),
        ),
      ],
    );
    // Shrinks rather than overflows with large system text sizes.
    final dates = FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.schedule, size: 12, color: Colors.white),
          const SizedBox(width: 3),
          Text(OfferFormat.shortValidity(offer, now), style: _small),
        ],
      ),
    );
    // "Desde 13/12 08:00" is too long to share a line with the name.
    final stacked = offer.startsAt(now) != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                offer.quantityLabel ??
                    (finalPrice == null
                        ? OfferFormat.badge(offer)
                        : OfferFormat.price(finalPrice, offer.currency)),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  height: 1.1,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (finalPrice != null &&
                  original != null &&
                  original > finalPrice) ...[
                const SizedBox(width: 6),
                Text(
                  OfferFormat.price(original, offer.currency),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    decoration: TextDecoration.lineThrough,
                    decorationColor: Colors.white70,
                  ),
                ),
              ],
            ],
          ),
        ),
        Text(
          offer.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 5),
        if (!showBusiness)
          dates
        else if (stacked) ...[
          business,
          const SizedBox(height: 3),
          dates,
        ] else
          Row(
            children: [
              Expanded(child: business),
              const SizedBox(width: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 92),
                child: dates,
              ),
            ],
          ),
      ],
    );
  }
}
