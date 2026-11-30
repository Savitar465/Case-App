import '../entities/pro_subscription.dart';
import '../repositories/plans_repository.dart';

class ConfirmPaymentUseCase {
  const ConfirmPaymentUseCase(this._repository);

  final PlansRepository _repository;

  Future<ProSubscription> call({
    required String subscriptionId,
    required PaymentMethod method,
  }) => _repository.confirmPayment(
    subscriptionId: subscriptionId,
    method: method,
  );
}
