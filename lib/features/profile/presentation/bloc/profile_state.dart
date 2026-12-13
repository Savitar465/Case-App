part of 'profile_cubit.dart';

enum ProfileStatus { initial, loading, ready, error }

class ProfileState extends Equatable {
  const ProfileState({
    this.status = ProfileStatus.initial,
    this.overview,
    this.hasActivePlan = false,
    this.error,
  });

  final ProfileStatus status;
  final ProfileOverview? overview;
  final bool hasActivePlan;
  final String? error;

  bool get isLoading => status == ProfileStatus.loading;

  ProfileState copyWith({
    ProfileStatus? status,
    ProfileOverview? overview,
    bool? hasActivePlan,
    String? error,
  }) {
    return ProfileState(
      status: status ?? this.status,
      overview: overview ?? this.overview,
      hasActivePlan: hasActivePlan ?? this.hasActivePlan,
      error: error,
    );
  }

  @override
  List<Object?> get props => [status, overview, hasActivePlan, error];
}
