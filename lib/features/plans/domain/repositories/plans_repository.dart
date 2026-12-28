import '../entities/item_creation_permission.dart';
import '../entities/plan.dart';
import '../entities/plan_business.dart';
import '../entities/pro_subscription.dart';

abstract class PlansRepository {
  /// Devuelve los planes activos disponibles.
  Future<List<Plan>> getPlans();

  /// Devuelve los negocios del usuario actual.
  Future<List<PlanBusiness>> getMyBusinesses();

  /// Crea una suscripción en estado [SubscriptionStatus.pending]
  /// asociada al [userId] actual. No activa aún el negocio.
  Future<ProSubscription> createPendingSubscription({
    String? businessId,
    required Plan plan,
    required SubscriptionDuration duration,
  });

  /// Marca la suscripción como pagada (activa) y actualiza el negocio.
  /// En producción esto lo haría un webhook; aquí lo simulamos para QR.
  Future<ProSubscription> confirmPayment({
    required String subscriptionId,
    required PaymentMethod method,
  });

  /// Suscripción activa actual del usuario (si existe).
  Future<ProSubscription?> getActiveSubscription();

  /// Verifica si el usuario actual puede crear otro producto o servicio según
  /// el límite de su plan activo.
  Future<ItemCreationPermission> checkItemCreationPermission();
}
