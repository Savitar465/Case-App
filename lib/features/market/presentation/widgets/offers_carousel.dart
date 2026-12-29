import 'package:flutter/material.dart';
import 'package:market_app/core/theme/app_colors.dart';
import 'package:market_app/features/market/presentation/widgets/business_cards.dart';
import 'package:market_app/features/offers/domain/entities/offer_detail.dart';
import 'package:market_app/features/offers/presentation/widgets/offer_card.dart';

import '../../../../core/theme/app_palette.dart';

/// "Ofertas cerca de ti" banner carousel with page dots.
class OffersCarousel extends StatefulWidget {
  const OffersCarousel({super.key, required this.offers});

  final List<OfferDetail> offers;

  @override
  State<OffersCarousel> createState() => _OffersCarouselState();
}

class _OffersCarouselState extends State<OffersCarousel> {
  final _controller = PageController(viewportFraction: 0.47);
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final offers = widget.offers;
    final now = DateTime.now();
    return Column(
      children: [
        SizedBox(
          height: OfferCard.height,
          child: PageView.builder(
            controller: _controller,
            padEnds: false,
            itemCount: offers.length,
            onPageChanged: (page) => setState(() => _page = page),
            itemBuilder: (context, index) => Padding(
              padding: EdgeInsets.only(left: index == 0 ? 16 : 6, right: 6),
              child: OfferCard(
                offer: offers[index],
                now: now,
                onTap: () =>
                    openBusinessProfile(context, offers[index].businessId),
              ),
            ),
          ),
        ),
        if (offers.length > 1) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < offers.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == _page ? 18 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: i == _page
                        ? AppColors.purple
                        : context.palette.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
