import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/geo_nearby/presentation/bloc/geo_nearby_bloc.dart';
import 'package:unity/features/geo_nearby/presentation/bloc/geo_nearby_event.dart';
import 'package:unity/features/geo_nearby/presentation/bloc/geo_nearby_state.dart';
import 'package:unity/features/geo_nearby/presentation/widgets/geo_map_view.dart';
import 'package:unity/features/geo_nearby/presentation/widgets/nearby_peers_list.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/utils/dialog_utils.dart';

class GeoNearbyScreen extends StatelessWidget {
  const GeoNearbyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: SharedAppBar(
        titleText: 'Nearby Peers',
        canShowBack: true,
        actions: [
          BlocBuilder<GeoNearbyBloc, GeoNearbyState>(
            builder: (context, state) {
              final isVisible = state is GeoNearbySuccess
                  ? state.isVisible
                  : true;
              return IconButton(
                icon: Icon(
                  isVisible ? Icons.visibility : Icons.visibility_off,
                  color: isVisible ? AppColor.primary : AppColor.textSecondary,
                ),
                onPressed: () {
                  context.read<GeoNearbyBloc>().add(
                    ToggleVisibilityEvent(!isVisible),
                  );
                },
                tooltip: 'Geo Visibility',
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              context.read<GeoNearbyBloc>().add(const FetchNearbyPeersEvent());
            },
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: BlocListener<GeoNearbyBloc, GeoNearbyState>(
        listener: (context, state) {
          if (state is GeoNearbyError) {
            AppSnackBar.showError(context, state.message);
          }
          if (state is GeoNearbySuccess && state.errorMessage != null) {
            AppSnackBar.showError(context, state.errorMessage!);
          }
          if (state is GeoNearbyPermissionDenied) {
            DialogUtils.showPermissionDialog(
              context: context,
              title: state.isServiceDisabled
                  ? 'Location Services Disabled'
                  : 'Location Permission Required',
              message: state.message,
              buttonLabel: state.isServiceDisabled
                  ? 'Enable GPS'
                  : 'Open Settings',
              onButtonPressed: () {
                if (state.isServiceDisabled) {
                  context.read<GeoNearbyBloc>().add(
                    OpenLocationSettingsEvent(),
                  );
                } else {
                  context.read<GeoNearbyBloc>().add(OpenSettingsEvent());
                }
              },
            );
          }
        },
        child: BlocBuilder<GeoNearbyBloc, GeoNearbyState>(
          builder: (context, state) {
            if (state is GeoNearbyPermissionDenied) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(32.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        state.isServiceDisabled
                            ? Icons.location_off
                            : Icons.lock_person,
                        size: 64,
                        color: AppColor.textTertiary,
                      ),
                      const SizedBox(height: 24),
                      Text(
                        state.isServiceDisabled
                            ? 'GPS is Off'
                            : 'Permission Denied',
                        style: AppTypography.h3.bold,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        state.message,
                        textAlign: TextAlign.center,
                        style: AppTypography.bodyMedium.secondary,
                      ),
                      const SizedBox(height: 32),
                      ElevatedButton(
                        onPressed: () {
                          if (state.isServiceDisabled) {
                            context.read<GeoNearbyBloc>().add(
                              OpenLocationSettingsEvent(),
                            );
                          } else {
                            context.read<GeoNearbyBloc>().add(
                              OpenSettingsEvent(),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColor.primary,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 32,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          state.isServiceDisabled
                              ? 'Enable GPS'
                              : 'Open Settings',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          context.read<GeoNearbyBloc>().add(
                            InitializeGeoNearbyEvent(),
                          );
                        },
                        child: const Text('Try Again'),
                      ),
                    ],
                  ),
                ),
              );
            }

            return Stack(
              children: [
                // Map fills the background
                const Positioned.fill(child: GeoMapView()),

                // Draggable Bottom Sheet for the list
                DraggableScrollableSheet(
                  initialChildSize: 0.4,
                  minChildSize: 0.15,
                  maxChildSize: 0.9,
                  builder: (context, scrollController) {
                    return NearbyPeersList(scrollController: scrollController);
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
