import '../entities/item_creation_permission.dart';
import '../repositories/plans_repository.dart';

class CheckItemCreationPermissionUseCase {
  const CheckItemCreationPermissionUseCase(this._repository);

  final PlansRepository _repository;

  Future<ItemCreationPermission> call() =>
      _repository.checkItemCreationPermission();
}
