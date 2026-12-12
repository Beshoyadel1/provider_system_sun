import 'package:dio/dio.dart';
import 'package:sun_web_system/core/api/api_result.dart';
import '../../model/get_services_model/service_setting_model.dart';
import '../../../../../core/api/dio_function/api_constants.dart';
import '../../../../../core/api/dio_function/dio_controller.dart';
import '../../../../../core/api/dio_function/failures.dart';

Future<List<ServiceSettingModel>> getServicesFunction() async {
  try {
    final response = await Network.getData(ApiLink.getServices);
    ApiResult.requireSuccess(response);

    final List data = response.data['data'] ?? [];

    final services = data
        .map((e) => ServiceSettingModel.fromJson(e as Map<String, dynamic>))
        .toList();
    return withFuelCategory(services);
  } catch (e) {
    throw Exception(
      e is DioException
          ? responseOfStatusCode(e.response?.statusCode)
          : e.toString(),
    );
  }
}

List<ServiceSettingModel> withFuelCategory(List<ServiceSettingModel> services) {
  if (services
      .any((service) => service.id == MainCategoryConstants.petrolMainID)) {
    return services;
  }
  return [
    ...services,
    ServiceSettingModel(
      id: MainCategoryConstants.petrolMainID,
      parentId: 0,
      name: 'الوقود',
      latinName: 'Fuel',
    ),
  ];
}
