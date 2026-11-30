import '../entities/place_location.dart';
import '../repositories/place_search_repository.dart';

class GeocodeAddressUseCase {
  const GeocodeAddressUseCase(this._repository);

  final PlaceSearchRepository _repository;

  Future<PlaceLocation?> call(String address) =>
      _repository.geocodeAddress(address);
}
