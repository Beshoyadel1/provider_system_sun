import 'package:sun_web_system/core/setup_git_it.dart';
import 'package:sun_web_system/features/store_page/presentation/bloc/branch_cubit/branch_cubit.dart';
import 'package:flutter/material.dart';
import 'package:sun_web_system/core/language/language_constant.dart';
import 'package:sun_web_system/core/language/localized_text.dart';
import 'package:sun_web_system/core/theming/colors.dart';
import 'package:sun_web_system/core/theming/auth_local_storage.dart';
import 'package:sun_web_system/features/dashboard_page/presentation/widgets/dashboard_widgets.dart';
import '../../../../data/datasource/get_provider_harage_monthly_sales_datasource/get_provider_harage_monthly_sales_repository.dart';
import '../../../../data/datasource/get_provider_harage_sold_cars_by_type_datasource/get_provider_harage_sold_cars_by_type_repository.dart';
import '../../../../data/request/get_provider_harage_monthly_sales_request/get_provider_harage_monthly_sales_request.dart';
import '../../../../data/request/get_provider_harage_sold_cars_by_type_request/get_provider_harage_sold_cars_by_type_request.dart';
import '../../../../data/model/get_provider_harage_monthly_sales_model/harag_monthly_sale_model.dart';
import '../../../../data/model/get_provider_harage_sold_cars_by_type_model/get_provider_harage_sold_cars_by_type_model.dart';

Future<int> _providerId() async {
  final user = await AuthLocalStorage.getUser();
  final id = user?.userid;
  if (id == null || id <= 0) throw Exception(AppLanguageKeys.unauthorizedError);
  return id;
}

Future<List<HaragMonthlySaleModel>> loadMonthlySales() async {
  final result = await getProviderHarageMonthlySalesFunction(
      getProviderHarageMonthlySalesRequest:
          GetProviderHarageMonthlySalesRequest(
              providerId: await _providerId(), branchId: getIt<BranchCubit>().selectedBranchId));
  if (result == null) throw StateError('Missing monthly sales');
  return result.monthlySales;
}

Future<GetProviderHarageSoldCarsByTypeModel> _loadSoldCounts() async {
  final result = await getProviderHarageSoldCarsByTypeFunction(
      getProviderHarageSoldCarsByTypeRequest:
          GetProviderHarageSoldCarsByTypeRequest(
              providerId: await _providerId(), branchId: getIt<BranchCubit>().selectedBranchId));
  if (result == null) throw StateError('Missing sold car counts');
  return result;
}

class HarajDataView<T> extends StatefulWidget {
  const HarajDataView({super.key, required this.load, required this.builder});
  final Future<T> Function() load;
  final Widget Function(T) builder;
  @override
  State<HarajDataView<T>> createState() => _HarajDataViewState<T>();
}

class _HarajDataViewState<T> extends State<HarajDataView<T>> {
  late Future<T> data = widget.load();
  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
      future: data,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done)
          return const DashboardFeedback(loading: true);
        if (snapshot.hasError || !snapshot.hasData) {
          // Repositories surface the API validation message or a localized HTTP error.
          final error = snapshot.error;
          final detail = error is Exception
              ? error.toString().replaceFirst('Exception: ', '').trim()
              : '';
          return DashboardFeedback(
              message: detail.isEmpty ? null : detail,
              failed: true,
              onRetry: () => setState(() {
                    data = widget.load();
                  }));
        }
        return widget.builder(snapshot.requireData);
      });
}

class HarajPanel extends StatelessWidget {
  const HarajPanel(
      {super.key,
      required this.title,
      required this.icon,
      required this.child});
  final String title;
  final IconData icon;
  final Widget child;
  @override
  Widget build(BuildContext context) => DashboardPanel(
          child: Column(children: [
        Row(children: [
          Icon(icon, color: AppColors.orangeColor),
          const SizedBox(width: 8),
          Expanded(child: DashboardTitle(title))
        ]),
        const Divider(height: 28, color: AppColors.cardStroke),
        Expanded(child: child),
      ]));
}

class HarajNotice extends StatelessWidget {
  const HarajNotice(this.icon, this.message, {super.key});
  final IconData icon;
  final String message;
  @override
  Widget build(BuildContext context) => Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        CircleAvatar(
            radius: 26,
            backgroundColor: AppColors.orangeColor.withValues(alpha: .1),
            child: Icon(icon, color: AppColors.darkorangeColor)),
        const SizedBox(height: 12),
        LocalizedText(message, textAlign: TextAlign.center),
      ]));
}

class HarajSoldSummary extends StatelessWidget {
  const HarajSoldSummary({super.key});
  @override
  Widget build(BuildContext context) => HarajPanel(
        title: AppLanguageKeys.harajSoldStats,
        icon: Icons.directions_car_outlined,
        child: HarajDataView(
            load: _loadSoldCounts,
            builder: (counts) => Center(
                    child: Row(children: [
                  Expanded(
                      child:
                          _Count(AppLanguageKeys.newCars, counts.newCarsCount)),
                  Expanded(
                      child: _Count(
                          AppLanguageKeys.usedCars, counts.usedCarsCount)),
                ]))),
      );
}

class _Count extends StatelessWidget {
  const _Count(this.label, this.count);
  final String label;
  final int count;
  @override
  Widget build(BuildContext context) =>
      Column(mainAxisSize: MainAxisSize.min, children: [
        Text('$count',
            style: Theme.of(context)
                .textTheme
                .headlineMedium
                ?.copyWith(color: AppColors.darkorangeColor)),
        LocalizedText(label, textAlign: TextAlign.center),
      ]);
}

class HarajProfitPanel extends StatelessWidget {
  const HarajProfitPanel({super.key});
  @override
  Widget build(BuildContext context) => const HarajPanel(
        title: AppLanguageKeys.harajProfit,
        icon: Icons.account_balance_wallet_outlined,
        child: HarajNotice(Icons.account_balance_wallet_outlined,
            AppLanguageKeys.harajProfitUnavailable),
      );
}
