import 'package:sun_web_system/core/api/api_json.dart';
import '../../../../../../../../../features/cars_haraj_page/data/model/get_provider_harage_monthly_sales_model/harag_monthly_sale_model.dart';

class GetProviderHarageMonthlySalesResponse {
  final List<HaragMonthlySaleModel> monthlySales;

  GetProviderHarageMonthlySalesResponse({
    required this.monthlySales,
  });

  factory GetProviderHarageMonthlySalesResponse.fromJson(
      Map<String, dynamic> json) {
    json = ApiJson.object(json);

    final entries = json['data']['monthlySales'] as List<dynamic>? ?? [];
    final points = <HaragMonthlySaleModel>[];
    for (final entry in entries) {
      if (entry is num) {
        points.add(HaragMonthlySaleModel(label: '', value: entry));
      } else if (entry is Map<String, dynamic>) {
        points.add(HaragMonthlySaleModel.fromJson(entry));
      } else {
        throw const FormatException('Invalid monthlySales entry');
      }
    }
    return GetProviderHarageMonthlySalesResponse(monthlySales: points);
  }
}