import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../../../../../core/cubit/app_cubit/app_cubit.dart';
import '../../../../../../../../../features/internal_services/presentation/cubit/loading_dashboard/loading_dashboard_cubit.dart';
import '../../../../../../../../../features/internal_services/presentation/cubit/loading_dashboard/loading_dashboard_state.dart';
import '../../../../../../../../../features/order_services/presentation/pages/order_services_statistics/screens/big_container_of_new_order_services_statistics/container_new_order_in_list_data_first_screen_order_services_statistics.dart';
import '../../../../../../../../../features/order_services/presentation/pages/order_services_statistics/screens/container_image_title_with_sub_title_order_services_statistics/first_row_with_two_container_image_and_two_text_order_services_statistics.dart';
import '../../../../../../../../../features/order_services/presentation/pages/order_services_statistics/screens/part_two_screen_first_screen_order_services_statistics/container_order_services_statistics/container_order_services_statistics.dart';
import '../../../../../../../../../features/order_services/presentation/pages/order_services_statistics/screens/part_two_screen_first_screen_order_services_statistics/container_profits_from_ministry_of_order_services_statistics/container_profits_from_ministry_of_order_services_statistics.dart';
import '../../../../../../../../../features/order_services/presentation/pages/order_services_statistics/screens/part_two_screen_first_screen_order_services_statistics/container_rate_service_order_services_statistics/container_rate_order_services_statistics.dart';

class ListDataOrderServicesStatistics extends StatelessWidget {
  final int serviceId, branchId;
  final bool showInlineSummary;
  const ListDataOrderServicesStatistics({
    super.key,
    required this.serviceId,
    required this.branchId,
    required this.showInlineSummary,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<InternalOrdersCubit, InternalOrdersState>(
      builder: (context, state) {
        return Column(
          spacing: 10,
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            const FirstRowWithTwoContainerImageAndTwoTextOrderServicesStatistics(),
            ContainerNewOrderInListDataFirstScreenOrderServicesStatistics(
                onTap: () {
                  AppCubit.get(context).navigateToPage(serviceId + 10);
                },
                serviceId: serviceId,
                branchId: branchId),
            if (showInlineSummary)
              LayoutBuilder(
                builder: (context, constraints) => Column(
                  spacing: 10,
                  children: [
                    if (constraints.maxWidth > 720)
                      const Row(
                        spacing: 10,
                        children: [
                          Expanded(
                              child:
                                  ContainerProfitsFromMinistryOfOrderServicesStatistics()),
                          Expanded(
                              child: ContainerRateOrderServicesStatistics()),
                        ],
                      )
                    else ...[
                      const ContainerProfitsFromMinistryOfOrderServicesStatistics(),
                      const ContainerRateOrderServicesStatistics(),
                    ],
                    const ContainerOrderServicesStatistics(),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
