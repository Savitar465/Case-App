import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/offer_detail.dart';
import '../../domain/repositories/offer_repository.dart';
import '../bloc/offer_list_cubit.dart';
import 'offer_card.dart';
import 'offer_detail_sheet.dart';

/// Every visible offer of one business as a two-column grid ("Ver todas").
class BusinessOffersGrid extends StatelessWidget {
  const BusinessOffersGrid({super.key, required this.businessId});

  final String businessId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<OfferListCubit>(
      create: (context) => OfferListCubit(
        repository: context.read<OfferRepository>(),
        businessId: businessId,
      )..initialize(),
      child: BlocBuilder<OfferListCubit, OfferListState>(
        builder: (context, state) {
          final offers = state.visibleOffers;
          if (state.isLoading && offers.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (offers.isEmpty) {
            return Center(
              child: Text(state.error ?? 'No hay ofertas para mostrar'),
            );
          }
          final now = DateTime.now();
          return GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: OfferCard.gridDelegate,
            itemCount: offers.length,
            itemBuilder: (context, index) => OfferCard(
              offer: offers[index],
              now: now,
              showBusiness: false,
              onTap: () => showOfferDetailSheet(context, offers[index]),
            ),
          );
        },
      ),
    );
  }
}

/// Horizontal carousel of one business's offers, for its public profile.
class BusinessOffersCarousel extends StatelessWidget {
  const BusinessOffersCarousel({super.key, required this.offers});

  final List<OfferDetail> offers;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return SizedBox(
      height: OfferCard.height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: offers.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) => SizedBox(
          width: OfferCard.width,
          child: OfferCard(
            offer: offers[index],
            now: now,
            showBusiness: false,
            onTap: () => showOfferDetailSheet(context, offers[index]),
          ),
        ),
      ),
    );
  }
}
