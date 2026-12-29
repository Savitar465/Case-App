import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:market_app/features/market/domain/entities/business.dart';
import 'package:market_app/features/market/domain/entities/category.dart';
import 'package:market_app/features/market/domain/entities/market_failure.dart';
import 'package:market_app/features/market/domain/repositories/market_repository.dart';
import 'package:market_app/features/offers/domain/entities/offer_detail.dart';
import 'package:market_app/features/offers/domain/entities/offer_failure.dart';
import 'package:market_app/features/offers/domain/repositories/offer_repository.dart';

part 'market_state.dart';

class MarketCubit extends Cubit<MarketState> {
  MarketCubit({
    required MarketRepository repository,
    required OfferRepository offerRepository,
  }) : _repository = repository,
       _offerRepository = offerRepository,
       super(const MarketState());

  final MarketRepository _repository;
  final OfferRepository _offerRepository;
  StreamSubscription<List<MarketCategory>>? _catSub;
  StreamSubscription<List<Business>>? _bizSub;
  StreamSubscription<List<OfferDetail>>? _offerSub;

  void initialize() {
    _catSub?.cancel();
    _bizSub?.cancel();
    _offerSub?.cancel();

    _catSub = _repository.watchCategories().listen(
      (cats) => emit(state.copyWith(categories: cats)),
      onError: (Object e) => emit(state.copyWith(error: e.toString())),
    );
    _bizSub = _repository.watchBusinesses().listen(
      (biz) => emit(state.copyWith(businesses: biz)),
      onError: (Object e) => emit(state.copyWith(error: e.toString())),
    );
    _offerSub = _offerRepository.watchActiveOffers().listen(
      (offers) => emit(state.copyWith(offers: offers)),
      onError: (Object e) => emit(state.copyWith(error: e.toString())),
    );

    refresh();
  }

  Future<void> refresh() async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      await _repository.refresh();
      await _offerRepository.refreshActiveOffers();
      if (!isClosed) emit(state.copyWith(isLoading: false));
    } on MarketFailure catch (e) {
      debugPrint('MarketCubit: refresh failed: ${e.message}');
      if (!isClosed) emit(state.copyWith(isLoading: false, error: e.message));
    } on OfferFailure catch (e) {
      debugPrint('MarketCubit: offers refresh failed: ${e.message}');
      if (!isClosed) emit(state.copyWith(isLoading: false, error: e.message));
    } catch (e) {
      debugPrint('MarketCubit: refresh failed: $e');
      if (!isClosed) {
        emit(state.copyWith(isLoading: false, error: e.toString()));
      }
    }
  }

  void selectParentCategory(String? categoryId) {
    if (categoryId == null) {
      exitParentCategory();
    } else {
      emit(
        state.copyWith(
          selectedParentCategoryId: categoryId,
          clearSelectedSubcategory: true,
        ),
      );
    }
  }

  void exitParentCategory() {
    emit(
      state.copyWith(
        clearSelectedParentCategory: true,
        clearSelectedSubcategory: true,
      ),
    );
  }

  void selectSubcategory(String? subcategoryId) {
    if (subcategoryId == null || subcategoryId == state.selectedSubcategoryId) {
      emit(state.copyWith(clearSelectedSubcategory: true));
    } else {
      emit(state.copyWith(selectedSubcategoryId: subcategoryId));
    }
  }

  void selectCategoryFromSearch(MarketCategory category) {
    if (category.parentId == null) {
      emit(
        state.copyWith(
          selectedParentCategoryId: category.id,
          clearSelectedSubcategory: true,
        ),
      );
    } else {
      emit(
        state.copyWith(
          selectedParentCategoryId: category.parentId,
          selectedSubcategoryId: category.id,
        ),
      );
    }
  }

  void search(String query) => emit(state.copyWith(searchQuery: query));

  void toggleOpenNow() => emit(state.copyWith(openNowOnly: !state.openNowOnly));

  void toggleOffersOnly() =>
      emit(state.copyWith(offersOnly: !state.offersOnly));

  void toggleSortByDistance() =>
      emit(state.copyWith(sortByDistance: !state.sortByDistance));

  void applyFilters({
    bool? openNowOnly,
    bool? offersOnly,
    double? maxDistanceKm,
    bool clearMaxDistance = false,
  }) {
    emit(
      state.copyWith(
        openNowOnly: openNowOnly ?? state.openNowOnly,
        offersOnly: offersOnly ?? state.offersOnly,
        maxDistanceKm: clearMaxDistance
            ? null
            : maxDistanceKm ?? state.maxDistanceKm,
        clearMaxDistance: clearMaxDistance,
      ),
    );
  }

  void clearFilters() => emit(
    state.copyWith(
      clearSelectedParentCategory: true,
      clearSelectedSubcategory: true,
      openNowOnly: false,
      offersOnly: false,
      sortByDistance: false,
      clearMaxDistance: true,
    ),
  );

  void setUserLocation({
    required double latitude,
    required double longitude,
    String? label,
    bool isManual = false,
  }) {
    emit(
      state.copyWith(
        userLatitude: latitude,
        userLongitude: longitude,
        locationLabel: label,
        isManualLocation: isManual,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _catSub?.cancel();
    await _bizSub?.cancel();
    await _offerSub?.cancel();
    return super.close();
  }
}
