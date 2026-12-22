import 'package:flutter/material.dart';
import '../../../../../../../../../core/cubit/app_cubit/app_cubit.dart';
import '../../../../../../../../../core/utilies/map_of_all_app.dart';
import 'available_list_cars.dart';
import '../../../../../../../../../features/internal_services/presentation/pages/internal_orders/first_screen_internal_orders/screens/big_container_of_new_orders/Container_view_all_in_first_row_in_data_container_in_list_data_first_screen_internal_orders.dart';
import '../../../../../../../core/language/language_constant.dart';
import 'package:sun_web_system/features/dashboard_page/presentation/widgets/dashboard_widgets.dart';
import '../../../../../../../core/theming/text_styles.dart';

class ListOfCars extends StatelessWidget {
  const ListOfCars({super.key, required this.onAdd});
  final VoidCallback onAdd;
  @override
  Widget build(BuildContext context) {
    return DashboardPanel(child: Column(
        spacing: 20,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10.0),
            child: SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextInAppWidget(
                        text: AppLanguageKeys.carList,
                        textSize: 20,
                      ),
                      TextInAppWidget(
                        text: AppLanguageKeys.availableCarsShortList,
                        textSize: 16,
                      ),
                    ],
                  ),
                  ContainerViewAllInFirstRowInDataContainerInListDataFirstScreenInternalOrders(
                    onTap: () {
                      AppCubit.get(context).navigateToPage(
                        PagesOfAllApp.carHarajOrdersPageNumber,
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          Expanded(
              child: Center(
                  child: SingleChildScrollView(
                      child: AvailableListCars(onAdd: onAdd)))),
        ],
      ),
    );
  }
}
