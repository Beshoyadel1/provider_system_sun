import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:sun_web_system/core/language/language_constant.dart';

import 'location_state.dart';

class LocationCubit extends Cubit<LocationState> {
  LocationCubit({LatLng? savedLocation, http.Client? client})
      : _client = client ?? http.Client(),
        super(LocationState(
          center: savedLocation ?? LatLng(24.7136, 46.6753),
          selectedLocation: savedLocation,
        ));

  static final _searchClock = Stopwatch()..start();
  static Duration _nextSearchAt = Duration.zero;

  final http.Client _client;
  final Map<String, LatLng?> _searchResults = {};
  int _searchRevision = 0;

  void selectLocation(LatLng location, {bool recenter = false}) {
    _searchRevision++;
    emit(LocationState(
      center: recenter ? location : state.center,
      centerRevision:
          recenter ? state.centerRevision + 1 : state.centerRevision,
      selectedLocation: location,
    ));
  }

  Future<String?> selectDeviceLocation() async {
    clearSearch();
    final revision = ++_searchRevision;
    bool isCurrent() => !isClosed && revision == _searchRevision;

    try {
      if (!kIsWeb) {
        if (!await Geolocator.isLocationServiceEnabled()) {
          throw const LocationServiceDisabledException();
        }
        if (!isCurrent()) return null;
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied && isCurrent()) {
          permission = await Geolocator.requestPermission();
        }
        if (permission == LocationPermission.denied ||
            permission == LocationPermission.deniedForever) {
          throw const PermissionDeniedException('Location permission denied');
        }
      }
      if (!isCurrent()) return null;

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 8),
        ),
      );
      if (isCurrent()) {
        selectLocation(LatLng(position.latitude, position.longitude),
            recenter: true);
      }
      return null;
    } catch (error) {
      if (!isCurrent()) return null;
      return switch (error) {
        PermissionDeniedException() => AppLanguageKeys.locationPermissionDenied,
        LocationServiceDisabledException() =>
          AppLanguageKeys.locationServiceDisabled,
        _ => AppLanguageKeys.currentLocationUnavailable,
      };
    }
  }

  void clearSearch() {
    if (!state.isSearching && state.searchError == null) return;
    _searchRevision++;
    emit(state.withSearch());
  }

  Future<void> searchLocation(String input) async {
    final query = input.trim();
    if (query.isEmpty || state.isSearching) return;

    final revision = ++_searchRevision;
    emit(state.withSearch(isSearching: true));

    try {
      if (!_searchResults.containsKey(query)) {
        // Space requests across branch forms in this app instance.
        while (_searchClock.elapsed < _nextSearchAt) {
          await Future<void>.delayed(_nextSearchAt - _searchClock.elapsed);
          if (isClosed || revision != _searchRevision) return;
        }
        _nextSearchAt = _searchClock.elapsed + const Duration(seconds: 1);

        final response = await _client
            .get(
              Uri.https('nominatim.openstreetmap.org', '/search', {
                'q': query,
                'format': 'json',
                'limit': '1',
              }),
              headers: kIsWeb ? null : {'User-Agent': 'sun_web_system'},
            )
            .timeout(const Duration(seconds: 10));
        if (isClosed || revision != _searchRevision) return;
        if (response.statusCode != 200) {
          emit(state.withSearch(error: AppLanguageKeys.mapSearchUnavailable));
          return;
        }

        final results = jsonDecode(utf8.decode(response.bodyBytes)) as List;
        _searchResults[query] = results.isEmpty
            ? null
            : LatLng(
                double.parse(results.first['lat'] as String),
                double.parse(results.first['lon'] as String),
              );
      }

      final location = _searchResults[query];
      if (location == null) {
        emit(state.withSearch(error: AppLanguageKeys.locationNotFound));
      } else {
        selectLocation(location, recenter: true);
      }
    } catch (_) {
      if (!isClosed && revision == _searchRevision) {
        emit(state.withSearch(error: AppLanguageKeys.mapSearchUnavailable));
      }
    }
  }

  @override
  Future<void> close() {
    _client.close();
    return super.close();
  }
}
