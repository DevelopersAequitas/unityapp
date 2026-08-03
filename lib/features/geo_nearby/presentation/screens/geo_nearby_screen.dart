import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/geo_nearby/presentation/bloc/geo_nearby_bloc.dart';
import 'package:unity/features/geo_nearby/presentation/bloc/geo_nearby_event.dart';
import 'package:unity/features/geo_nearby/presentation/bloc/geo_nearby_state.dart';
import 'package:unity/features/geo_nearby/presentation/widgets/geo_map_view.dart';
import 'package:unity/features/geo_nearby/presentation/widgets/nearby_peers_list.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/utils/dialog_utils.dart';

class GeoNearbyScreen extends StatefulWidget {
  const GeoNearbyScreen({super.key});

  @override
  State<GeoNearbyScreen> createState() => _GeoNearbyScreenState();
}

class _GeoNearbyScreenState extends State<GeoNearbyScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Called whenever the app lifecycle changes.
  /// When the user returns from device Settings (app resumes), we re-run the
  /// permission/GPS check. If they granted access → screen loads immediately.
  /// If still denied → bloc emits GeoNearbyPermissionDenied again → dialog
  /// reappears automatically via BlocListener.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed && mounted) {
      final currentState = context.read<GeoNearbyBloc>().state;
      // Only re-initialize when we are in permission-denied / error states
      // so we do not interrupt an already-loaded screen unnecessarily.
      if (currentState is GeoNearbyPermissionDenied ||
          currentState is GeoNearbyError ||
          currentState is GeoNearbyInitial) {
        context.read<GeoNearbyBloc>().add(InitializeGeoNearbyEvent());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.background,
      body: SafeArea(
        child: BlocListener<GeoNearbyBloc, GeoNearbyState>(
          listener: (context, state) {
            if (state is GeoNearbyError) {
              AppSnackBar.showError(context, state.message);
            }
            if (state is GeoNearbySuccess && state.errorMessage != null) {
              AppSnackBar.showError(context, state.errorMessage!);
            }
            if (state is GeoNearbyPermissionDenied) {
              // Show the permission dialog every time this state is emitted.
              // Because we re-emit it on every app-resume (via lifecycle
              // observer), the dialog will reappear each time the user
              // returns from Settings without granting permission.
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
              return Column(
                children: [
                  // Sleek Custom Header
                  _buildCustomHeader(context, state),

                  // Warning notice if geo visibility is turned off
                  _buildVisibilityBanner(context, state),

                  Expanded(
                    child: Builder(
                      builder: (context) {
                        if (state is GeoNearbyPermissionDenied) {
                          return _buildPermissionDeniedView(context, state);
                        }

                        // Success / Loading / Initial layout
                        return Column(
                          children: [
                            // Top Half: Sticky Google Map
                            Expanded(
                              flex: 4,
                              child: Container(
                                decoration: BoxDecoration(
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.05,
                                      ),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: const GeoMapView(),
                              ),
                            ),

                            // Thin integrated divider line
                            Container(height: 1, color: AppColor.borderMedium),

                            // Bottom Half: Scrollable Nearby Peers List
                            const Expanded(flex: 6, child: NearbyPeersList()),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildCustomHeader(BuildContext context, GeoNearbyState state) {
    final bool isVisible = state is GeoNearbySuccess ? state.isVisible : true;
    final bool isRefreshing = state is GeoNearbySuccess
        ? state.isRefreshing
        : false;

    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: AppColor.background,
        border: Border(
          bottom: BorderSide(color: AppColor.borderMedium, width: 1),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            icon: Icon(
              Icons.arrow_back_ios_new,
              size: 18,
              color: AppColor.textPrimary,
            ),
            onPressed: () => Navigator.pop(context),
            tooltip: 'Back',
          ),
          const SizedBox(width: 4),
          Text(
            'Nearby Peers',
            style: AppTypography.title.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: AppColor.textPrimary,
            ),
          ),
          const Spacer(),
          // Visibility Toggle Button
          IconButton(
            icon: Icon(
              isVisible ? Icons.visibility : Icons.visibility_off,
              color: isVisible ? AppColor.primary : AppColor.textTertiary,
              size: 22,
            ),
            onPressed: state is GeoNearbySuccess
                ? () {
                    context.read<GeoNearbyBloc>().add(
                      ToggleVisibilityEvent(!isVisible),
                    );
                  }
                : null,
            tooltip: 'Geo Visibility',
          ),
          const SizedBox(width: 2),
          // Refresh Button with state-aware loader
          isRefreshing
              ? Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppColor.primary,
                      ),
                    ),
                  ),
                )
              : IconButton(
                  icon: Icon(
                    Icons.refresh,
                    color: AppColor.textPrimary,
                    size: 22,
                  ),
                  onPressed: () {
                    context.read<GeoNearbyBloc>().add(
                      const FetchNearbyPeersEvent(),
                    );
                  },
                  tooltip: 'Refresh',
                ),
        ],
      ),
    );
  }

  Widget _buildVisibilityBanner(BuildContext context, GeoNearbyState state) {
    if (state is! GeoNearbySuccess || state.isVisible) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        border: Border(
          bottom: BorderSide(color: Colors.amber.shade200, width: 1),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: Colors.amber,
            size: 18,
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Your location is hidden. Turn on visibility to let peers see you.',
              style: TextStyle(
                color: Colors.black87,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          GestureDetector(
            onTap: () {
              context.read<GeoNearbyBloc>().add(
                const ToggleVisibilityEvent(true),
              );
            },
            child: Text(
              'Turn On',
              style: TextStyle(
                color: AppColor.primary,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Permission-denied full-screen placeholder shown behind the dialog.
  /// "Try Again" is removed — permission is re-checked automatically via
  /// [didChangeAppLifecycleState] every time the user returns from Settings.
  Widget _buildPermissionDeniedView(
    BuildContext context,
    GeoNearbyPermissionDenied state,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              state.isServiceDisabled ? Icons.location_off : Icons.lock_person,
              size: 56,
              color: AppColor.textTertiary,
            ),
            const SizedBox(height: 16),
            Text(
              state.isServiceDisabled ? 'GPS is Off' : 'Permission Denied',
              style: AppTypography.h3.bold,
            ),
            const SizedBox(height: 8),
            Text(
              state.message,
              textAlign: TextAlign.center,
              style: AppTypography.bodyMedium.secondary,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                if (state.isServiceDisabled) {
                  context.read<GeoNearbyBloc>().add(
                    OpenLocationSettingsEvent(),
                  );
                } else {
                  context.read<GeoNearbyBloc>().add(OpenSettingsEvent());
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.primary,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                state.isServiceDisabled ? 'Enable GPS' : 'Open Settings',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            // No "Try Again" button — the screen auto-detects permission
            // changes when the user returns from Settings (app lifecycle).
          ],
        ),
      ),
    );
  }
}
