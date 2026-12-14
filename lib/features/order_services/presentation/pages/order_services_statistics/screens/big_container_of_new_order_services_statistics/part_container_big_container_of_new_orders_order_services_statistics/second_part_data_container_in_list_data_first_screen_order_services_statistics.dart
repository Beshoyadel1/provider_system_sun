import 'package:sun_web_system/core/language/localized_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sun_web_system/features/petroleum_service/presentation/pages/petrol_order_row.dart';
import '../../../../../../../../../core/api/dio_function/api_constants.dart';
import '../../../../../../../../../core/language/language_constant.dart';
import '../../../../../../../../../core/theming/assets.dart';
import '../../../../../../../../../core/theming/colors.dart';
import '../../../../../../../../../core/theming/text_styles.dart';
import '../../../../../../../../../features/internal_services/presentation/cubit/get_provider_internal_order/get_provider_internal_order_cubit.dart';
import '../../../../../../../../../features/internal_services/presentation/cubit/get_provider_internal_order/get_provider_internal_order_state.dart';
import '../../../../../../../../../features/internal_services/presentation/cubit/order_funcations/order_functions.dart';
import '../../../../../../../../../features/internal_services/presentation/pages/internal_orders/custom_widget/Container_of_second_part_data_container_in_list_data_first_screen_internal_orders_widget.dart';
import '../../../../../../../../../features/order_status_design/presentation/cubit/order_status_cubit/order_status_cubit.dart';
import '../../../../../../../../../features/order_status_design/presentation/cubit/order_status_cubit/order_status_state.dart';

class SecondPartDataContainerInListDataFirstScreenOrderServicesStatistics
    extends StatefulWidget {
  final int serviceId;
  final int branchId;
  const SecondPartDataContainerInListDataFirstScreenOrderServicesStatistics({
    super.key,
    required this.serviceId,
    required this.branchId
  });

  @override
  State<SecondPartDataContainerInListDataFirstScreenOrderServicesStatistics>
  createState() =>
      _SecondPartDataContainerInListDataFirstScreenOrderServicesStatisticsState();
}

class _SecondPartDataContainerInListDataFirstScreenOrderServicesStatisticsState extends State<SecondPartDataContainerInListDataFirstScreenOrderServicesStatistics> {



  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) =>
            GetProviderInternalOrderCubit()
              ..loadInternalOrders(
                serviceId: widget.serviceId,
                branchId:widget.branchId,
                pageNumber: 1
              ),
          ),
          BlocProvider(
            create: (_) => OrderStatusCubit(),
          ),
        ],
        child: BlocListener<OrderStatusCubit, OrderStatusState>(
          listener: (context, state) {
            if (state is OrderStatusSuccess) {
              context.read<GetProviderInternalOrderCubit>().reload();
            }
          },
          child: BlocBuilder<GetProviderInternalOrderCubit,
              GetProviderInternalOrderState>(
            builder: (context, state) {
              if (state is GetProviderInternalOrderLoading) {
                return const Center(child: CircularProgressIndicator());
              }

              if (state is GetProviderInternalOrderSuccess) {
                final orders = state.orders;
                final petrol = widget.serviceId == MainCategoryConstants.petrolMainID;
                if (state.orders.isEmpty) {
                  return const Center(
                    child:  TextInAppWidget(
                      text: AppLanguageKeys.empty,
                      textSize: 15,
                      textColor: AppColors.greyColor,
                    ),
                  );
                }
                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: petrol ? orders.take(6).length : orders.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 5),
                  itemBuilder: (context, index) {
                    final order = orders[index];
                    if (petrol) return PetrolOrderRow(order: order);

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
                      serviceId:null,
                      id: order.id.toString(),
                    );
                  },
                );
              }

              if (state is GetProviderInternalOrderError) {
                return Center(child: LocalizedText(state.message));
              }

              return const SizedBox();
            },
          ),
        )
    );
  }
}
