import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sun_web_system/core/api/dio_function/api_constants.dart';
import 'package:sun_web_system/features/petroleum_service/presentation/pages/petrol_sales_panel.dart';
import '../../../../../../../../../core/theming/colors.dart';
import '../../../../../../../../../core/utilies/map_of_all_app.dart';
import '../../../../../../../../../features/internal_services/presentation/cubit/loading_dashboard/loading_dashboard_cubit.dart';
import '../../../../../../../../../features/order_services/presentation/pages/order_services_statistics/screens/list_data_order_services_statistics.dart';
import '../../../../../../../../../features/order_services/presentation/pages/order_services_statistics/screens/part_two_screen_first_screen_order_services_statistics/container_order_services_statistics/container_order_services_statistics.dart';
import '../../../../../../../../../features/order_services/presentation/pages/order_services_statistics/screens/part_two_screen_first_screen_order_services_statistics/container_profits_from_ministry_of_order_services_statistics/container_profits_from_ministry_of_order_services_statistics.dart';
import '../../../../../../../../../features/order_services/presentation/pages/order_services_statistics/screens/part_two_screen_first_screen_order_services_statistics/container_rate_service_order_services_statistics/container_rate_order_services_statistics.dart';

class OrderServicesStatistics extends StatelessWidget {
  final int serviceId, branchId;
  const OrderServicesStatistics(
      {super.key, required this.serviceId, required this.branchId});

  @override
  Widget build(BuildContext context) {
    final petrol = serviceId == MainCategoryConstants.petrolMainID;
    return BlocProvider(
      create: (_) => InternalOrdersCubit()
        ..getStatistics(
          mainServiceId: serviceId,
          branchId: branchId,
        ),
      child: Scaffold(
        backgroundColor: AppColors.scaffoldColor,
        body: SafeArea(
          child: LayoutBuilder(builder: (context, constraints) {
            final isMobile =
                constraints.maxWidth <= ValuesOfAllApp.mobileWidth + 200;
            return Row(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: SingleChildScrollView(
                      child: Column(
                        spacing: 14,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (petrol && isMobile)
                            PetrolSalesPanel(branchId: branchId),
                          ListDataOrderServicesStatistics(
                            serviceId: serviceId,
                            branchId: branchId,
                            showInlineSummary: !petrol && isMobile,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (!isMobile && petrol)
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: PetrolSalesPanel(branchId: branchId),
                    ),
                  )
                else if (!isMobile)
                  const Expanded(
                    flex: 1,
                    child: Padding(
                      padding: EdgeInsets.all(10.0),
                      child: SingleChildScrollView(
                        child: SizedBox(
                          width: 500,
                          child: Column(
                            spacing: 20,
                            children: [
                              ContainerProfitsFromMinistryOfOrderServicesStatistics(),
                              ContainerOrderServicesStatistics(),
                              ContainerRateOrderServicesStatistics(),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          }),
        ),
      ),
    );
  }
}
