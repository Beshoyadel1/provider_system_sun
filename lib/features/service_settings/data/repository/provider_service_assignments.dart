import '../../../../core/api/dio_function/api_constants.dart';
import '../datasource/get_prov_services_datasource/get_prov_services_repository.dart';
import '../datasource/get_provider_service_packages_datasource/get_provider_service_packages_repository.dart';
import '../model/get_services_model/service_setting_model.dart';
import '../request/get_prov_services_request/get_prov_services_request.dart';
import '../request/get_provider_products_request.dart';
import '../request/get_provider_service_packages_request/get_provider_service_packages_request.dart';
import 'products_repository.dart';

Map<int, Set<int>> groupServiceIdsByCategory(
    List<ServiceSettingModel> catalog) {
  final parents = {
    for (final service in catalog)
      if ((service.id ?? 0) > 0) service.id!: service.parentId,
  };
  final categories = {
    for (final entry in parents.entries)
      if (entry.value == 0) entry.key: <int>{entry.key},
  };
  if (!parents.containsKey(CategoryConstants.petrolService)) {
    categories[MainCategoryConstants.petrolMainID]
        ?.add(CategoryConstants.petrolService);
  }
  for (final id in parents.keys) {
    final visited = <int>{};
    int? parent = id;
    while (parent != null && visited.add(parent)) {
      final category = categories[parent];
      if (category != null) {
        category.add(id);
        break;
      }
      parent = parents[parent];
    }
  }
  return categories;
}

Future<bool> hasProviderServiceAssignments({
  required int providerId,
  required int categoryId,
  required Set<int> serviceIds,
}) async {
  switch (categoryId) {
    case MainCategoryConstants.carSparePartsID:
      final products =
          await const NetworkProductsRepository().getProviderProducts(
        GetProviderProductsRequest(providerId: providerId),
      );
      return products.any((product) => product.id > 0);
    case MainCategoryConstants.servicePackagesID:
      final packages = await getProviderServicePackagesFunction(
        request: GetProviderServicePackagesRequest(
          providerId: providerId,
        ),
      );
      return packages.any((item) => item.package.id > 0);
    default:
      final results = await Future.wait(serviceIds.map((serviceId) {
        return getProvServicesFunction(
          getProvServicesRequest: GetProvServicesRequest(
            providerId: providerId,
            serviceId: serviceId,
          ),
        );
      }));
      return results.expand((items) => items).any((item) {
        final service = item.provService;
        return service.id > 0 && serviceIds.contains(service.serviceid);
      });
  }
}
