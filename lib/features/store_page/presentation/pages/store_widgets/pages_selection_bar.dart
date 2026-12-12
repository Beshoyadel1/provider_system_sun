import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sun_web_system/features/service_settings/presentation/bloc/cubit/service_settings_cubit/service_settings_cubit.dart';
import 'package:sun_web_system/features/service_settings/presentation/bloc/cubit/service_settings_cubit/service_settings_state.dart';
import 'package:sun_web_system/features/service_settings/presentation/bloc/service_visibility_cubit.dart';
import 'package:sun_web_system/features/store_page/presentation/bloc/branch_cubit/branch_cubit.dart';
import 'package:sun_web_system/features/store_page/presentation/bloc/branch_cubit/branch_state.dart';
import '../../../../../core/cubit/app_cubit/app_cubit.dart';
import '../../../../../core/cubit/app_cubit/app_states.dart';
import '../../../../../core/setup_git_it.dart';
import '../../../../../core/utilies/map_of_all_app.dart';
import '../../../../../core/theming/assets.dart';
import '../../../../../core/theming/colors.dart';
import 'column_of_pages_widget.dart';

class PagesSelectionBar extends StatefulWidget {
  const PagesSelectionBar({super.key});

  static const double width = 256;

  @override
  State<PagesSelectionBar> createState() => _PagesSelectionBarState();
}

class _PagesSelectionBarState extends State<PagesSelectionBar> {
  final AppCubit _appCubit = getIt<AppCubit>();
  final BranchCubit _branchCubit = getIt<BranchCubit>();

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;

    final bool isMobile = size.width <= ValuesOfAllApp.mobileWidth;

    return SizedBox(
      width: PagesSelectionBar.width,
      child: ColoredBox(
        color: AppColors.orangeColor,
        child: SafeArea(
          child: SingleChildScrollView(
            primary: false,
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: isMobile || size.height < 550 ? 16 : 32,
                    horizontal: 8,
                  ),
                  child: Image.asset(
                    AppImageKeys.sarWhiteLogo,
                    height: isMobile || size.height < 550 ? 56 : 80,
                    fit: BoxFit.contain,
                  ),
                ),
                BlocBuilder<ServiceSettingsCubit, ServiceSettingsState>(
                  bloc: getIt<ServiceSettingsCubit>(),
                  builder: (context, serviceState) {
                    return BlocBuilder<BranchCubit, BranchState>(
                      bloc: _branchCubit,
                      builder: (context, branchState) {
                        return BlocBuilder<AppCubit, AppStates>(
                          bloc: _appCubit,
                          buildWhen: (previous, current) {
                            return current is ChangeSelectedPageIndexState;
                          },
                          builder: (context, appState) {
                            return BlocBuilder<ServiceVisibilityCubit,
                                ServiceVisibilityState>(
                              bloc: getIt<ServiceVisibilityCubit>(),
                              builder: (context, visibility) => Column(
                                children: [
                                  for (final page in appPages)
                                    if ((page.number !=
                                                PagesOfAllApp.carPageNumber ||
                                            visibility.workingServices
                                                    ?.harageEnabled ==
                                                true) &&
                                        (page.serviceId == null ||
                                            visibility.isEnabled(
                                                page.serviceId!))) ...[
                                      ColumnOfPagesWidget(
                                        key: ValueKey(page.number),
                                        pageNode: page,
                                        appCubit: _appCubit,
                                        isMobile: isMobile,
                                      ),
                                      if (_appCubit.selectedPageIndex !=
                                          page.number)
                                        const Divider(
                                          thickness: 1,
                                          color: AppColors.whiteColor,
                                        ),
                                    ],
                                ],
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
