import 'package:sun_web_system/core/language/localized_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sun_web_system/features/store_page/data/model/get_provider_branches_model/provider_branch_model.dart';
import 'package:sun_web_system/features/store_page/presentation/bloc/location_cubit/location_cubit.dart';
import 'package:sun_web_system/features/store_page/presentation/bloc/location_cubit/location_state.dart';
import '../../../data/request/add_branch_request/add_branch_request.dart';
import '../../../../../core/pages_widgets/general_widgets/snakbar.dart';
import '../../../../../features/store_page/presentation/bloc/branch_cubit/branch_cubit.dart';
import '../../../../../features/store_page/presentation/bloc/branch_cubit/branch_state.dart';
import '../../../../../core/theming/colors.dart';
import '../../../../../core/pages_widgets/text_form_field_widget.dart';
import '../../../../../core/pages_widgets/general_widgets/custom_container.dart';
import '../../../../../core/theming/text_styles.dart';
import '../../../../../core/language/language_constant.dart';
import 'square_map_widget.dart';


class AddBranchUI extends StatefulWidget {
  const AddBranchUI({super.key, this.branch});

  final ProviderBranchModel? branch;

  @override
  State<AddBranchUI> createState() => _AddBranchUIState();
}

class _AddBranchUIState extends State<AddBranchUI> {
  final _formKey = GlobalKey<FormState>();

  final nationalAddressController = TextEditingController();
  final nameController = TextEditingController();
  final latinController = TextEditingController();
  final addressTextController = TextEditingController();
  final addressLatinController = TextEditingController();
  final searchTheMapController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final branch = widget.branch;
    nationalAddressController.text = branch?.nationalAddress ?? '';
    nameController.text = branch?.branchName ?? '';
    latinController.text = branch?.branchLatinName ?? '';
    addressTextController.text = branch?.addressText ?? '';
    addressLatinController.text = branch?.addressLatinText ?? '';
  }

  @override
  void dispose() {
    nationalAddressController.dispose();
    nameController.dispose();
    latinController.dispose();
    addressTextController.dispose();
    addressLatinController.dispose();
    searchTheMapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<BranchCubit, BranchState>(
      listener: (context, state) {
        if (state is BranchSuccess && state.fromSubmit) {
          AppSnackBar.showSuccess(AppLanguageKeys.success);
          nationalAddressController.clear();
          nameController.clear();
          latinController.clear();
          addressTextController.clear();
          addressLatinController.clear();
          searchTheMapController.clear();
        }

        if (state is BranchError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: LocalizedText(state.message)),
          );
        }
      },
      builder: (context, state) {
        final isLoading = state is BranchLoading;
        final branch = widget.branch;
        final locationCubit = context.read<LocationCubit>();
        void searchMap() {
          locationCubit.searchLocation(searchTheMapController.text);
        }

        return Form(
          key: _formKey,
          child: Column(
            spacing: 20,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconButton(
                onPressed: () {
                  context.read<BranchCubit>().back();
                },
                icon: const Icon(
                  Icons.arrow_back,
                  color: AppColors.orangeColor,
                ),
              ),
              TextInAppWidget(
                text: branch != null
                    ? AppLanguageKeys.editKey
                    : AppLanguageKeys.addMainBranchKey,
                textSize: 20,
              ),

              /// Branch Name
              TextFormFieldWidget(
                textFormController: nameController,
                text: AppLanguageKeys.branchName,
                hintText: AppLanguageKeys.branchName,
                isColumn: true,
                textSize: 16,
                textColor: AppColors.darkColor,
                borderColor: AppColors.darkGreyColor,
                fillColor: AppColors.whiteColor,
                textFormHeight: 35,
                validator: (value) =>
                value == null || value.isEmpty
                    ? AppLanguageKeys.enterYourData
                    : null,
              ),

              /// Latin Name
              TextFormFieldWidget(
                textFormController: latinController,
                text: AppLanguageKeys.branchLatinName,
                hintText: AppLanguageKeys.branchLatinName,
                isColumn: true,
                textSize: 16,
                textColor: AppColors.darkColor,
                borderColor: AppColors.darkGreyColor,
                fillColor: AppColors.whiteColor,
                textFormHeight: 35,
                validator: (value) =>
                value == null || value.isEmpty
                    ? AppLanguageKeys.enterYourData
                    : null,
              ),

              /// Address Text
              TextFormFieldWidget(
                textFormController: addressTextController,
                text: AppLanguageKeys.addressText,
                hintText: AppLanguageKeys.addressText,
                isColumn: true,
                textSize: 16,
                textColor: AppColors.darkColor,
                borderColor: AppColors.darkGreyColor,
                fillColor: AppColors.whiteColor,
                textFormHeight: 35,
                validator: (value) =>
                value == null || value.isEmpty
                    ? AppLanguageKeys.enterYourData
                    : null,
              ),

              /// Address Latin
              TextFormFieldWidget(
                textFormController: addressLatinController,
                text: AppLanguageKeys.addressLatinText,
                hintText: AppLanguageKeys.addressLatinText,
                isColumn: true,
                textSize: 16,
                textColor: AppColors.darkColor,
                borderColor: AppColors.darkGreyColor,
                fillColor: AppColors.whiteColor,
                textFormHeight: 35,
                validator: (value) =>
                value == null || value.isEmpty
                    ? AppLanguageKeys.enterYourData
                    : null,
              ),

              TextFormFieldWidget(
                textFormController: nationalAddressController,
                text: AppLanguageKeys.branchNationalAddress ,
                hintText: AppLanguageKeys.branchNationalAddress ,
                isColumn: true,
                textSize: 16,
                textColor: AppColors.darkColor,
                borderColor: AppColors.darkGreyColor,
                fillColor: AppColors.whiteColor,
                textFormHeight: 35,
                maxLength: 8,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return AppLanguageKeys.enterYourData;
                  }

                  if (value.trim().length != 8) {
                    return AppLanguageKeys.nationalAddressMustBe8CharactersAndDigits;
                  }

                  return null;
                },
              ),

              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 456),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: [
                    TextFormFieldWidget(
                      textFormController: searchTheMapController,
                      text: AppLanguageKeys.searchTheMap,
                      hintText: AppLanguageKeys.searchTheMap,
                      isColumn: true,
                      textSize: 16,
                      textColor: AppColors.darkColor,
                      borderColor: AppColors.darkGreyColor,
                      fillColor: AppColors.whiteColor,
                      textFormHeight: 35,
                      suffixIcon: Icons.search,
                      suffixOnPressed: searchMap,
                      onEditingComplete: searchMap,
                      onChanged: (_) => locationCubit.clearSearch(),
                    ),
                    BlocBuilder<LocationCubit, LocationState>(
                      buildWhen: (previous, current) =>
                          previous.isSearching != current.isSearching ||
                          previous.searchError != current.searchError,
                      builder: (context, state) {
                        if (state.isSearching) {
                          return const LinearProgressIndicator();
                        }
                        final error = state.searchError;
                        return error == null
                            ? const SizedBox.shrink()
                            : LocalizedText(error);
                      },
                    ),
                    const TextInAppWidget(
                      text: AppLanguageKeys.confirmBranchLocationKey,
                      textSize: 18,
                    ),
                    const SizedBox(
                      height: 370,
                      child: SquareMapWidget(),
                    ),
                  ],
                ),
              ),

              /// Buttons
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  CustomContainer(
                    isSelected: false,
                    onTap: isLoading
                        ? null
                        : () {
                      if (nationalAddressController.text.trim().length != 8) {
                        AppSnackBar.showError(
                          AppLanguageKeys.nationalAddressMustBe8CharactersAndDigits,
                        );
                        return;
                      }
                      if (!_formKey.currentState!.validate()) {
                        AppSnackBar.showError(
                            AppLanguageKeys.enterYourData);
                        return;
                      }
                      final location = locationCubit.state.selectedLocation;
                      if (location == null) {
                        AppSnackBar.showError(
                          AppLanguageKeys.confirmBranchLocationKey,
                        );
                        return;
                      }

                      /// ✅ EDIT
                      if (branch != null) {
                        final request = AddBranchRequest(
                          branchId: branch.branchId,
                          branchName: nameController.text,
                          branchLatinName: latinController.text,
                          lat: location.latitude,
                          long: location.longitude,
                          addressText: addressTextController.text,
                          addressLatinText: addressLatinController.text,
                          nationalAddress: nationalAddressController.text,
                          isActive: branch.isActive ?? true,
                        );
                        context
                            .read<BranchCubit>()
                            .updateBranch(request);
                      }

                      /// ✅ ADD
                      else {
                        final request = AddBranchRequest(
                          branchName: nameController.text,
                          branchLatinName: latinController.text,
                          lat: location.latitude,
                          long: location.longitude,
                          addressText: addressTextController.text,
                          addressLatinText: addressLatinController.text,
                          nationalAddress: nationalAddressController.text,
                          isActive: true,
                        );

                        context
                            .read<BranchCubit>()
                            .addBranch(request);
                      }
                    },
                    typeWidget: isLoading
                        ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : TextInAppWidget(
                      text: branch != null
                          ? AppLanguageKeys.editKey
                          : AppLanguageKeys.saveKey,
                      textSize: 16,
                      textColor: AppColors.whiteColor,
                    ),
                    containerColor: AppColors.orangeColor,
                  ),

                  CustomContainer(
                    isSelected: false,
                    onTap: () {
                      context.read<BranchCubit>().back();
                    },
                    text: AppLanguageKeys.cancel,
                    containerColor: AppColors.blackColor,
                  ),
                ],
              )
            ],
          ),
        );
      },
    );
  }
}
