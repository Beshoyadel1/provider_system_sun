import 'package:sun_web_system/core/api/api_json.dart';
import 'package:dio/dio.dart';
import '../../../../../../../../../features/cars_haraj_page/data/model/get_provider_harage_sold_cars_by_type_model/get_provider_harage_sold_cars_by_type_model.dart';
import '../../request/get_provider_harage_sold_cars_by_type_request/get_provider_harage_sold_cars_by_type_request.dart';
import '../../../../../core/api/dio_function/api_constants.dart';
import '../../../../../core/api/dio_function/dio_controller.dart';
import '../../../../../core/api/dio_function/failures.dart';

Future<GetProviderHarageSoldCarsByTypeModel?>
getProviderHarageSoldCarsByTypeFunction({
  required GetProviderHarageSoldCarsByTypeRequest
  getProviderHarageSoldCarsByTypeRequest,
}) async {
  try {
    final response = await Network.postDataWithQuery(
      getProviderHarageSoldCarsByTypeRequest.toJson(),
      ApiLink.getProviderHarageSoldCarsByType,
    );

    final responseData = ApiJson.object(response.data as Map);

    final bool success =
        responseData['success'] ?? false;

    if (!success) {
      throw Exception(
        responseData['message'] ??
            'Something went wrong',
      );
    }

    return GetProviderHarageSoldCarsByTypeModel.fromJson(
      responseData,
    );
  } catch (e) {
    if (e is DioException) {
      throw Exception(
        responseOfStatusCode(
          e.response?.statusCode,
        ),
      );
    }

    rethrow;
  }
}