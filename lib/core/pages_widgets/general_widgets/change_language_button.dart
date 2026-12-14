import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sun_web_system/core/language/language_cubit/language_cubit.dart';
import '../../../core/theming/colors.dart';

class ChangeLanguageButton extends StatelessWidget {
  const ChangeLanguageButton({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<LanguageCubit>();
    return SizedBox.square(
      dimension: 44,
      child: IconButton(
        tooltip: cubit.isAllAppLanguageArabic ? 'English' : 'العربية',
        color: AppColors.darkColor,
        icon: const Icon(Icons.language),
        onPressed: () => cubit.changeAllAppLanguage(
          cubit.isAllAppLanguageArabic ? 2 : 1,
        ),
      ),
    );
  }
}
