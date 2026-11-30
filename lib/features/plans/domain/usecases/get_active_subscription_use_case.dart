import '../entities/pro_subscription.dart';
import '../repositories/plans_repository.dart';

class GetActiveSubscriptionUseCase {
  const GetActiveSubscriptionUseCase(this._repository);

  final PlansRepository _repository;

  Future<ProSubscription?> call() => _repository.getActiveSubscription();
}
