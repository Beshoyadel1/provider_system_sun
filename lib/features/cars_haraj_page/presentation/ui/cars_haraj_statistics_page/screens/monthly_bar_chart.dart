import 'package:flutter/material.dart';
import 'package:sun_web_system/core/language/language_constant.dart';
import '../../car_haraj_orders_page/screens/bar_chart_data_widget.dart';
import 'haraj_summary.dart';

class MonthlyBarChart extends StatelessWidget {
  const MonthlyBarChart({super.key});

  @override
  Widget build(BuildContext context) => HarajPanel(
        title: AppLanguageKeys.carMarketSales,
        icon: Icons.bar_chart_rounded,
        child: HarajDataView(
            load: loadMonthlySales,
            builder: (sales) => sales.every((sale) => sale.value == 0)
                ? const HarajNotice(
                    Icons.bar_chart_outlined, AppLanguageKeys.harajNoSales)
                : BarChartDataWidget(sales: sales)),
      );
}
