import '../entities/place_location.dart';
import '../repositories/place_search_repository.dart';

class ReverseGeocodeUseCase {
  const ReverseGeocodeUseCase(this._repository);

  final PlaceSearchRepository _repository;

  Future<PlaceLocation> call(double latitude, double longitude) =>
      _repository.reverseGeocode(latitude, longitude);
}
