import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sun_web_system/core/api/dio_function/api_constants.dart';
import 'package:sun_web_system/core/language/language_constant.dart';
import 'package:sun_web_system/core/language/localized_text.dart';
import 'package:sun_web_system/core/setup_git_it.dart';
import 'package:sun_web_system/core/theming/colors.dart';
import 'package:sun_web_system/core/theming/fonts.dart';
import 'package:sun_web_system/features/service_settings/data/repository/provider_working_services_repository.dart';
import 'package:sun_web_system/features/service_settings/presentation/bloc/cubit/service_settings_cubit/service_settings_cubit.dart';
import 'package:sun_web_system/features/service_settings/presentation/bloc/cubit/service_settings_cubit/service_settings_state.dart';
import 'package:sun_web_system/features/service_settings/presentation/bloc/service_visibility_cubit.dart';

class ServiceVisibilityContent extends StatelessWidget {
  const ServiceVisibilityContent({super.key});

  @override
  Widget build(BuildContext context) {
    final catalog = getIt<ServiceSettingsCubit>();
    final visibility = getIt<ServiceVisibilityCubit>();
    const textStyle = TextStyle(
      color: AppColors.darkColor,
      fontFamily: AppFonts.readexProFontFamily,
      fontSize: 14,
    );
    const progress = LinearProgressIndicator(color: AppColors.orangeColor);
    final buttonStyle = TextButton.styleFrom(
      foregroundColor: AppColors.darkorangeColor,
      textStyle: textStyle,
    );
    return BlocBuilder<ServiceSettingsCubit, ServiceSettingsState>(
      bloc: catalog,
      builder: (context, catalogState) {
        if (catalogState is ServiceSettingsError) {
          return TextButton(
            style: buttonStyle,
            onPressed: catalog.getMainServices,
            child: const LocalizedText(AppLanguageKeys.retryLoadingServices),
          );
        }
        return BlocBuilder<ServiceVisibilityCubit, ServiceVisibilityState>(
          bloc: visibility,
          builder: (context, state) {
            if (catalogState is ServiceSettingsLoading ||
                (state.workingServices == null && !state.loadFailed)) {
              return progress;
            }
            final services = catalog.allMainServices.where((service) =>
                ProviderWorkingServices.supportsService(service.id ?? 0));
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LocalizedText(AppLanguageKeys.serviceVisibilityScope,
                    style: textStyle),
                if (state.loading || state.saving) progress,
                if (state.workingServices != null)
                  for (final service in services)
                    CheckboxListTile(
                      key: ValueKey(service.id),
                      contentPadding: EdgeInsets.zero,
                      fillColor: WidgetStateProperty.resolveWith((states) {
                        if (!states.contains(WidgetState.selected)) return null;
                        return states.contains(WidgetState.disabled)
                            ? AppColors.darkGreyColor
                            : AppColors.darkorangeColor;
                      }),
                      checkColor: AppColors.whiteColor,
                      title: service.id == MainCategoryConstants.petrolMainID
                          ? const LocalizedText(AppLanguageKeys.fuel,
                              style: textStyle)
                          : Text(service.getName(context), style: textStyle),
                      subtitle: switch (state.assignments[service.id]) {
                        true => const LocalizedText(
                            AppLanguageKeys.serviceVisibilityLocked),
                        null
                            when !state.loading &&
                                state.isEnabled(service.id!) =>
                          const LocalizedText(
                              AppLanguageKeys.serviceVisibilityUnavailable),
                        _ => null,
                      },
                      value: state.isEnabled(service.id!),
                      onChanged: state.canChange(service.id!)
                          ? (value) => _save(context,
                              visibility.setEnabled(service.id!, value == true))
                          : null,
                    ),
                if (state.loadFailed || state.assignments.containsValue(null))
                  TextButton(
                    style: buttonStyle,
                    onPressed: state.saving ? null : visibility.refresh,
                    child: const LocalizedText(
                        AppLanguageKeys.retryLoadingServices),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _save(BuildContext context, Future<String?> result) async {
    final error = await result;
    if (error == null || !context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: LocalizedText(error)));
  }
}
