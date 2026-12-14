import '../../../../core/api/api_json.dart';
import '../../../../core/api/api_result.dart';
import '../../../../core/api/dio_function/api_constants.dart';
import '../../../../core/api/dio_function/dio_controller.dart';

class ProviderWorkingServices {
  const ProviderWorkingServices({
    required this.enabledServiceIds,
  });

  // Harage has a working-services flag but no entry in the services catalog.
  static const harageServiceId = -1;

  static const _serviceFields = {
    MainCategoryConstants.maintenanceAndInternalServicesID:
        'maintenanceAndInternalServices',
    MainCategoryConstants.mobileServicesAndTransportationID: 'mobileServices',
    MainCategoryConstants.carSparePartsID: 'spareParts',
    MainCategoryConstants.servicePackagesID: 'servicePackage',
    MainCategoryConstants.petrolMainID: 'petrol',
    harageServiceId: 'harage',
  };

  final Set<int> enabledServiceIds;

  factory ProviderWorkingServices.fromJson(Map json) {
    final data = ApiJson.object(json);
    bool? flag(String key) => switch (data[key]) {
          true || 1 || 'true' || '1' => true,
          false || 0 || 'false' || '0' => false,
          _ => null,
        };
    final flags = {for (final key in _serviceFields.values) key: flag(key)};
    if (flags.containsValue(null)) {
      throw const FormatException('Missing provider working services');
    }
    return ProviderWorkingServices(
      enabledServiceIds: Set.unmodifiable({
        for (final entry in _serviceFields.entries)
          if (flags[entry.value] == true) entry.key,
      }),
    );
  }

  bool allowsService(int id) =>
      !_serviceFields.containsKey(id) || enabledServiceIds.contains(id);

  static bool supportsService(int id) => _serviceFields.containsKey(id);

  Map<String, dynamic> toUpdateJson({
    required int providerId,
    required int serviceId,
    required bool enabled,
  }) =>
      {
        'PROVID': providerId,
        for (final entry in _serviceFields.entries)
          entry.value.toUpperCase():
              entry.key == serviceId ? enabled : allowsService(entry.key),
      };
}

Future<ProviderWorkingServices> getProviderWorkingServices(
    int providerId) async {
  final response = await Network.getDataWithParams(
    {'providerId': providerId},
    ApiLink.getProviderWorkingServices,
  );
  final data = ApiResult.requireSuccess(response)['data'];
  if (data is! Map) {
    throw const FormatException('Invalid provider working services');
  }
  return ProviderWorkingServices.fromJson(data);
}

Future<ProviderWorkingServices> updateProviderWorkingService(
    int providerId, int serviceId, bool enabled) async {
  if (!ProviderWorkingServices.supportsService(serviceId)) {
    throw ArgumentError.value(serviceId, 'serviceId');
  }
  final current = await getProviderWorkingServices(providerId);
  if (current.allowsService(serviceId) == enabled) return current;
  final body = current.toUpdateJson(
      providerId: providerId, serviceId: serviceId, enabled: enabled);
  final response = await Network.putDataWithBody(
      body, ApiLink.updateProviderWorkingServices);
  final data = ApiResult.requireSuccess(response)['data'];
  final saved = ApiJson.object(body);
  if (data is Map) {
    final returned = ApiJson.object(data);
    for (final field in ProviderWorkingServices._serviceFields.values) {
      if (returned.containsKey(field)) saved[field] = returned[field];
    }
  }
  return ProviderWorkingServices.fromJson(saved);
}
