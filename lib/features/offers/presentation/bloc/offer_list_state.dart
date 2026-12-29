part of 'offer_list_cubit.dart';

class OfferListState extends Equatable {
  const OfferListState({
    this.offers = const [],
    this.isLoading = false,
    this.error,
  });

  final List<OfferDetail> offers;
  final bool isLoading;
  final String? error;

  /// Offers customers can take now or later on; same rule as the home and the
  /// "Ofertas" tab, so an offer never shows in one place and not another.
  List<OfferDetail> get visibleOffers {
    final now = DateTime.now();
    return offers.where((o) => o.isVisibleAt(now)).toList();
  }

  OfferListState copyWith({
    List<OfferDetail>? offers,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return OfferListState(
      offers: offers ?? this.offers,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : error ?? this.error,
    );
  }

  @override
  List<Object?> get props => [offers, isLoading, error];
}
