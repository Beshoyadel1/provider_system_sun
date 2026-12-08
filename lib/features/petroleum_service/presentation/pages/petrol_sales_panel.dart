import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sun_web_system/core/api/api_json.dart';
import 'package:sun_web_system/core/api/dio_function/api_constants.dart';
import 'package:sun_web_system/core/api/dio_function/dio_controller.dart';
import 'package:sun_web_system/core/language/language_cubit/language_cubit.dart';
import 'package:sun_web_system/core/pages_widgets/general_widgets/sales_area_chart.dart';
import 'package:sun_web_system/core/theming/auth_local_storage.dart';
import 'package:sun_web_system/core/theming/colors.dart';
import 'package:sun_web_system/features/dashboard_page/data/datasource/dashboard_service_chart_repository.dart';
import 'package:sun_web_system/features/dashboard_page/data/model/get_provider_orders_sales_model/get_provider_orders_sales_model.dart';
import 'package:sun_web_system/features/dashboard_page/data/request/get_provider_service_statistics_request/get_provider_service_statistics_request.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

class PetrolSalesPanel extends StatefulWidget {
  const PetrolSalesPanel({super.key, required this.branchId});

  final int branchId;

  @override
  State<PetrolSalesPanel> createState() => _PetrolSalesPanelState();
}

class _PetrolSalesPanelState extends State<PetrolSalesPanel> {
  DateTimeRange? _period;
  late Future<List<DataPoint>> _sales = _loadSales();
  late Future<List<Map<String, dynamic>>> _branchSales = _loadBranchSales();

  String _t(String ar, String en) =>
      LanguageCubit.localizedValue(context, ar, en);

  Future<GetProviderServiceStatisticsRequest> _request() async {
    final period = _period;
    final branchId = widget.branchId;
    final id = (await AuthLocalStorage.getUser())?.userid;
    if (id == null || id <= 0) throw StateError('Provider session unavailable');
    final dateFormat = DateFormat('yyyy-MM-dd');
    return GetProviderServiceStatisticsRequest(
      providerId: id,
      branchId: branchId,
      startDate: period == null ? null : dateFormat.format(period.start),
      endDate: period == null ? null : dateFormat.format(period.end),
    );
  }

  Future<List<DataPoint>> _loadSales() async => getDashboardServiceChart(
        serviceId: MainCategoryConstants.petrolMainID,
        request: await _request(),
      );

  Future<List<Map<String, dynamic>>> _loadBranchSales() async {
    final request = await _request();
    final response = await Network.postDataWithQuery(
      request.toJson(),
      ApiLink.getProviderPetrolBranchesSales,
    );
    final body = response.data;
    if (body is Map && body['success'] == true && body['data'] is List) {
      return (body['data'] as List)
          .whereType<Map>()
          .map(ApiJson.object)
          .toList();
    }
    throw const FormatException('Invalid branch sales response');
  }

  void _setPeriod(DateTimeRange? period) => setState(() {
        _period = period;
        _sales = _loadSales();
        if (widget.branchId <= 0) _branchSales = _loadBranchSales();
      });

  Future<void> _changePeriod() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final period = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2018),
      lastDate: today,
      initialDateRange: _period,
    );
    if (!mounted || period == null) return;
    _setPeriod(period);
  }

  Widget _branchComparison() => FutureBuilder(
        future: _branchSales,
        builder: (_, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const LinearProgressIndicator();
          }
          if (snapshot.hasError) {
            return TextButton(
              onPressed: () =>
                  setState(() => _branchSales = _loadBranchSales()),
              child: Text(_t('تعذر تحميل مقارنة الفروع. إعادة المحاولة',
                  'Unable to load branch sales. Retry')),
            );
          }
          final branches = <DataPoint>[];
          for (final row in snapshot.requireData) {
            final amount = double.tryParse('${row['sales']}');
            if (amount == null || !amount.isFinite) continue;
            final name = LanguageCubit.localizedValue(
              context,
              row['branchName'] is String ? row['branchName'] : null,
              row['branchLatinName'] is String ? row['branchLatinName'] : null,
            );
            branches.add(DataPoint(
              label: name.isEmpty ? '#${row['branchId']}' : name,
              value: amount,
            ));
          }
          if (branches.isEmpty) {
            return Text(_t('لا توجد مبيعات للفروع في الفترة',
                'No branch sales for this period'));
          }
          return SizedBox(
            height: 250,
            child: SfCartesianChart(
              primaryXAxis: const CategoryAxis(labelRotation: -35),
              primaryYAxis: NumericAxis(numberFormat: NumberFormat.compact()),
              tooltipBehavior: TooltipBehavior(enable: true),
              series: [
                ColumnSeries<DataPoint, String>(
                  dataSource: branches,
                  xValueMapper: (point, _) => point.label,
                  yValueMapper: (point, _) => point.value,
                  color: AppColors.orangeColor,
                ),
              ],
            ),
          );
        },
      );

  @override
  Widget build(BuildContext context) => Card(
        color: AppColors.whiteColor,
        elevation: 0,
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Text(
                widget.branchId > 0
                    ? _t('مبيعات الوقود للفرع', 'Branch fuel sales')
                    : _t('مبيعات الوقود لكل الفروع',
                        'Fuel sales across all branches'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Wrap(spacing: 8, children: [
                OutlinedButton.icon(
                  onPressed: _changePeriod,
                  icon: const Icon(Icons.calendar_today_outlined, size: 16),
                  label: Text(_period == null
                      ? _t('الفترة', 'Date range')
                      : '${DateFormat('dd/MM/yyyy').format(_period!.start)} – '
                          '${DateFormat('dd/MM/yyyy').format(_period!.end)}'),
                ),
                if (_period != null)
                  IconButton(
                    tooltip: _t('مسح الفترة', 'Clear date range'),
                    onPressed: () => _setPeriod(null),
                    icon: const Icon(Icons.close),
                  ),
              ]),
              if (widget.branchId <= 0) ...[
                Text(_t('المبيعات حسب الفرع', 'Sales by branch'),
                    style: Theme.of(context).textTheme.titleSmall),
                _branchComparison(),
              ],
              FutureBuilder(
                future: _sales,
                builder: (_, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const LinearProgressIndicator();
                  }
                  if (snapshot.hasError) {
                    return TextButton(
                      onPressed: () => setState(() => _sales = _loadSales()),
                      child: Text(_t('تعذر تحميل المبيعات. إعادة المحاولة',
                          'Unable to load sales. Retry')),
                    );
                  }
                  final points = snapshot.requireData;
                  if (points.isEmpty) {
                    return Text(_t('لا توجد مبيعات في الفترة',
                        'No sales for this period'));
                  }
                  return SizedBox(
                    height: 250,
                    child: SalesAreaChart(
                      points: points
                          .map((p) => SalesChartPoint(p.label, p.value))
                          .toList(),
                      color: AppColors.orangeColor,
                      valueSuffix: _t('ر.س', 'SAR'),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      );
}
