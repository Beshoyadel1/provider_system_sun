import '../../../../../core/general_models/pages_model.dart';
import '../../../../../core/utilies/map_of_all_app.dart';
import 'package:sun_web_system/features/service_settings/data/repository/provider_working_services_repository.dart';
import 'package:sun_web_system/features/service_settings/presentation/bloc/service_visibility_cubit.dart';

Iterable<PageNodeModel> visibleStoreSections(ServiceVisibilityState state) =>
    appPages.where((page) {
      final serviceId = page.number == PagesOfAllApp.carPageNumber
          ? ProviderWorkingServices.harageServiceId
          : page.serviceId;
      return serviceId == null || state.isEnabled(serviceId);
    });

PageNodeModel? findPageByNumber(int pageNumber, Iterable<PageNodeModel> pages) {
  for (PageNodeModel page in pages) {
    if (page.number == pageNumber) {
      return page;
    }
    if (page.children.isNotEmpty) {
      final foundInChild = findPageByNumber(pageNumber, page.children);
      if (foundInChild != null) {
        return foundInChild;
      }
    }
  }
  return null;
}
