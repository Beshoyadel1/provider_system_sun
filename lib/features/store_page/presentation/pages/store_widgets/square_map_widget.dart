import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:sun_web_system/core/language/language.dart';
import 'package:sun_web_system/core/language/language_constant.dart';
import 'package:sun_web_system/core/language/localized_text.dart';
import 'package:sun_web_system/features/store_page/presentation/bloc/location_cubit/location_cubit.dart';
import 'package:sun_web_system/features/store_page/presentation/bloc/location_cubit/location_state.dart';

import 'flutter_map_widget.dart';

class SquareMapWidget extends StatefulWidget {
  const SquareMapWidget({super.key});

  @override
  State<SquareMapWidget> createState() => _SquareMapWidgetState();
}

class _SquareMapWidgetState extends State<SquareMapWidget> {
  final _mapController = MapController();
  bool _isLocating = false;

  void _zoomBy(double step) {
    _mapController.move(_mapController.center, _mapController.zoom + step);
  }

  Future<void> _selectDeviceLocation() async {
    final cubit = context.read<LocationCubit>();
    setState(() => _isLocating = true);
    final error = await cubit.selectDeviceLocation();
    if (!mounted) return;
    setState(() => _isLocating = false);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: LocalizedText(error)),
      );
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        BlocConsumer<LocationCubit, LocationState>(
          listenWhen: (previous, current) =>
              previous.centerRevision != current.centerRevision,
          listener: (context, state) {
            _mapController.move(state.center, _mapController.zoom);
          },
          buildWhen: (previous, current) =>
              previous.center != current.center ||
              previous.selectedLocation != current.selectedLocation,
          builder: (context, state) => FlutterMapWidget(
            centerLocation: state.center,
            selectedLocation: state.selectedLocation,
            mapController: _mapController,
            onSelectLocation: context.read<LocationCubit>().selectLocation,
          ),
        ),
        PositionedDirectional(
          top: 8,
          end: 8,
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            elevation: 2,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: labels.translate(AppLanguageKeys.mapZoomIn),
                  onPressed: () => _zoomBy(1),
                  icon: const Icon(Icons.add),
                ),
                IconButton(
                  tooltip: labels.translate(AppLanguageKeys.mapZoomOut),
                  onPressed: () => _zoomBy(-1),
                  icon: const Icon(Icons.remove),
                ),
                IconButton(
                  tooltip:
                      labels.translate(AppLanguageKeys.selectCurrentLocation),
                  onPressed: _isLocating ? null : _selectDeviceLocation,
                  icon: _isLocating
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.my_location),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
