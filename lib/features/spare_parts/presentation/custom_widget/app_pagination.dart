import 'package:flutter/material.dart';
import 'package:number_pagination/number_pagination.dart';
import 'package:sun_web_system/core/theming/colors.dart';
import 'package:sun_web_system/core/theming/fonts.dart';

class AppPagination extends StatelessWidget {
  final int currentPage;
  final int totalPages;
  final Function(int page) onPageChanged;

  const AppPagination({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.onPageChanged,
  });

  @override
  Widget build(BuildContext context) {
    if (totalPages <= 1) return const SizedBox();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Four 48px controls, two 4px gaps and two 10px section gaps.
          const navigationWidth = 220;
          final visiblePages =
              ((constraints.maxWidth - navigationWidth + 3) / 51)
                  .clamp(0.0, 10.0)
                  .floor();
          if (visiblePages == 0) {
            final labels = MaterialLocalizations.of(context);
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: labels.previousPageTooltip,
                  onPressed: currentPage > 1
                      ? () => onPageChanged(currentPage - 1)
                      : null,
                  icon: const BackButtonIcon(),
                ),
                Flexible(
                  child: Text(
                    '$currentPage / $totalPages',
                    textDirection: TextDirection.ltr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontFamily: AppFonts.readexProFontFamily),
                  ),
                ),
                IconButton(
                  tooltip: labels.nextPageTooltip,
                  onPressed: currentPage < totalPages
                      ? () => onPageChanged(currentPage + 1)
                      : null,
                  icon: const Icon(Icons.arrow_forward),
                ),
              ],
            );
          }
          return NumberPagination(
            visiblePagesCount: visiblePages,
            totalPages: totalPages,
            currentPage: currentPage,
            buttonRadius: 25, // circle
            unSelectedButtonColor: AppColors.greyColor,
            selectedButtonColor: AppColors.orangeColor,
            selectedNumberColor: AppColors.whiteColor,
            unSelectedNumberColor: AppColors.whiteColor,
            onPageChanged: onPageChanged,
          );
        },
      ),
    );
  }
}
