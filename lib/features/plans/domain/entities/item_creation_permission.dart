import 'package:equatable/equatable.dart';

/// Result of checking whether the signed-in user can create another product
/// or service under their current plan.
class ItemCreationPermission extends Equatable {
  const ItemCreationPermission({
    required this.canCreate,
    required this.currentCount,
    required this.maxAllowed,
    required this.planName,
  });

  final bool canCreate;
  final int currentCount;
  final int maxAllowed;
  final String planName;

  @override
  List<Object?> get props => [canCreate, currentCount, maxAllowed, planName];
}
