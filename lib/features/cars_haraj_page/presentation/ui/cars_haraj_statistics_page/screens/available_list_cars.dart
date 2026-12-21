import 'package:sun_web_system/core/language/localized_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:sun_web_system/features/cars_haraj_page/presentation/bloc/harag_cubit/harag_cubit.dart';
import 'package:sun_web_system/features/cars_haraj_page/presentation/bloc/harag_cubit/harag_state.dart';
import 'package:sun_web_system/features/cars_haraj_page/presentation/ui/page_details_harag/page_details_harag.dart';

import '../../../../../../../../../core/language/language_constant.dart';
import '../../../../../../../../../core/pages_widgets/general_widgets/navigate_to_page_widget.dart';
import '../../../../../../../core/pages_widgets/general_widgets/custom_container.dart';
import '../../../../../../../features/cars_haraj_page/presentation/custom_widget/widget_design_list_harag.dart';

class AvailableListCars extends StatelessWidget {
  const AvailableListCars({super.key, required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HaragCubit, HaragState>(
      builder: (context, state) {
        if (state is UserHaragesLoading) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (state is UserHaragesError) {
          return Center(
            child: LocalizedText(state.message),
          );
        }

        if (state is! UserHaragesSuccess) {
          return const SizedBox();
        }

        final harages = [...?state.response?.data?.data];
        if (harages.isEmpty) {
          return Center(
              child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Column(children: [
              const CircleAvatar(
                  radius: 28,
                  backgroundColor: Color(0xffffeee3),
                  child: Icon(Icons.directions_car_outlined,
                      size: 30, color: Color(0xffc45011))),
              const SizedBox(height: 12),
              LocalizedText(AppLanguageKeys.harajEmptyCars,
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              FilledButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add),
                  label: const LocalizedText(AppLanguageKeys.harajAddFirstCar)),
            ]),
          ));
        }
        // Sort by date: newest first
        harages.sort((a, b) {
          final dateA = DateTime.tryParse(a.releaseDate ?? '');
          final dateB = DateTime.tryParse(b.releaseDate ?? '');

          if (dateA == null && dateB == null) {
            return 0;
          }

          if (dateA == null) {
            return 1;
          }

          if (dateB == null) {
            return -1;
          }

          return dateB.compareTo(dateA);
        });

        // Show only the latest 5
        final latestHarages = harages.take(3).toList();

        return CustomContainer(
          isSelected: false,
          onTap: () {},
          typeWidget: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: latestHarages.length,
            separatorBuilder: (_, __) {
              return const SizedBox(
                height: 20,
              );
            },
            itemBuilder: (context, index) {
              final harag = latestHarages[index];

              return WidgetDesignListHarag(
                isDemoData: true,
                haragId: harag.id?.toString() ?? '-',
                name: harag.user?.getName(context) ?? '-',
                nameButton: AppLanguageKeys.details,
                image: harag.car?.carImage ?? harag.user?.image,
                kilometers: harag.kilometers?.toString() ?? '0',
                isNew: harag.isNew,
                releaseDate: harag.releaseDate ?? '-',
                isSold: harag.isSold,
                sellDate: harag.sellDate ?? '-',
                onTabDetails: () async {
                  final result = await Navigator.push(
                    context,
                    NavigateToPageWidget(
                      PageDetailsHarag(
                        harageId: harag.id ?? 0,
                      ),
                    ),
                  );

                  if (result == true && context.mounted) {
                    await context.read<HaragCubit>().getUserHarages(
                          currentPage: 1,
                        );
                  }
                },
              );
            },
          ),
        );
      },
    );
  }
}
