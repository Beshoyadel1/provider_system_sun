import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sun_web_system/core/api/dio_function/api_constants.dart';
import 'package:sun_web_system/core/language/language_constant.dart';
import 'package:sun_web_system/core/language/localized_text.dart';
import 'package:sun_web_system/core/setup_git_it.dart';
import 'package:sun_web_system/core/theming/colors.dart';
import 'package:sun_web_system/core/theming/fonts.dart';
import 'package:sun_web_system/features/service_settings/data/repository/provider_working_services_repository.dart';
import 'package:sun_web_system/features/service_settings/presentation/bloc/service_visibility_cubit.dart';

class ServiceVisibilityContent extends StatelessWidget {
  const ServiceVisibilityContent({super.key});

  static const _sections = {
    MainCategoryConstants.maintenanceAndInternalServicesID:
        AppLanguageKeys.maintenanceAndInternalServicesKey,
    MainCategoryConstants.mobileServicesAndTransportationID:
        AppLanguageKeys.mobileServicesKey,
    MainCategoryConstants.carSparePartsID: AppLanguageKeys.sparePartsKey,
    MainCategoryConstants.servicePackagesID: AppLanguageKeys.servicePackage,
    MainCategoryConstants.petrolMainID: AppLanguageKeys.fuel,
    ProviderWorkingServices.harageServiceId: AppLanguageKeys.harage,
  };

  @override
  Widget build(BuildContext context) {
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
    return BlocBuilder<ServiceVisibilityCubit, ServiceVisibilityState>(
      bloc: visibility,
      builder: (context, state) {
        if (state.workingServices == null && !state.loadFailed) {
          return progress;
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const LocalizedText(AppLanguageKeys.serviceVisibilityScope,
                style: textStyle),
            if (state.loading || state.saving) progress,
            if (state.workingServices != null)
              for (final section in _sections.entries)
                CheckboxListTile(
                  key: ValueKey(section.key),
                  contentPadding: EdgeInsets.zero,
                  fillColor: WidgetStateProperty.resolveWith((states) {
                    if (!states.contains(WidgetState.selected)) return null;
                    return states.contains(WidgetState.disabled)
                        ? AppColors.darkGreyColor
                        : AppColors.darkorangeColor;
                  }),
                  checkColor: AppColors.whiteColor,
                  title: LocalizedText(section.value, style: textStyle),
                  value: state.isEnabled(section.key),
                  onChanged: state.canChange(section.key)
                      ? (value) => _save(context,
                          visibility.setEnabled(section.key, value == true))
                      : null,
                ),
            if (state.loadFailed)
              TextButton(
                style: buttonStyle,
                onPressed: state.saving ? null : visibility.refresh,
                child:
                    const LocalizedText(AppLanguageKeys.retryLoadingServices),
              ),
          ],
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
