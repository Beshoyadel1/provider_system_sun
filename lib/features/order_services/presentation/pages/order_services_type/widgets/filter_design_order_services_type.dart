import 'package:sun_web_system/core/language/localized_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sun_web_system/core/api/dio_function/api_constants.dart';
import 'package:sun_web_system/features/petroleum_service/presentation/pages/petrol_order_row.dart';
import '../../../../../../../../../core/theming/colors.dart';
import '../../../../../../../../../core/theming/text_styles.dart';
import '../../../../../../../../../features/cars_haraj_page/data/model/internal_orders_filter/internal_orders_filter.dart';
import '../../../../../../../../../features/internal_services/presentation/cubit/get_provider_internal_order/get_provider_internal_order_cubit.dart';
import '../../../../../../../../../features/internal_services/presentation/cubit/get_provider_internal_order/get_provider_internal_order_state.dart';
import '../../../../../../../../../features/internal_services/presentation/cubit/order_funcations/order_functions.dart';
import '../../../../../../../../../features/internal_services/presentation/cubit/tabs_cubit/tabs_cubit.dart';
import '../../../../../../../../../features/internal_services/presentation/pages/internal_orders/custom_widget/Container_of_second_part_data_container_in_list_data_first_screen_internal_orders_widget.dart';
import '../../../../../../../../../features/spare_parts/presentation/custom_widget/app_pagination.dart';
import '../../../../../../../core/theming/assets.dart';
import '../../../../../../../core/language/language_constant.dart';

class FilterDesignOrderServicesType extends StatelessWidget {
  final int serviceId,branchId;
  const FilterDesignOrderServicesType({
    super.key,
    required this.serviceId,
    required this.branchId
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<GetProviderInternalOrderCubit,
        GetProviderInternalOrderState>(
      builder: (context, state) {
        if (state is GetProviderInternalOrderLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (state is GetProviderInternalOrderError) {
          return Center(child: LocalizedText(state.message));
        }

        if (state is GetProviderInternalOrderSuccess) {
          final orders = state.orders;
          if (state.orders.isEmpty) {
            return const Center(
              child: TextInAppWidget(
                text: AppLanguageKeys.empty,
                textSize: 15,
                textColor: AppColors.greyColor,
              ),
            );
          }
          return Column(
            children: [
              Expanded(
                child: ListView.separated(
                  itemCount: orders.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 5),
                  itemBuilder: (context, index) {
                    final order = orders[index];
                    if (serviceId == MainCategoryConstants.petrolMainID) {
                      return PetrolOrderRow(order: order);
                    }

                    final service = order.displayService;

                    final serviceTitle = OrderFunctions.getServiceTitle(
                      context: context,
                      service: service,
                    );

                    return ContainerOfSecondPartDataContainerInListDataFirstScreenInternalOrdersWidget(
                        imagePathPart1: service?.image,
                        titlePart1: serviceTitle,
                        subTitlePart1: '',
                        imagePathPart2: AppImageKeys.car501,
                        textCarPart2: order.branchName ?? "",
                        titlePart2: order.providerName ?? "",
                        imagePathPart3: order.providerImage,
                        titlePart3: AppLanguageKeys.name,
                        subTitlePart3: order.username ?? "",
                        status: order.orderStatus,
                        timePart5: OrderFunctions.formatDate(order.orderDate),
                        pricePart6: order.totalPrice?.toString() ?? "0",
                        order: order,
                        serviceId: null,
                    );
                  },
                ),
              ),
              AppPagination(
                currentPage: state.currentPage,
                totalPages: state.pageCount,
                onPageChanged: (page) {
                  final selectedTab = context.read<TabsCubit>().state;

                  context
                      .read<GetProviderInternalOrderCubit>()
                      .loadInternalOrders(
                        serviceId:serviceId,
                        branchId: branchId,
                        pageNumber: page,
                        orderType: mapOrderType(selectedTab),
                      );
                },
              ),
            ],
          );
        }

        return const SizedBox();
      },
    );
  }
}
