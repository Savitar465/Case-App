part of 'catalog_cubit.dart';

class CatalogState extends Equatable {
  const CatalogState({
    required this.businessId,
    this.items = const [],
    this.offers = const [],
    this.isLoading = false,
    this.isCheckingPermission = false,
    this.hasLoaded = false,
    this.busyIds = const {},
    this.error,
    this.message,
    this.celebrate = false,
  });

  final String businessId;
  final List<CatalogItem> items;
  final List<CatalogOffer> offers;
  final bool isLoading;
  final bool isCheckingPermission;
  final bool hasLoaded;

  /// Ids of items/offers with a write in flight (their rows show a spinner).
  final Set<String> busyIds;

  /// Last failure, shown as a snackbar.
  final String? error;

  /// Last success notice, shown as a snackbar.
  final String? message;

  /// [message] announces a newly created promotion (shown as a banner).
  final bool celebrate;

  List<CatalogItem> itemsOf(CatalogItemKind kind) =>
      items.where((item) => item.kind == kind).toList();

  CatalogState copyWith({
    List<CatalogItem>? items,
    List<CatalogOffer>? offers,
    bool? isLoading,
    bool? isCheckingPermission,
    bool? hasLoaded,
    Set<String>? busyIds,
    String? error,
    bool clearError = false,
    String? message,
    bool clearMessage = false,
    bool? celebrate,
  }) {
    return CatalogState(
      businessId: businessId,
      items: items ?? this.items,
      offers: offers ?? this.offers,
      isLoading: isLoading ?? this.isLoading,
      isCheckingPermission: isCheckingPermission ?? this.isCheckingPermission,
      hasLoaded: hasLoaded ?? this.hasLoaded,
      busyIds: busyIds ?? this.busyIds,
      error: clearError ? null : error ?? this.error,
      message: clearMessage ? null : message ?? this.message,
      celebrate: celebrate ?? (message != null ? false : this.celebrate),
    );
  }

  @override
  List<Object?> get props => [
    businessId,
    items,
    offers,
    isLoading,
    isCheckingPermission,
    hasLoaded,
    busyIds,
    error,
    message,
    celebrate,
  ];
}
