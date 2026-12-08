import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sun_web_system/core/api/dio_function/api_constants.dart';
import 'package:sun_web_system/core/language/language_cubit/language_cubit.dart';
import 'package:sun_web_system/core/theming/colors.dart';
import 'package:sun_web_system/features/internal_services/data/model/get_provider_orders_model/order_model.dart';
import 'package:sun_web_system/features/internal_services/presentation/cubit/order_funcations/order_functions.dart';
import 'package:sun_web_system/features/internal_services/presentation/pages/internal_orders/custom_widget/container_details_widget.dart';
import 'package:sun_web_system/features/internal_services/presentation/pages/internal_orders/custom_widget/text_with_container_status.dart';

class PetrolOrderRow extends StatelessWidget {
  const PetrolOrderRow({super.key, required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    String t(String ar, String en) =>
        LanguageCubit.localizedValue(context, ar, en);
    String value(String? text) =>
        text == null || text.trim().isEmpty ? '—' : text;
    Widget field(String label, String text) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            Text(value(text), style: Theme.of(context).textTheme.titleSmall),
          ],
        );

    final customer = switch (order.userType) {
      1 => t('فرد', 'Individual'),
      2 || 3 => t('شركة', 'Company'),
      _ => '',
    };
    final customerName = value(order.petrolCompanyName ?? order.username);
    final fuel = [
      order.petrolFuelName ??
          OrderFunctions.getServiceTitle(
            context: context,
            service: order.displayService,
          ),
      if (order.petrolLiters case final liters?) '$liters ${t('لتر', 'L')}',
      if (order.petrolPumpNo case final pump? when pump.isNotEmpty)
        '${t('مضخة', 'Pump')} $pump',
    ].where((part) => part.trim().isNotEmpty).join(' · ');
    final status = order.orderStatus ?? -1;
    final settlementLabel = switch (status) {
      OrderStatus.cancelledByUser => t('ملغاة', 'Cancelled'),
      OrderStatus.orderCompleted when order.petrolSettled == true =>
        t('مسوّاة', 'Settled'),
      OrderStatus.orderCompleted when order.petrolSettled == false =>
        t('بانتظار التسوية', 'Awaiting settlement'),
      _ => null,
    };
    final amount = order.totalPrice;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: AppColors.whiteColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AppColors.lightGreyColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Wrap(
          spacing: 20,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (order.petrolEmployeeName != null)
              field(t('العامل', 'Attendant'), value(order.petrolEmployeeName)),
            field(
                t('الفرع', 'Branch'),
                LanguageCubit.localizedValue(
                  context,
                  order.branchName,
                  order.branchLatinName,
                )),
            field(t('العميل', 'Customer'),
                customer.isEmpty ? customerName : '$customerName · $customer'),
            field(t('تاريخ التعبئة', 'Fill date'),
                OrderFunctions.formatDate(order.orderDate)),
            field(t('التعبئة', 'Fuel fill'), fuel),
            field(
                t('المبلغ', 'Amount'),
                amount == null
                    ? '—'
                    : '${NumberFormat.decimalPatternDigits(decimalDigits: 2).format(amount)} ${t('ر.س', 'SAR')}'),
            if (settlementLabel != null)
              Chip(label: Text(settlementLabel))
            else
              TextWithContainerStatus(status: status),
            SizedBox(
              width: 108,
              child: ContainerDetailsWidget(
                status: status,
                order: order,
                serviceId: MainCategoryConstants.petrolMainID,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
