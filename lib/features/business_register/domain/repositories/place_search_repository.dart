import '../entities/place_location.dart';
import '../entities/place_suggestion.dart';

/// Address autocomplete + geocoding for the business location picker.
/// Addresses come back short: street + number (e.g. "Av. Montes 48").
abstract class PlaceSearchRepository {
  /// Suggestions for [query], biased towards the given coordinates when set.
  Future<List<PlaceSuggestion>> searchPlaces(
    String query, {
    double? nearLatitude,
    double? nearLongitude,
  });

  Future<PlaceLocation> getPlaceLocation(String placeId);

  /// Street address at a map point; the address is empty when there is none.
  Future<PlaceLocation> reverseGeocode(double latitude, double longitude);

  /// Coordinates for a typed address, or null when it can't be found.
  Future<PlaceLocation?> geocodeAddress(String address);
}
