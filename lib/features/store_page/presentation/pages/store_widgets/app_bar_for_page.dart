import 'package:flutter/material.dart';
import 'package:sun_web_system/core/language/language.dart';
import 'package:sun_web_system/core/language/language_constant.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../features/notifications/presentation/pages/notification_bell/notification_bell.dart';
import '../../../../../core/cubit/app_cubit/app_cubit.dart';
import '../../../../../core/cubit/app_cubit/app_states.dart';
import '../../../../../core/pages_widgets/general_widgets/change_language_button.dart';
import '../../../../../core/setup_git_it.dart';
import '../../../../../core/theming/colors.dart';
import '../../../../../core/theming/fonts.dart';
import '../../../../../core/theming/text_styles.dart';
import '../../../../../core/utilies/map_of_all_app.dart';

class AppBarForPage extends StatefulWidget {
  final GlobalKey<ScaffoldState> scaffoldKey;
  final VoidCallback? onBack;

  const AppBarForPage({
    super.key,
    required this.scaffoldKey,
    this.onBack,
  });

  @override
  State<AppBarForPage> createState() => _AppBarForPageState();
}

class _AppBarForPageState extends State<AppBarForPage> {
  final AppCubit _appCubit = getIt<AppCubit>();

  bool? _previousIsMobile;

  String _getPageTitle() {
    final selectedIndex = _appCubit.selectedPageIndex;

    // Search main pages
    final page = appPages.where((e) => e.number == selectedIndex).firstOrNull;

    if (page != null) {
      return page.getName(context);
    }

    // Search children pages
    for (final parent in appPages) {
      final child =
          parent.children.where((e) => e.number == selectedIndex).firstOrNull;

      if (child != null) {
        return child.getName(context);
      }
    }

    return AppLanguageKeys.pageNotFound;
  }

  void _handleResponsiveMenu(bool isMobile) {
    if (_previousIsMobile == null) {
      _previousIsMobile = isMobile;
      return;
    }

    final wasMobile = _previousIsMobile!;

    // Mobile -> Desktop
    if (wasMobile && !isMobile) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;

        // Close mobile drawer
        if (widget.scaffoldKey.currentState?.isDrawerOpen ?? false) {
          widget.scaffoldKey.currentState?.closeDrawer();
        }

        // Show desktop menu
        _appCubit.showMenu();
      });
    }

    _previousIsMobile = isMobile;
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;

    final isMobile = width <= ValuesOfAllApp.mobileWidth;

    _handleResponsiveMenu(isMobile);

    return BlocBuilder<AppCubit, AppStates>(
      bloc: _appCubit,
      buildWhen: (previous, current) {
        return current is ChangeSelectedPageIndexState ||
            current is HideMenuState ||
            current is DropDownState;
      },
      builder: (context, state) {
        return DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.whiteColor,
            border: Border(
              bottom: BorderSide(
                color: AppColors.scaffoldColor,
                width: 2,
              ),
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 480;
                final stacked = constraints.maxWidth < 240;
                final controlWidth = compact ? 44.0 : 48.0;
                final padding = compact ? 4.0 : 10.0;
                final titleText =
                    AppLocalizations.of(context).translate(_getPageTitle());

                final navigation = [
                  if (_appCubit.canGoBack)
                    SizedBox.square(
                      dimension: controlWidth,
                      child: BackButton(
                          onPressed: widget.onBack ?? _appCubit.goBack),
                    ),
                  SizedBox.square(
                    dimension: controlWidth,
                    child: IconButton(
                      tooltip: MaterialLocalizations.of(context)
                          .openAppDrawerTooltip,
                      icon: Icon(isMobile || _appCubit.isMenuOpen
                          ? Icons.menu_outlined
                          : Icons.menu_open),
                      color: AppColors.darkColor,
                      onPressed: () {
                        if (isMobile) {
                          widget.scaffoldKey.currentState?.openDrawer();
                        } else {
                          _appCubit.toggleMenu();
                        }
                      },
                    ),
                  ),
                ];
                const actions = [NotificationBell(), ChangeLanguageButton()];
                final title = Padding(
                  padding:
                      EdgeInsets.symmetric(horizontal: padding, vertical: 4),
                  child: Tooltip(
                    message: titleText,
                    child: TextInAppWidget(
                      text: titleText,
                      textSize: compact ? 16 : 20,
                      textColor: AppColors.darkColor,
                      fontWeightIndex: FontSelectionData.mediumFontFamily,
                      maxLines: 2,
                      isEllipsisTextOverflow: true,
                    ),
                  ),
                );

                return Padding(
                  padding: EdgeInsets.symmetric(horizontal: padding),
                  child: stacked
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              children: [
                                Wrap(children: navigation),
                                const Wrap(children: actions),
                              ],
                            ),
                            title,
                          ],
                        )
                      : ConstrainedBox(
                          constraints:
                              BoxConstraints(minHeight: compact ? 52 : 60),
                          child: Row(
                            children: [
                              ...navigation,
                              Expanded(child: title),
                              ...actions,
                            ],
                          ),
                        ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
