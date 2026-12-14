import 'package:sun_web_system/core/language/localized_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:latlong2/latlong.dart';
import 'package:sun_web_system/features/store_page/presentation/bloc/branch_cubit/branch_cubit.dart';
import 'package:sun_web_system/features/store_page/presentation/bloc/branch_cubit/branch_state.dart';
import 'package:sun_web_system/features/store_page/presentation/bloc/location_cubit/location_cubit.dart';
import '../../add_branch_ui.dart';
import '../../branches_added_ui.dart';

class BranchesContent extends StatelessWidget {
  const BranchesContent({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BranchCubit, BranchState>(
      builder: (context, state) {
        if (state is BranchLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (state is BranchError) {
          return Center(child: LocalizedText(state.message));
        }

        if (state is BranchSuccess) {
          if (!state.isAdding) return BranchesAddedUi(state: state);

          final editingId = state.editingBranchId;
          final branch = editingId == null
              ? null
              : state.branches
                  .where((item) => item.branchId == editingId)
                  .firstOrNull;
          final lat = branch?.lat;
          final lng = branch?.long;
          final savedLocation =
              lat != null && lng != null && (lat != 0 || lng != 0)
                  ? LatLng(lat, lng)
                  : null;
          return BlocProvider(
            key: ValueKey(editingId),
            create: (_) => LocationCubit(savedLocation: savedLocation),
            child: AddBranchUI(branch: branch),
          );
        }

        return const SizedBox();
      },
    );
  }
}
