part of 'plans_cubit.dart';

class PlansState extends Equatable {
  const PlansState({
    this.isLoading = false,
    this.plans = const [],
    this.selectedPlan,
    this.isLoadingBusinesses = false,
    this.myBusinesses = const [],
    this.selectedBusiness,
    this.selectedDuration = SubscriptionDuration.monthly,
    this.selectedPaymentMethod = PaymentMethod.qr,
    // Flujo de pago
    this.isCreatingSubscription = false,
    this.pendingSubscription,
    this.activeSubscription,
    this.isConfirmingPayment = false,
    this.subscriptionSuccess = false,
    this.successMessage,
    this.error,
  });

  final bool isLoading;
  final List<Plan> plans;
  final Plan? selectedPlan;
  final bool isLoadingBusinesses;
  final List<PlanBusiness> myBusinesses;
  final PlanBusiness? selectedBusiness;
  final SubscriptionDuration selectedDuration;
  final PaymentMethod selectedPaymentMethod;
  // Flujo de pago
  final bool isCreatingSubscription;
  final ProSubscription? pendingSubscription;
  final ProSubscription? activeSubscription;
  final bool isConfirmingPayment;
  final bool subscriptionSuccess;
  final String? successMessage;
  final String? error;

  /// The user's currently active paid plan (null if on the free plan).
  Plan? get currentPaidPlan {
    final sub = activeSubscription;
    if (sub == null || !sub.isActive) return null;
    for (final plan in plans) {
      if (plan.id == sub.planId) return plan;
    }
    return null;
  }

  /// Whether [plan] is the user's current plan.
  bool isCurrentPlan(Plan plan) {
    final activePaid = currentPaidPlan;
    if (activePaid != null) return plan.id == activePaid.id;
    final sub = activeSubscription;
    if (sub != null && sub.isActive) return plan.id == sub.planId;
    return plan.price <= 0;
  }

  /// Whether [plan] is strictly an upgrade over the user's current plan.
  bool canUpgradeTo(Plan plan) {
    if (isCurrentPlan(plan) || plan.price <= 0) return false;
    final activePaid = currentPaidPlan;
    if (activePaid != null) {
      return plan.price > activePaid.price;
    }
    final sub = activeSubscription;
    if (sub != null && sub.isActive) {
      return plan.price > sub.priceBought;
    }
    return true;
  }

  /// Precio calculado según el plan y la duración seleccionados.
  double get effectivePrice {
    if (selectedPlan == null) return 0;
    switch (selectedDuration) {
      case SubscriptionDuration.quarterly:
        return double.parse(
          (selectedPlan!.price * 3 * 0.83).toStringAsFixed(2),
        );
      case SubscriptionDuration.annual:
        return double.parse(
          (selectedPlan!.price * 12 * 0.67).toStringAsFixed(2),
        );
      case SubscriptionDuration.monthly:
        return selectedPlan!.price;
    }
  }

  PlansState copyWith({
    bool? isLoading,
    List<Plan>? plans,
    Plan? selectedPlan,
    bool? isLoadingBusinesses,
    List<PlanBusiness>? myBusinesses,
    PlanBusiness? selectedBusiness,
    bool clearSelectedBusiness = false,
    SubscriptionDuration? selectedDuration,
    PaymentMethod? selectedPaymentMethod,
    bool? isCreatingSubscription,
    ProSubscription? pendingSubscription,
    bool clearPendingSubscription = false,
    ProSubscription? activeSubscription,
    bool? isConfirmingPayment,
    bool? subscriptionSuccess,
    String? successMessage,
    bool clearSuccess = false,
    String? error,
    bool clearError = false,
  }) {
    return PlansState(
      isLoading: isLoading ?? this.isLoading,
      plans: plans ?? this.plans,
      selectedPlan: selectedPlan ?? this.selectedPlan,
      isLoadingBusinesses: isLoadingBusinesses ?? this.isLoadingBusinesses,
      myBusinesses: myBusinesses ?? this.myBusinesses,
      selectedBusiness: clearSelectedBusiness
          ? null
          : selectedBusiness ?? this.selectedBusiness,
      selectedDuration: selectedDuration ?? this.selectedDuration,
      selectedPaymentMethod:
          selectedPaymentMethod ?? this.selectedPaymentMethod,
      isCreatingSubscription:
          isCreatingSubscription ?? this.isCreatingSubscription,
      pendingSubscription: clearPendingSubscription
          ? null
          : pendingSubscription ?? this.pendingSubscription,
      activeSubscription: activeSubscription ?? this.activeSubscription,
      isConfirmingPayment: isConfirmingPayment ?? this.isConfirmingPayment,
      subscriptionSuccess: clearSuccess
          ? false
          : subscriptionSuccess ?? this.subscriptionSuccess,
      successMessage: clearSuccess
          ? null
          : successMessage ?? this.successMessage,
      error: clearError ? null : error ?? this.error,
    );
  }

  @override
  List<Object?> get props => [
    isLoading,
    plans,
    selectedPlan,
    isLoadingBusinesses,
    myBusinesses,
    selectedBusiness,
    selectedDuration,
    selectedPaymentMethod,
    isCreatingSubscription,
    pendingSubscription,
    activeSubscription,
    isConfirmingPayment,
    subscriptionSuccess,
    successMessage,
    error,
  ];
}
