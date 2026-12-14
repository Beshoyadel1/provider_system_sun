import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sun_web_system/features/service_settings/presentation/bloc/cubit/service_settings_cubit/service_settings_cubit.dart';
import 'package:sun_web_system/features/service_settings/presentation/bloc/cubit/service_settings_cubit/service_settings_state.dart';
import 'package:sun_web_system/features/service_settings/presentation/bloc/service_visibility_cubit.dart';
import 'package:sun_web_system/features/store_page/presentation/bloc/branch_cubit/branch_cubit.dart';
import 'package:sun_web_system/features/store_page/presentation/bloc/branch_cubit/branch_state.dart';
import 'package:sun_web_system/features/store_page/presentation/bloc/facility_cubit/facility_tab_cubit/facility_tab_cubit.dart';
import 'package:sun_web_system/features/store_page/presentation/bloc/work_time_cubit/work_time_cubit.dart';
import 'package:sun_web_system/features/store_page/presentation/bloc/work_time_cubit/work_time_state.dart';
import 'package:sun_web_system/features/store_page/domain/provider_profile_completion_status.dart';
import 'package:sun_web_system/features/store_page/presentation/pages/store_widgets/app_bar_for_page.dart';
import 'package:sun_web_system/features/store_page/presentation/pages/store_widgets/general_widgets_in_store/function_add_to_opened_pages.dart';
import 'package:sun_web_system/features/store_page/presentation/pages/store_widgets/provider_profile_completion_dialog.dart';
import 'package:sun_web_system/features/store_page/presentation/pages/store_widgets/pages_selection_bar.dart';
import 'package:sun_web_system/features/store_page/presentation/pages/store_widgets/selected_screen_widget.dart';
import '../../../../../../core/setup_git_it.dart';
import '../../../../../../core/cubit/app_cubit/app_cubit.dart';
import '../../../../../../core/cubit/app_cubit/app_states.dart';
import '../../../../../../core/utilies/map_of_all_app.dart';
import '../../../../../../core/theming/colors.dart';
import '../../../../../../../core/general_models/pages_model.dart';
import 'store_widgets/page_name_function.dart';

class StorePage extends StatefulWidget {
  const StorePage({super.key});

  @override
  State<StorePage> createState() => _StorePageState();
}

class _StorePageState extends State<StorePage> {
  final GlobalKey<ScaffoldState> _scaffoldKeyDrawer =
      GlobalKey<ScaffoldState>();

  final BranchCubit _branchCubit = getIt<BranchCubit>();
  final AppCubit _appCubit = getIt<AppCubit>();
  final ServiceVisibilityCubit _serviceVisibility =
      getIt<ServiceVisibilityCubit>();
  final UpdateWorkTimeCubit _workTimeCubit = UpdateWorkTimeCubit();
  late int _pagesBranchId;

  @override
  void initState() {
    super.initState();
    _pagesBranchId = _branchCubit.selectedBranchId;

    getPages(
      context,
      _branchCubit.selectedBranchId,
    );

    getIt<ServiceSettingsCubit>().getMainServices();
    _serviceVisibility.refresh();

    final dashboardPage = appPages.firstWhere(
      (e) => e.number == PagesOfAllApp.dashboardPageNumber,
    );

    final dashboardPageWithID = PageNodeWithIDModel(
      id: dashboardPage.number,
      name: dashboardPage.name,
      number: dashboardPage.number,
      page: dashboardPage.page,
    );

    _appCubit.selectedPageFromOpenedPagesIndex = -1;

    _appCubit.selectedPageIndex = dashboardPageWithID.id;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkBookingSetup();
    });
  }

  Future<void> _checkBookingSetup() async {
    await Future.wait([
      _branchCubit.getProviderBranches(),
      _workTimeCubit.getWorkTimes(),
    ]);

    if (!mounted ||
        _branchCubit.state is! BranchSuccess ||
        _workTimeCubit.state is! WorkTimeLoaded) {
      return;
    }

    final profileStatus = ProviderProfileCompletionStatus.fromData(
      branches: _branchCubit.branches,
      workTimes: _workTimeCubit.workTimes,
    );

    if (profileStatus.isComplete) return;

    final shouldNavigate = await showProviderProfileCompletionDialog(
      context: context,
      status: profileStatus,
    );

    if (!mounted || !shouldNavigate) return;

    final tabIndex = switch (profileStatus.destination) {
      ProviderProfileCompletionDestination.myAccount =>
        FacilityTabCubit.facilityDataTabIndex,
      ProviderProfileCompletionDestination.branches =>
        FacilityTabCubit.branchesTabIndex,
      ProviderProfileCompletionDestination.workingHours =>
        FacilityTabCubit.workingHoursTabIndex,
    };

    _appCubit.navigateToFacilityAccount(tabIndex: tabIndex);
  }

  bool _goingBack = false;
  Future<void> _goBack() async {
    if (_goingBack || !_appCubit.canGoBack) return;
    _goingBack = true;
    try {
      if (_appCubit.data.isNotEmpty) {
        await addToOpenedPages(context: context, appCubit: _appCubit);
      }
      if (mounted) _appCubit.goBack();
    } finally {
      _goingBack = false;
    }
  }

  @override
  void dispose() {
    _workTimeCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isMobile = size.width <= ValuesOfAllApp.mobileWidth;

    return MultiBlocListener(
      listeners: [
        BlocListener<ServiceVisibilityCubit, ServiceVisibilityState>(
          bloc: _serviceVisibility,
          listenWhen: (previous, current) =>
              current.workingServices != null &&
              current.workingServices != previous.workingServices,
          listener: (context, visibility) {
            final visible = visibleStoreSections(visibility).toSet();
            _appCubit.hideServicePages({
              for (final page in appPages)
                if (!visible.contains(page)) ...[
                  page.number,
                  ...page.children.map((child) => child.number),
                ],
            });
          },
        ),
        BlocListener<ServiceSettingsCubit, ServiceSettingsState>(
          bloc: getIt<ServiceSettingsCubit>(),
          listener: (context, state) {
            if (state is ServiceSettingsSuccess) {
              getPages(
                context,
                _branchCubit.selectedBranchId,
              );
            }
          },
        ),
        BlocListener<BranchCubit, BranchState>(
          bloc: _branchCubit,
          listener: (context, state) {
            final branchId = _branchCubit.selectedBranchId;
            if (_pagesBranchId != branchId) {
              _pagesBranchId = branchId;
              getPages(
                context,
                branchId,
              );

              _appCubit.changeSelectedPageIndex();
            }
          },
        ),
      ],
      child: BlocBuilder<AppCubit, AppStates>(
        bloc: _appCubit,
        buildWhen: (_, state) => state is ChangeSelectedPageIndexState,
        builder: (context, state) => PopScope(
          canPop: !_appCubit.canGoBack,
          onPopInvokedWithResult: (bool didPop, Object? result) async {
            if (didPop) return;
            if (_scaffoldKeyDrawer.currentState?.isDrawerOpen ?? false) {
              _scaffoldKeyDrawer.currentState?.closeDrawer();
              return;
            }
            await _goBack();
          },
          child: Scaffold(
            key: _scaffoldKeyDrawer,
            backgroundColor: AppColors.whiteGreyColor,
            drawer: isMobile
                ? Drawer(
                    width: math.min(PagesSelectionBar.width, size.width * .9),
                    child: const PagesSelectionBar(),
                  )
                : null,
            body: Row(
              children: [
                if (!isMobile)
                  BlocBuilder<AppCubit, AppStates>(
                    bloc: _appCubit,
                    buildWhen: (previous, current) {
                      return current is HideMenuState;
                    },
                    builder: (context, state) {
                      if (!_appCubit.isMenuOpen) {
                        return const SizedBox.shrink();
                      }

                      return const PagesSelectionBar();
                    },
                  ),
                Expanded(
                  child: Column(
                    children: [
                      AppBarForPage(
                        scaffoldKey: _scaffoldKeyDrawer,
                        onBack: _goBack,
                      ),
                      BlocBuilder<BranchCubit, BranchState>(
                        bloc: _branchCubit,
                        builder: (context, state) {
                          return KeyedSubtree(
                            key: ValueKey(
                              _appCubit.selectedPageIndex ==
                                      PagesOfAllApp.permissionsGroupPageNumber
                                  ? 'selected_screen_account'
                                  : 'selected_screen_${_branchCubit.selectedBranchId}',
                            ),
                            child: const SelectedScreenWidget(),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
