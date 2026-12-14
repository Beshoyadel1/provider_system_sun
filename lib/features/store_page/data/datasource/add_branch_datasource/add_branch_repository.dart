import 'package:dio/dio.dart';
import '../../../../../core/api/api_result.dart';
import '../../../../../core/api/dio_function/api_constants.dart';
import '../../../../../core/api/dio_function/dio_controller.dart';
import '../../../../../core/api/dio_function/failures.dart';

Future<void> addBranchFunction({
  required Map<String, dynamic> body,
}) async {
  try {
    final response = await Network.postDataWithBody(
      body,
      ApiLink.addBranch,
    );

    ApiResult.requireSuccess(response);
  } on DioException catch (error) {
    final data = error.response?.data;
    final message = data is Map ? data['message']?.toString() : null;
    throw Exception(
      message ?? responseOfStatusCode(error.response?.statusCode),
    );
  }
}
