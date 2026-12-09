import 'package:latlong2/latlong.dart';

class LocationState {
  const LocationState({
    required this.center,
    this.centerRevision = 0,
    this.selectedLocation,
    this.isSearching = false,
    this.searchError,
  });

  final LatLng center;
  final int centerRevision;
  final LatLng? selectedLocation;
  final bool isSearching;
  final String? searchError;

  LocationState withSearch({bool isSearching = false, String? error}) {
    return LocationState(
      center: center,
      centerRevision: centerRevision,
      selectedLocation: selectedLocation,
      isSearching: isSearching,
      searchError: error,
    );
  }
}
