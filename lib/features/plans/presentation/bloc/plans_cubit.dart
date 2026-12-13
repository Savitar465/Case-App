import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../domain/entities/plan.dart';
import '../../domain/entities/plan_business.dart';
import '../../domain/entities/plans_failure.dart';
import '../../domain/entities/pro_subscription.dart';
import '../../domain/usecases/confirm_payment_use_case.dart';
import '../../domain/usecases/create_pending_subscription_use_case.dart';
import '../../domain/usecases/get_active_subscription_use_case.dart';
import '../../domain/usecases/get_my_businesses_use_case.dart';
import '../../domain/usecases/get_plans_use_case.dart';

part 'plans_state.dart';

class PlansCubit extends Cubit<PlansState> {
  PlansCubit({
    required GetPlansUseCase getPlans,
    required GetMyBusinessesUseCase getMyBusinesses,
    required CreatePendingSubscriptionUseCase createPendingSubscription,
    required ConfirmPaymentUseCase confirmPayment,
    required GetActiveSubscriptionUseCase getActiveSubscription,
  }) : _getPlans = getPlans,
       _getMyBusinesses = getMyBusinesses,
       _createPendingSubscription = createPendingSubscription,
       _confirmPayment = confirmPayment,
       _getActiveSubscription = getActiveSubscription,
       super(const PlansState());

  final GetPlansUseCase _getPlans;
  final GetMyBusinessesUseCase _getMyBusinesses;
  final CreatePendingSubscriptionUseCase _createPendingSubscription;
  final ConfirmPaymentUseCase _confirmPayment;
  final GetActiveSubscriptionUseCase _getActiveSubscription;

  static const List<Plan> defaultFallbackPlans = [
    Plan(id: 'default-basico', name: 'Básico', price: 0, maxItems: 10),
    Plan(id: 'default-pro', name: 'Vikus Pro', price: 34.99, maxItems: 30),
    Plan(id: 'default-premium', name: 'Vikus Premium', price: 50, maxItems: 40),
  ];

  // ─── Carga inicial ──────────────────────────────────────────────────────────

  Future<void> loadPlans() async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final fetched = await _getPlans();
      final List<Plan> plans = fetched.isNotEmpty
          ? List<Plan>.of(fetched)
          : defaultFallbackPlans;

      ProSubscription? activeSub = state.activeSubscription;
      try {
        activeSub = await _getActiveSubscription();
      } catch (_) {
        // Non-blocking: keep existing activeSubscription if lookup fails.
      }

      final nextState = state.copyWith(
        isLoading: false,
        plans: plans,
        activeSubscription: activeSub,
      );
      final selected = plans.firstWhere(
        (p) => p == state.selectedPlan && nextState.canUpgradeTo(p),
        orElse: () => plans.firstWhere(
          (p) => nextState.canUpgradeTo(p),
          orElse: () => plans.firstWhere(
            (p) => p.name.toLowerCase().contains('pro'),
            orElse: () => plans.first,
          ),
        ),
      );
      emit(nextState.copyWith(selectedPlan: selected));
    } on PlansFailure catch (failure) {
      emit(
        state.copyWith(
          isLoading: false,
          plans: defaultFallbackPlans,
          selectedPlan: defaultFallbackPlans[1],
          error: failure.message,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          isLoading: false,
          plans: defaultFallbackPlans,
          selectedPlan: defaultFallbackPlans[1],
          error: 'No se pudieron cargar los planes',
        ),
      );
    }
  }

  Future<void> loadMyBusinesses({String? preselectedBusinessId}) async {
    emit(state.copyWith(isLoadingBusinesses: true, clearError: true));
    try {
      final businesses = await _getMyBusinesses();

      PlanBusiness? selected;
      if (preselectedBusinessId != null) {
        selected = businesses.cast<PlanBusiness?>().firstWhere(
          (b) => b?.id == preselectedBusinessId,
          orElse: () => null,
        );
      }
      selected ??= state.selectedBusiness;
      if (selected == null && businesses.isNotEmpty) {
        selected = businesses.first;
      }

      emit(
        state.copyWith(
          isLoadingBusinesses: false,
          myBusinesses: businesses,
          selectedBusiness: selected,
        ),
      );
    } on PlansFailure catch (failure) {
      emit(state.copyWith(isLoadingBusinesses: false, error: failure.message));
    } catch (_) {
      emit(
        state.copyWith(
          isLoadingBusinesses: false,
          error: 'No se pudieron cargar tus negocios',
        ),
      );
    }
  }

  // ─── Selecciones ────────────────────────────────────────────────────────────

  void selectPlan(Plan plan) => emit(state.copyWith(selectedPlan: plan));

  void selectBusiness(PlanBusiness business) =>
      emit(state.copyWith(selectedBusiness: business));

  void selectDuration(SubscriptionDuration duration) =>
      emit(state.copyWith(selectedDuration: duration));

  void selectPaymentMethod(PaymentMethod method) =>
      emit(state.copyWith(selectedPaymentMethod: method));

  // ─── Flujo de pago ─────────────────────────────────────────────────────────

  /// Paso 1: Crear la suscripción en estado [pending] para mostrar el QR o pagar.
  Future<void> createPendingSubscription() async {
    final plan = state.selectedPlan;
    final business = state.selectedBusiness;

    if (plan == null) {
      emit(state.copyWith(error: 'Debes seleccionar un plan'));
      return;
    }
    if (!state.canUpgradeTo(plan)) {
      emit(
        state.copyWith(
          error: 'Solo puedes contratar un plan superior al que ya tienes',
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        isCreatingSubscription: true,
        clearError: true,
        clearSuccess: true,
      ),
    );

    try {
      final sub = await _createPendingSubscription(
        businessId: business?.id,
        plan: plan,
        duration: state.selectedDuration,
      );
      emit(
        state.copyWith(isCreatingSubscription: false, pendingSubscription: sub),
      );
    } on PlansFailure catch (failure) {
      emit(
        state.copyWith(isCreatingSubscription: false, error: failure.message),
      );
    } catch (_) {
      emit(
        state.copyWith(
          isCreatingSubscription: false,
          error: 'Ocurrió un error al iniciar el pago',
        ),
      );
    }
  }

  /// Paso 2: Confirmar el pago (simula webhook / confirmación manual).
  Future<void> confirmPayment() async {
    final sub = state.pendingSubscription;
    if (sub == null) return;

    emit(state.copyWith(isConfirmingPayment: true, clearError: true));

    try {
      final confirmed = await _confirmPayment(
        subscriptionId: sub.id,
        method: state.selectedPaymentMethod,
      );

      final updatedList = state.myBusinesses.map((b) {
        if (confirmed.businessId != null && b.id == confirmed.businessId) {
          return b.copyWith(isPro: true);
        }
        return b;
      }).toList();

      final successMsg = '¡Tu suscripción Vikus Pro está activa!';

      emit(
        state.copyWith(
          isConfirmingPayment: false,
          subscriptionSuccess: true,
          pendingSubscription: confirmed,
          activeSubscription: confirmed,
          myBusinesses: updatedList,
          successMessage: successMsg,
        ),
      );
    } on PlansFailure catch (failure) {
      emit(state.copyWith(isConfirmingPayment: false, error: failure.message));
    } catch (_) {
      emit(
        state.copyWith(
          isConfirmingPayment: false,
          error: 'No se pudo confirmar el pago',
        ),
      );
    }
  }

  Future<void> loadActiveSubscription() async {
    try {
      final sub = await _getActiveSubscription();
      if (isClosed) return;
      emit(state.copyWith(activeSubscription: sub));
    } catch (_) {
      // No bloqueante: ignorar si falla
    }
  }

  void clearError() => emit(state.copyWith(clearError: true));
  void clearSuccess() => emit(state.copyWith(clearSuccess: true));
  void resetPaymentFlow() => emit(
    state.copyWith(
      clearPendingSubscription: true,
      clearSuccess: true,
      clearError: true,
    ),
  );
}
