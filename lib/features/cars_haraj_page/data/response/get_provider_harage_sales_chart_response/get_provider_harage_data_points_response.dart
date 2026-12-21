import 'package:sun_web_system/core/api/api_json.dart';
import '../../model/get_provider_harage_sales_chart_model/harag_data_points_model.dart';

class GetProviderHarageDataPointsResponse {
  final List<HaragDataPointsModel> dataPoints;

  GetProviderHarageDataPointsResponse({
    required this.dataPoints,
  });

  factory GetProviderHarageDataPointsResponse.fromJson(
      Map<String, dynamic> json) {
    json = ApiJson.object(json);

    final entries = json['data']['dataPoints'] as List<dynamic>? ?? [];
    final points = <HaragDataPointsModel>[];
    for (final entry in entries) {
      if (entry is num) {
        points.add(HaragDataPointsModel(label: '', value: entry));
      } else if (entry is Map<String, dynamic>) {
        points.add(HaragDataPointsModel.fromJson(entry));
      } else {
        throw const FormatException('Invalid dataPoints entry');
      }
    }
    return GetProviderHarageDataPointsResponse(dataPoints: points);
  }
}