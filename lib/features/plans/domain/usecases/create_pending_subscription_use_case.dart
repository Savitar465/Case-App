import '../entities/plan.dart';
import '../entities/pro_subscription.dart';
import '../repositories/plans_repository.dart';

class CreatePendingSubscriptionUseCase {
  const CreatePendingSubscriptionUseCase(this._repository);

  final PlansRepository _repository;

  Future<ProSubscription> call({
    String? businessId,
    required Plan plan,
    required SubscriptionDuration duration,
  }) => _repository.createPendingSubscription(
    businessId: businessId,
    plan: plan,
    duration: duration,
  );
}
