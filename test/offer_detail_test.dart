import 'package:flutter_test/flutter_test.dart';
import 'package:market_app/features/offers/data/models/offer_detail_model.dart';
import 'package:market_app/features/offers/domain/entities/discount_type.dart';
import 'package:market_app/features/offers/domain/entities/offer_detail.dart';
import 'package:market_app/features/offers/presentation/bloc/offers_feed_cubit.dart';
import 'package:market_app/features/offers/presentation/widgets/offer_card.dart';

OfferDetail _offer({
  DateTime? start,
  required DateTime end,
  int? from,
  int? to,
  List<int> days = const [],
}) => OfferDetail(
  id: 'o',
  businessId: 'b',
  businessName: 'Negocio',
  title: 'Oferta',
  discountType: DiscountType.percentage,
  discountValue: 20,
  startDate: start,
  endDate: end,
  dailyStartMinute: from,
  dailyEndMinute: to,
  repeatWeekdays: days,
);

void main() {
  group('regular offer', () {
    final offer = _offer(
      start: DateTime(2026, 12, 13, 8),
      end: DateTime(2026, 12, 20, 21),
    );

    test('created the night before is visible but not yet available', () {
      final now = DateTime(2026, 12, 12, 23);
      expect(offer.isVisibleAt(now), isTrue);
      expect(offer.isAvailableAt(now), isFalse);
      expect(offer.startsAt(now), DateTime(2026, 12, 13, 8));
      expect(OfferFormat.shortValidity(offer, now), 'Desde 13/12 08:00');
    });

    test('is available until it ends, then hidden', () {
      final open = DateTime(2026, 12, 13, 8);
      expect(offer.isAvailableAt(open), isTrue);
      expect(offer.startsAt(open), isNull);
      expect(OfferFormat.shortValidity(offer, open), 'Hasta 20/12');
      expect(
        OfferFormat.shortValidity(offer, DateTime(2026, 12, 20, 9)),
        'Hasta las 21:00',
      );
      expect(offer.isVisibleAt(DateTime(2026, 12, 20, 21)), isFalse);
    });

    test('not-yet-started offers are not "ending soon"', () {
      final state = OffersFeedState(
        offers: [
          _offer(
            start: DateTime(2026, 12, 13, 8),
            end: DateTime(2026, 12, 13, 21),
          ),
        ],
      );
      final now = DateTime(2026, 12, 12, 23);
      expect(state.section(OffersSection.endingSoon, now), isEmpty);
      expect(state.section(OffersSection.all, now), hasLength(1));
    });
  });

  test('open offers come before the ones that open later', () {
    final now = DateTime(2026, 12, 13, 12);
    final later = _offer(
      start: DateTime(2026, 12, 14, 8),
      end: DateTime(2026, 12, 15),
    );
    final open = _offer(end: DateTime(2026, 12, 20));
    final state = OffersFeedState(offers: [later, open]);
    expect(state.visibleOffers(now), [open, later]);
  });

  group('flash offer', () {
    test('after today\'s window points to the next allowed day', () {
      // 2026-12-14 is a Monday.
      final offer = _offer(
        start: DateTime(2026, 12, 14, 8),
        end: DateTime(2026, 12, 31, 21),
        from: 8 * 60,
        to: 21 * 60,
        days: const [DateTime.monday, DateTime.friday],
      );
      final now = DateTime(2026, 12, 14, 22);
      expect(offer.isAvailableAt(DateTime(2026, 12, 14, 12)), isTrue);
      expect(offer.isAvailableAt(now), isFalse);
      expect(offer.startsAt(now), DateTime(2026, 12, 18, 8));
      expect(offer.endsAt(now), DateTime(2026, 12, 18, 21));
    });

    test('is hidden when no window is left before the end date', () {
      final offer = _offer(
        start: DateTime(2026, 12, 14, 8),
        end: DateTime(2026, 12, 17, 21),
        from: 8 * 60,
        to: 21 * 60,
        days: const [DateTime.monday],
      );
      expect(offer.isVisibleAt(DateTime(2026, 12, 15, 9)), isFalse);
    });

    test('window past midnight stays open the next morning', () {
      final offer = _offer(
        end: DateTime(2026, 12, 31),
        from: 20 * 60,
        to: 2 * 60,
      );
      expect(offer.isAvailableAt(DateTime(2026, 12, 14, 1)), isTrue);
      expect(offer.isAvailableAt(DateTime(2026, 12, 14, 3)), isFalse);
    });
  });

  test('combo shows its price, not the savings, and falls back to photos', () {
    final row = <String, dynamic>{
      'id': 'o',
      'business_id': 'b',
      'title': 'Combo',
      'discount_type': 'fixed_amount',
      'discount_value': 15,
      'combo_price': 25,
      'promo_type': 'combo',
      'end_date': '2026-12-18T21:00:00',
      'image_url': null,
      'items': {
        'item_images': [
          {'url': 'second.png', 'display_order': 1},
          {'url': 'first.png', 'display_order': 0},
        ],
      },
    };
    final offer = OfferDetailModel.fromRemote(row);
    expect(offer.isCombo, isTrue);
    expect(offer.finalPrice, 25);
    expect(offer.originalPrice, 40);
    expect(OfferDetailModel.readImagePath(row), 'first.png');
  });
}
