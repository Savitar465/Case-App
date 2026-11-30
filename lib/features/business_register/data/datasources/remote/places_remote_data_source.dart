import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import '../../../domain/entities/place_location.dart';
import '../../../domain/entities/place_suggestion.dart';

/// Google Maps Platform over HTTP: Places API (New) autocomplete + place
/// details, and the Geocoding API (address <-> coordinates).
///
/// Autocomplete calls made while the user types share one session token and
/// the details call that follows closes it, so Google bills the whole search
/// as a single session instead of per keystroke.
class PlacesRemoteDataSource {
  PlacesRemoteDataSource({required String apiKey, http.Client? client})
    : _apiKey = apiKey,
      _client = client ?? http.Client();

  final String _apiKey;
  final http.Client _client;

  static const String _baseUrl = 'https://places.googleapis.com/v1';
  static const String _geocodeUrl =
      'https://maps.googleapis.com/maps/api/geocode/json';
  static const String _region = 'bo';
  static const String _language = 'es';
  static const Duration _timeout = Duration(seconds: 10);
  static const double _biasRadiusMeters = 50000;
  static const Uuid _uuid = Uuid();

  String? _sessionToken;

  Future<List<PlaceSuggestion>> autocomplete(
    String query, {
    double? nearLatitude,
    double? nearLongitude,
  }) async {
    _requireKey();
    final token = _sessionToken ??= _uuid.v4();
    final response = await _client
        .post(
          Uri.parse('$_baseUrl/places:autocomplete'),
          headers: {
            'Content-Type': 'application/json',
            'X-Goog-Api-Key': _apiKey,
          },
          body: jsonEncode({
            'input': query,
            'languageCode': _language,
            // The app only serves Bolivia; without this, matching street
            // names from other countries crowd out the local ones.
            'includedRegionCodes': [_region],
            'sessionToken': token,
            if (nearLatitude != null && nearLongitude != null)
              'locationBias': {
                'circle': {
                  'center': {
                    'latitude': nearLatitude,
                    'longitude': nearLongitude,
                  },
                  'radius': _biasRadiusMeters,
                },
              },
          }),
        )
        .timeout(_timeout);
    final body = _decode(response);

    final suggestions = <PlaceSuggestion>[];
    for (final entry in (body['suggestions'] as List<dynamic>? ?? const [])) {
      final prediction = (entry as Map<String, dynamic>)['placePrediction'];
      if (prediction is! Map<String, dynamic>) continue;
      final placeId = prediction['placeId'] as String?;
      final format = prediction['structuredFormat'] as Map<String, dynamic>?;
      final title =
          _text(format?['mainText']) ?? _text(prediction['text']) ?? '';
      if (placeId == null || title.isEmpty) continue;
      suggestions.add(
        PlaceSuggestion(
          placeId: placeId,
          title: title,
          subtitle: _text(format?['secondaryText']) ?? '',
        ),
      );
    }
    return suggestions;
  }

  Future<PlaceLocation> fetchLocation(String placeId) async {
    _requireKey();
    final token = _sessionToken;
    // A details call ends the billing session; the next search starts anew.
    _sessionToken = null;
    final uri = Uri.parse('$_baseUrl/places/$placeId').replace(
      queryParameters: {
        'languageCode': _language,
        if (token != null) 'sessionToken': token,
      },
    );
    final response = await _client
        .get(
          uri,
          headers: {
            'X-Goog-Api-Key': _apiKey,
            'X-Goog-FieldMask':
                'location,formattedAddress,shortFormattedAddress,'
                'addressComponents',
          },
        )
        .timeout(_timeout);
    final body = _decode(response);

    String? route;
    String? number;
    for (final c in (body['addressComponents'] as List<dynamic>? ?? const [])) {
      if (c is! Map<String, dynamic>) continue;
      final types = (c['types'] as List<dynamic>? ?? const []);
      if (types.contains('route')) route = c['longText'] as String?;
      if (types.contains('street_number')) number = c['longText'] as String?;
    }

    final location = body['location'] as Map<String, dynamic>?;
    final latitude = (location?['latitude'] as num?)?.toDouble();
    final longitude = (location?['longitude'] as num?)?.toDouble();
    if (latitude == null || longitude == null) {
      throw const PlacesRemoteException('El lugar no tiene coordenadas');
    }
    return PlaceLocation(
      latitude: latitude,
      longitude: longitude,
      address:
          _streetAddress(route, number) ??
          body['shortFormattedAddress'] as String? ??
          body['formattedAddress'] as String? ??
          '',
    );
  }

  /// Geocoding API reverse lookup: the street address at a map point,
  /// formatted short (e.g. "Calle Colombia 23"). The address is empty when
  /// Google has no named street there.
  Future<PlaceLocation> reverseGeocode(
    double latitude,
    double longitude,
  ) async {
    final results = await _geocode({'latlng': '$latitude,$longitude'});
    for (final result in results) {
      final address = _streetAddressFromGeocode(result);
      if (address != null) {
        return PlaceLocation(
          latitude: latitude,
          longitude: longitude,
          address: address,
        );
      }
    }
    return PlaceLocation(latitude: latitude, longitude: longitude);
  }

  /// Geocoding API forward lookup for a typed address; null when not found.
  Future<PlaceLocation?> geocodeAddress(String address) async {
    // `region` alone is only a bias ("Avenida Montes 48" resolved to Mexico);
    // the country component restricts results to Bolivia.
    final results = await _geocode({
      'address': address,
      'components': 'country:${_region.toUpperCase()}',
    });
    if (results.isEmpty) return null;
    final first = results.first;
    final geometry = first['geometry'] as Map<String, dynamic>?;
    final location = geometry?['location'] as Map<String, dynamic>?;
    final latitude = (location?['lat'] as num?)?.toDouble();
    final longitude = (location?['lng'] as num?)?.toDouble();
    if (latitude == null || longitude == null) return null;
    return PlaceLocation(
      latitude: latitude,
      longitude: longitude,
      address: _streetAddressFromGeocode(first) ?? address,
    );
  }

  Future<List<Map<String, dynamic>>> _geocode(Map<String, String> query) async {
    _requireKey();
    final uri = Uri.parse(_geocodeUrl).replace(
      queryParameters: {
        ...query,
        'language': _language,
        'region': _region,
        'key': _apiKey,
      },
    );
    final response = await _client.get(uri).timeout(_timeout);
    final body = _decode(response);
    // The Geocoding API answers 200 even on errors; `status` says why.
    final status = body['status'] as String? ?? 'UNKNOWN_ERROR';
    if (status == 'ZERO_RESULTS') return const [];
    if (status != 'OK') {
      throw PlacesRemoteException(
        body['error_message'] as String? ?? 'Geocoding respondió $status',
      );
    }
    return (body['results'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
  }

  String? _streetAddressFromGeocode(Map<String, dynamic> result) {
    String? route;
    String? number;
    for (final c in (result['address_components'] as List<dynamic>? ?? [])) {
      if (c is! Map<String, dynamic>) continue;
      final types = (c['types'] as List<dynamic>? ?? const []);
      if (types.contains('route')) route = c['long_name'] as String?;
      if (types.contains('street_number')) number = c['long_name'] as String?;
    }
    return _streetAddress(route, number);
  }

  /// "Avenida Montes" + "48" -> "Av. Montes 48"; "Calle Colombia" + "23" ->
  /// "Calle Colombia 23". Null when there is no usable street name.
  String? _streetAddress(String? route, String? number) {
    final street = route?.trim() ?? '';
    if (street.isEmpty || street.toLowerCase().contains('unnamed')) {
      return null;
    }
    final short = street.replaceFirst(
      RegExp(r'^Avenida\s+', caseSensitive: false),
      'Av. ',
    );
    // Google sometimes stores numbers as "#48"; keep the plain "48".
    final n = (number ?? '').replaceAll('#', '').trim();
    return n.isEmpty ? short : '$short $n';
  }

  void _requireKey() {
    if (_apiKey.isEmpty) {
      throw const PlacesRemoteException(
        'Falta MAPS_API_KEY (--dart-define) para buscar direcciones',
      );
    }
  }

  Map<String, dynamic> _decode(http.Response response) {
    Map<String, dynamic> body = const {};
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) body = decoded;
    } on FormatException {
      // Non-JSON body (proxy/HTML error page): the status check below
      // reports it.
    }
    if (response.statusCode != 200) {
      final error = body['error'];
      final message = error is Map<String, dynamic>
          ? error['message'] as String?
          : null;
      throw PlacesRemoteException(
        message ?? 'Google Places respondió ${response.statusCode}',
      );
    }
    return body;
  }

  String? _text(Object? node) =>
      node is Map<String, dynamic> ? node['text'] as String? : null;
}

class PlacesRemoteException implements Exception {
  const PlacesRemoteException(this.message);

  final String message;

  @override
  String toString() => 'PlacesRemoteException: $message';
}
