import 'dart:math' as math;
import 'screens/haraj_summary.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../../../../../features/cars_haraj_page/presentation/bloc/harag_cubit/harag_cubit.dart';
import '../../../../../../../../core/theming/colors.dart';
import 'screens/create_harag_dialog.dart';
import 'screens/list_of_cars.dart';
import 'screens/monthly_bar_chart.dart';

class CarsHarajStatisticsPage extends StatelessWidget {
  const CarsHarajStatisticsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => HaragCubit()..getUserHarages(currentPage: 1),
      child: Builder(builder: (context) {
        Future<void> addCar() async {
          final result = await showDialog(
            context: context,
            builder: (_) => BlocProvider(
              create: (_) => HaragCubit(),
              child: const CreateHaragDialog(),
            ),
          );

          if (context.mounted && result == true) {
            await context.read<HaragCubit>().getUserHarages(currentPage: 1);
          }
        }

        return Scaffold(
          backgroundColor: AppColors.scaffoldColor,
          body: Theme(
            data: Theme.of(context).copyWith(
              colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: AppColors.orangeColor, onPrimary: Colors.white),
            ),
            child: SafeArea(
              minimum: const EdgeInsets.all(16),
              child: LayoutBuilder(builder: (context, constraints) {
                const gap = 12.0;
                final list = ListOfCars(onAdd: addCar);
                if (constraints.maxWidth < 850) {
                  return ListView(
                      padding: const EdgeInsets.only(bottom: 72),
                      children: [
                        SizedBox(height: 340, child: list),
                        const SizedBox(height: gap),
                        const SizedBox(height: 340, child: MonthlyBarChart()),
                        const SizedBox(height: gap),
                        const SizedBox(height: 230, child: HarajSoldSummary()),
                        const SizedBox(height: gap),
                        const SizedBox(height: 290, child: HarajProfitPanel()),
                      ]);
                }
                final height = math.max(600.0, constraints.maxHeight);
                return SingleChildScrollView(
                    child: SizedBox(
                  height: height,
                  child: Row(spacing: gap, children: [
                    Expanded(
                        flex: 2,
                        child: Column(spacing: gap, children: [
                          Expanded(child: list),
                          const Expanded(child: MonthlyBarChart()),
                        ])),
                    const Expanded(
                        child: Column(spacing: gap, children: [
                      Expanded(flex: 2, child: HarajSoldSummary()),
                      Expanded(flex: 3, child: HarajProfitPanel()),
                    ])),
                  ]),
                ));
              }),
            ),
          ),
          floatingActionButton: FloatingActionButton(
            backgroundColor: AppColors.orangeColor,
            onPressed: addCar,
            child: const Icon(Icons.add, color: Colors.white),
          ),
        );
      }),
    );
  }
}
