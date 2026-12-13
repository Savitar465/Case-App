import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../plans/domain/usecases/get_active_subscription_use_case.dart';
import '../../domain/entities/profile_overview.dart';
import '../../domain/repositories/profile_repository.dart';

part 'profile_state.dart';

class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit({
    required ProfileRepository repository,
    GetActiveSubscriptionUseCase? getActiveSubscription,
  }) : _repository = repository,
       _getActiveSubscription = getActiveSubscription,
       super(const ProfileState());

  final ProfileRepository _repository;
  final GetActiveSubscriptionUseCase? _getActiveSubscription;

  Future<void> load() async {
    emit(state.copyWith(status: ProfileStatus.loading));
    try {
      final overview = await _repository.loadOverview();
      var hasActivePlan = state.hasActivePlan;
      if (_getActiveSubscription != null) {
        try {
          final subscription = await _getActiveSubscription();
          hasActivePlan = subscription != null && subscription.isActive;
        } catch (_) {
          // Non-blocking: keep current plan flag if subscription lookup fails.
        }
      }
      if (isClosed) return;
      emit(
        state.copyWith(
          status: ProfileStatus.ready,
          overview: overview,
          hasActivePlan: hasActivePlan,
        ),
      );
    } catch (error) {
      if (isClosed) return;
      emit(
        state.copyWith(status: ProfileStatus.error, error: error.toString()),
      );
    }
  }

  /// Unfollows a business and optimistically removes it from the list.
  Future<void> unfollow(String businessId) async {
    final overview = state.overview;
    if (overview == null) return;

    final previous = overview.followed;
    final updated = previous
        .where((business) => business.id != businessId)
        .toList();
    emit(state.copyWith(overview: overview.copyWith(followed: updated)));

    try {
      await _repository.unfollow(businessId);
    } catch (_) {
      // Roll back on failure.
      emit(state.copyWith(overview: overview.copyWith(followed: previous)));
    }
  }
}
