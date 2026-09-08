import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/settings/data/datasources/settings_local_data_source.dart';
import 'package:unity/features/settings/data/datasources/settings_remote_data_source.dart';
import 'package:unity/features/settings/data/repositories_impl/settings_repository_impl.dart';
import 'package:unity/features/settings/domain/usecases/get_settings_usecase.dart';
import 'package:unity/features/settings/domain/usecases/update_quiet_hours_usecase.dart';
import 'package:unity/features/settings/domain/usecases/update_setting_usecase.dart';
import 'package:unity/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:unity/features/settings/presentation/bloc/settings_event.dart';
import 'package:unity/features/settings/presentation/bloc/settings_state.dart';
import 'package:unity/features/settings/presentation/widgets/settings_app_updates_card.dart';
import 'package:unity/features/settings/presentation/widgets/settings_notification_categories_card.dart';
import 'package:unity/features/settings/presentation/widgets/settings_notification_channels_card.dart';
import 'package:unity/features/settings/presentation/widgets/settings_quiet_hours_card.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

/// Settings screen built using BLoC & Clean Architecture.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final localDataSource = SettingsLocalDataSource();
    final remoteDataSource = SettingsRemoteDataSourceImpl();
    final repository = SettingsRepositoryImpl(
      localDataSource: localDataSource,
      remoteDataSource: remoteDataSource,
    );
    final getSettingsUseCase = GetSettingsUseCase(repository);
    final updateSettingUseCase = UpdateSettingUseCase(repository);
    final updateQuietHoursUseCase = UpdateQuietHoursUseCase(repository);

    return BlocProvider<SettingsBloc>(
      create: (context) => SettingsBloc(
        getSettingsUseCase: getSettingsUseCase,
        updateSettingUseCase: updateSettingUseCase,
        updateQuietHoursUseCase: updateQuietHoursUseCase,
      )..add(const LoadSettingsEvent()),
      child: const _SettingsView(),
    );
  }
}

class _SettingsView extends StatelessWidget {
  const _SettingsView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.backgroundSecondary,
      appBar: SharedAppBar(
        title: Text(
          'Settings',
          style: AppTypography.bodyLarge.copyWith(
            color: AppColor.headingtext,
            fontWeight: FontWeight.w700,
          ),
        ),
        backgroundColor: AppColor.background,
        elevation: 0,
      ),
      body: BlocConsumer<SettingsBloc, SettingsState>(
        listener: (context, state) {
          if (state is SettingsErrorState) {
            AppSnackBar.showError(context, state.message);
          }
        },
        builder: (context, state) {
          if (state is SettingsLoadingState || state is SettingsInitialState) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is SettingsErrorState && state is! SettingsLoadedState) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: 44.0,
                      color: AppColor.error.withValues(alpha: 0.8),
                    ),
                    const SizedBox(height: 12.0),
                    Text(
                      state.message,
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColor.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16.0),
                    TextButton.icon(
                      onPressed: () => context.read<SettingsBloc>().add(
                        const LoadSettingsEvent(),
                      ),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (state is SettingsLoadedState) {
            final s = state.settings;

            return RefreshIndicator(
              onRefresh: () async {
                context.read<SettingsBloc>().add(const LoadSettingsEvent());
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 36.0),
                children: [
                  SettingsNotificationChannelsCard(settings: s),
                  const SizedBox(height: 16.0),
                  SettingsNotificationCategoriesCard(settings: s),
                  const SizedBox(height: 16.0),
                  SettingsQuietHoursCard(
                    settings: s,
                    onUpdateQuietHours: (start, end) {
                      context.read<SettingsBloc>().add(
                        UpdateQuietHoursEvent(startTime: start, endTime: end),
                      );
                    },
                  ),
                  const SizedBox(height: 16.0),
                  SettingsAppUpdatesCard(settings: s),
                ],
              ),
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }
}
