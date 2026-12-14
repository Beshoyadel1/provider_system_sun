import 'package:sun_web_system/core/language/localized_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sun_web_system/core/cubit/app_cubit/app_cubit.dart';
import 'package:sun_web_system/core/language/language_constant.dart';
import 'package:sun_web_system/core/setup_git_it.dart';
import 'package:sun_web_system/core/theming/colors.dart';
import 'package:sun_web_system/features/service_settings/presentation/bloc/cubit/service_settings_cubit/service_settings_cubit.dart';
import 'package:sun_web_system/features/service_settings/presentation/bloc/cubit/service_settings_cubit/service_settings_state.dart';
import 'package:sun_web_system/features/service_settings/presentation/bloc/service_settings_helper/service_settings_helper.dart';
import 'package:sun_web_system/features/service_settings/presentation/bloc/service_visibility_cubit.dart';
import 'package:sun_web_system/features/service_settings/presentation/custom_widget/container_in_data_container_in_list_data_first_screen_service_setting_widget.dart';
import 'package:sun_web_system/features/store_page/presentation/bloc/facility_cubit/facility_tab_cubit/facility_tab_cubit.dart';

class DataContainerInListDataFirstScreenServiceSetting extends StatelessWidget {
  const DataContainerInListDataFirstScreenServiceSetting({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(15.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BlocBuilder<ServiceSettingsCubit, ServiceSettingsState>(
            buildWhen: (previous, current) =>
                current is ServiceSettingsLoading ||
                current is ServiceSettingsSuccess ||
                current is ServiceSettingsError,
            builder: (context, state) {
              if (state is ServiceSettingsLoading) {
                return const Center(child: CircularProgressIndicator());
              }

              if (state is ServiceSettingsError) {
                return LocalizedText(state.message);
              }
              if (state is ServiceSettingsSuccess) {
                return BlocBuilder<ServiceVisibilityCubit,
                    ServiceVisibilityState>(
                  bloc: getIt<ServiceVisibilityCubit>(),
                  builder: (context, visibility) {
                    if (visibility.workingServices == null) {
                      return visibility.loadFailed
                          ? TextButton(
                              style: TextButton.styleFrom(
                                  foregroundColor: AppColors.darkorangeColor),
                              onPressed:
                                  getIt<ServiceVisibilityCubit>().refresh,
                              child: const LocalizedText(
                                  AppLanguageKeys.retryLoadingServices),
                            )
                          : const Center(
                              child: CircularProgressIndicator(
                                  color: AppColors.orangeColor));
                    }
                    final services = state.services.where(
                      (service) =>
                          (service.id ?? 0) > 0 &&
                          visibility.isEnabled(service.id!),
                    );
                    if (services.isEmpty) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const LocalizedText(
                              AppLanguageKeys.serviceVisibilityNoEnabled),
                          TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.darkorangeColor,
                            ),
                            onPressed: () {
                              final navigator = Navigator.of(context);
                              final app = getIt<AppCubit>();
                              navigator.popUntil((route) => route.isFirst);
                              app.navigateToFacilityAccount(
                                tabIndex:
                                    FacilityTabCubit.serviceVisibilityTabIndex,
                              );
                            },
                            child: const LocalizedText(
                                AppLanguageKeys.serviceVisibility),
                          ),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        for (final service in services)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 15),
                            child:
                                ContainerInDataContainerInListDataFirstScreenServiceSettingWidget(
                              imageMemory: service.image,
                              title: service.getName(context),
                              onTap: () =>
                                  ServiceSettingsHelper.handleNavigation(
                                context,
                                service.id,
                                service.name ?? '',
                                service.image,
                                service.latinName,
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                );
              }

              return const SizedBox();
            },
          ),
        ],
      ),
    );
  }
}
