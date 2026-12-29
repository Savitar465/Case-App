part of 'market_cubit.dart';

class MarketState extends Equatable {
  const MarketState({
    this.categories = const [],
    this.businesses = const [],
    this.offers = const [],
    this.selectedParentCategoryId,
    this.selectedSubcategoryId,
    this.searchQuery = '',
    this.openNowOnly = false,
    this.offersOnly = false,
    this.sortByDistance = false,
    this.maxDistanceKm,
    this.userLatitude,
    this.userLongitude,
    this.locationLabel = 'Pando',
    this.isManualLocation = false,
    this.isLoading = false,
    this.error,
  });

  final List<MarketCategory> categories;
  final List<Business> businesses;
  final List<OfferDetail> offers;
  final String? selectedParentCategoryId;
  final String? selectedSubcategoryId;
  final String searchQuery;
  final bool openNowOnly;
  final bool offersOnly;
  final bool sortByDistance;
  final double? maxDistanceKm;
  final double? userLatitude;
  final double? userLongitude;
  final String locationLabel;
  final bool isManualLocation;
  final bool isLoading;
  final String? error;

  bool get hasUserLocation => userLatitude != null && userLongitude != null;

  bool get hasCategory =>
      selectedParentCategoryId != null || selectedSubcategoryId != null;

  /// Browsing a category is navigation, not a filter, so it isn't counted.
  int get activeFiltersCount {
    var count = 0;
    if (openNowOnly) count++;
    if (offersOnly) count++;
    if (sortByDistance) count++;
    if (maxDistanceKm != null) count++;
    return count;
  }

  bool get hasActiveFilters => activeFiltersCount > 0;

  List<MarketCategory> get rootCategories =>
      categories.where((c) => c.isRoot).toList();

  MarketCategory? get selectedParentCategory {
    final id = selectedParentCategoryId;
    if (id == null) return null;
    for (final category in categories) {
      if (category.id == id) return category;
    }
    return null;
  }

  List<MarketCategory> get currentSubcategories {
    final parentId = selectedParentCategoryId;
    if (parentId == null) return const [];
    return categories.where((c) => c.parentId == parentId).toList();
  }

  Set<String> get _matchingCategoryIds {
    final subId = selectedSubcategoryId;
    if (subId != null) {
      return {
        subId,
        for (final c in categories)
          if (c.parentId == subId) c.id,
      };
    }
    final parentId = selectedParentCategoryId;
    if (parentId != null) {
      return {
        parentId,
        for (final c in categories)
          if (c.parentId == parentId) c.id,
      };
    }
    return const {};
  }

  /// Offers customers can take now, followed by the ones that open later.
  List<OfferDetail> get visibleOffers {
    final now = DateTime.now();
    final visible = offers.where((o) => o.isVisibleAt(now)).toList();
    return [
      ...visible.where((o) => o.isAvailableAt(now)),
      ...visible.where((o) => !o.isAvailableAt(now)),
    ];
  }

  Set<String> get businessIdsWithOffers => {
    for (final offer in visibleOffers) offer.businessId,
  };

  double? distanceTo(Business business) => hasUserLocation
      ? business.distanceMetersTo(userLatitude!, userLongitude!)
      : null;

  /// Businesses after applying the category chip and filter chips.
  List<Business> get visibleBusinesses {
    final now = DateTime.now();
    final withOffers = businessIdsWithOffers;
    final allowedCategories = _matchingCategoryIds;
    final query = searchQuery.trim().toLowerCase();
    final result = businesses.where((b) {
      if (query.isNotEmpty &&
          !b.name.toLowerCase().contains(query) &&
          !(b.description?.toLowerCase().contains(query) ?? false) &&
          !b.address.toLowerCase().contains(query)) {
        return false;
      }
      if (allowedCategories.isNotEmpty &&
          !allowedCategories.contains(b.categoryId)) {
        return false;
      }
      if (openNowOnly && b.openingHours.currentRange(now) == null) {
        return false;
      }
      if (offersOnly && !withOffers.contains(b.id)) return false;
      if (maxDistanceKm != null && hasUserLocation) {
        final dist = distanceTo(b);
        if (dist != null && dist > maxDistanceKm! * 1000) {
          return false;
        }
      }
      return true;
    }).toList();
    if (sortByDistance && hasUserLocation) {
      double key(Business b) => distanceTo(b) ?? double.infinity;
      result.sort((a, b) => key(a).compareTo(key(b)));
    }
    return result;
  }

  List<Business> get featuredBusinesses =>
      visibleBusinesses.where((b) => b.isPro || b.isFeatured).toList();

  MarketState copyWith({
    List<MarketCategory>? categories,
    List<Business>? businesses,
    List<OfferDetail>? offers,
    String? selectedParentCategoryId,
    bool clearSelectedParentCategory = false,
    String? selectedSubcategoryId,
    bool clearSelectedSubcategory = false,
    String? searchQuery,
    bool? openNowOnly,
    bool? offersOnly,
    bool? sortByDistance,
    double? maxDistanceKm,
    bool clearMaxDistance = false,
    double? userLatitude,
    double? userLongitude,
    String? locationLabel,
    bool? isManualLocation,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return MarketState(
      categories: categories ?? this.categories,
      businesses: businesses ?? this.businesses,
      offers: offers ?? this.offers,
      selectedParentCategoryId: clearSelectedParentCategory
          ? null
          : selectedParentCategoryId ?? this.selectedParentCategoryId,
      selectedSubcategoryId: clearSelectedSubcategory
          ? null
          : selectedSubcategoryId ?? this.selectedSubcategoryId,
      searchQuery: searchQuery ?? this.searchQuery,
      openNowOnly: openNowOnly ?? this.openNowOnly,
      offersOnly: offersOnly ?? this.offersOnly,
      sortByDistance: sortByDistance ?? this.sortByDistance,
      maxDistanceKm: clearMaxDistance
          ? null
          : maxDistanceKm ?? this.maxDistanceKm,
      userLatitude: userLatitude ?? this.userLatitude,
      userLongitude: userLongitude ?? this.userLongitude,
      locationLabel: locationLabel ?? this.locationLabel,
      isManualLocation: isManualLocation ?? this.isManualLocation,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : error ?? this.error,
    );
  }

  @override
  List<Object?> get props => [
    categories,
    businesses,
    offers,
    selectedParentCategoryId,
    selectedSubcategoryId,
    searchQuery,
    openNowOnly,
    offersOnly,
    sortByDistance,
    maxDistanceKm,
    userLatitude,
    userLongitude,
    locationLabel,
    isManualLocation,
    isLoading,
    error,
  ];
}
