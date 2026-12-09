import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../../core/theming/colors.dart';

class FlutterMapWidget extends StatelessWidget {
  static const _maximumZoom = 19.0;

  const FlutterMapWidget({
    super.key,
    required this.centerLocation,
    required this.selectedLocation,
    required this.mapController,
    required this.onSelectLocation,
  });

  final LatLng centerLocation;
  final LatLng? selectedLocation;
  final MapController mapController;
  final ValueChanged<LatLng> onSelectLocation;

  @override
  Widget build(BuildContext context) {
    final selection = selectedLocation;
    return FlutterMap(
      mapController: mapController,
      options: MapOptions(
        center: centerLocation,
        zoom: 13,
        minZoom: 3,
        maxZoom: _maximumZoom,
        onTap: (_, point) => onSelectLocation(point),
      ),
      nonRotatedChildren: const [
        Positioned(
          left: 0,
          right: 0,
          top: 4,
          child: IgnorePointer(
            child: Align(
              alignment: Alignment.topCenter,
              child: ColoredBox(
                color: Colors.white,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  child: Text(
                    '© OpenStreetMap contributors',
                    style: TextStyle(fontSize: 10, color: Colors.black87),
                    textDirection: TextDirection.ltr,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
      children: [
        const ColoredBox(
          color: Color(0xffebe9e4),
          child: SizedBox.expand(),
        ),
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'sun_web_system',
          // The standard style includes house numbers from tile zoom 17.
          maxNativeZoom: 16,
          maxZoom: _maximumZoom,
        ),
        if (selection != null)
          IgnorePointer(
            child: MarkerLayer(
              markers: [
                Marker(
                  point: selection,
                  width: 36,
                  height: 36,
                  anchorPos: AnchorPos.exactly(Anchor(18, 33)),
                  builder: (_) => const Icon(
                    Icons.location_on,
                    size: 36,
                    color: AppColors.orangeColor,
                    shadows: [Shadow(color: Colors.black54, blurRadius: 5)],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
