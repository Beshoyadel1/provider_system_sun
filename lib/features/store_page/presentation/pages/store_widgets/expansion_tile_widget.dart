import 'package:flutter/material.dart';
import 'package:sun_web_system/core/language/language.dart';
import '../../../../../core/setup_git_it.dart';
import 'column_of_pages_widget.dart';
import '../../../../../core/utilies/map_of_all_app.dart';
import '../../../../../core/cubit/app_cubit/app_cubit.dart';
import '../../../../../core/general_models/pages_model.dart';
import '../../../../../core/theming/colors.dart';
import '../../../../../core/theming/fonts.dart';
import '../../../../../core/theming/text_styles.dart';

class ExpansionTileWidget extends StatefulWidget {
  const ExpansionTileWidget({super.key, required this.pages});

  final PageNodeModel pages;

  @override
  State<ExpansionTileWidget> createState() => _ExpansionTileWidgetState();
}

class _ExpansionTileWidgetState extends State<ExpansionTileWidget> {
  final AppCubit _appCubit = getIt<AppCubit>();

  @override
  Widget build(BuildContext context) {
    Size size = MediaQuery.of(context).size;
    bool isMobile = size.width <= ValuesOfAllApp.mobileWidth;
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: Material(
        color: Colors.transparent,
        child: ExpansionTile(
          backgroundColor: AppColors.veryLightOrangeColor.withAlpha(100),
          iconColor: widget.pages.number == _appCubit.selectedPageIndex
              ? AppColors.secondaryColor
              : AppColors.whiteColor,
          collapsedIconColor: widget.pages.number == _appCubit.selectedPageIndex
              ? AppColors.secondaryColor
              : AppColors.whiteColor,
          tilePadding: const EdgeInsetsDirectional.only(start: 5, end: 2),
          title: Row(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.center,
            spacing: 5,
            children: [
              if ((widget.pages.image ?? '').isNotEmpty)
                Image.asset(
                  widget.pages.image!,
                  color: widget.pages.number == _appCubit.selectedPageIndex
                      ? AppColors.secondaryColor
                      : AppColors.whiteColor,
                  height: 18,
                  width: 18,
                )
              else if (widget.pages.imageUint8List != null &&
                  widget.pages.imageUint8List!.isNotEmpty)
                Image.memory(
                  widget.pages.imageUint8List!,
                  color: widget.pages.number == _appCubit.selectedPageIndex
                      ? AppColors.secondaryColor
                      : AppColors.whiteColor,
                  height: 18,
                  width: 18,
                ),
              Expanded(
                child: Tooltip(
                  message: AppLocalizations.of(context)
                      .translate(widget.pages.getName(context)),
                  child: TextInAppWidget(
                    text: widget.pages.getName(context),
                    textSize: 14,
                    maxLines: 2,
                    isEllipsisTextOverflow: true,
                    textColor:
                        widget.pages.number == _appCubit.selectedPageIndex
                            ? AppColors.secondaryColor
                            : AppColors.whiteColor,
                    fontWeightIndex: FontSelectionData.regularFontFamily,
                  ),
                ),
              ),
            ],
          ),
          children: widget.pages.children
              .map(
                (e) => ColumnOfPagesWidget(
                  key: ValueKey(e.number),
                  pageNode: e,
                  appCubit: _appCubit,
                  isMobile: isMobile,
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}
