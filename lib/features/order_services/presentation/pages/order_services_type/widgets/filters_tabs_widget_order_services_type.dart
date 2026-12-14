import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../../../../../features/cars_haraj_page/data/model/filter_orders_model/filter_orders_model.dart';
import '../../../../../../../../../features/cars_haraj_page/data/model/internal_orders_filter/internal_orders_filter.dart';
import '../../../../../../../../../features/internal_services/presentation/cubit/get_provider_internal_order/get_provider_internal_order_state.dart';
import '../../../../../../../../../features/internal_services/presentation/cubit/tabs_cubit/tabs_cubit.dart';
import '../../../../../../../../../features/order_services/presentation/pages/order_services_type/widgets/filter_design_order_services_type.dart';
import '../../../../../../../core/theming/colors.dart';
import '../../../../../../../core/theming/text_styles.dart';

class FiltersTabsWidgetOrderServicesType extends StatefulWidget {
  final int serviceId, branchId;
  final List<filterOrdersModel> filterOptions;

  const FiltersTabsWidgetOrderServicesType({
    super.key,
    required this.filterOptions,
    required this.serviceId,
    required this.branchId,
  });

  @override
  State<FiltersTabsWidgetOrderServicesType> createState() =>
      _FiltersTabsWidgetOrderServicesTypeState();
}

class _FiltersTabsWidgetOrderServicesTypeState
    extends State<FiltersTabsWidgetOrderServicesType>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();

    _tabController =
        TabController(length: widget.filterOptions.length, vsync: this);

    _tabController.addListener(() {
      if (_tabController.indexIsChanging) {
        final tabIndex = _tabController.index;
        context.read<TabsCubit>().changeTab(tabIndex);
        context.read<GetProviderInternalOrderCubit>().loadInternalOrders(
              serviceId: widget.serviceId,
              branchId: widget.branchId,
              orderType: mapOrderType(tabIndex),
              pageNumber: 1,
            );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TabsCubit, int>(
      builder: (context, selectedIndex) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TabBar(
              labelPadding: const EdgeInsetsDirectional.only(end: 8),
              tabAlignment: TabAlignment.start,
              controller: _tabController,
              isScrollable: true,
              indicator: const BoxDecoration(),
              dividerColor: Colors.transparent,
              overlayColor: WidgetStateColor.transparent,
              tabs: List.generate(widget.filterOptions.length, (index) {
                final isSelected = selectedIndex == index;

                return Tab(
                  height: math.max(
                    44,
                    MediaQuery.textScalerOf(context).scale(16) * 1.5 + 16,
                  ),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.orangeColor
                          : AppColors.greyColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: TextInAppWidget(
                        text: widget.filterOptions[index].text,
                        textSize: 16,
                        textColor: AppColors.whiteColor,
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: List.generate(
                  widget.filterOptions.length,
                  (index) => FilterDesignOrderServicesType(
                      serviceId: widget.serviceId, branchId: widget.branchId),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
}
