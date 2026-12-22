import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/auth/presentation/bloc/auth_state.dart';
import 'features/peers_talk/presentation/peers_talk.dart';
import 'features/peers_talk/data/datasources/raised_hands_data_source.dart';
import 'features/peers_talk/data/repositories_impl/raised_hands_repository_impl.dart';
import 'features/peers_talk/domain/usecases/decide_raised_hand_use_case.dart';
import 'features/peers_talk/domain/usecases/set_raised_hand_use_case.dart';
import 'features/peers_talk/domain/usecases/watch_raised_hands_use_case.dart';
import 'features/peers_talk/presentation/bloc/raised_hands_bloc.dart';
import 'features/profile/presentation/bloc/profile_bloc.dart';
import 'features/profile/presentation/bloc/profile_state.dart';
import 'app/app_config.dart';
import 'core/di/app_dependencies.dart';
import 'core/di/app_providers.dart';
import 'core/router/app_router.dart';
import 'core/services/deep_link_service.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/app_screenshot_manager.dart';
import 'core/widgets/connectivity_overlay.dart';
import 'core/widgets/shorebird_update_overlay.dart';
import 'features/maintenance/data/models/maintenance_model.dart';
import 'features/maintenance/presentation/screens/maintenance_screen.dart';
import 'features/maintenance/services/maintenance_service.dart';

class MyApp extends StatelessWidget {
  final AppDependencies dependencies;
  final AppConfig? config;

  const MyApp({super.key, required this.dependencies, this.config});

  @override
  Widget build(BuildContext context) {
    final activeConfig =
        config ?? (AppConfig.isInitialized ? AppConfig.current : null);
    final appTitle = activeConfig?.appName ?? 'Peers Global Unity';
    final appTheme = activeConfig?.activeTheme ?? AppTheme.lightTheme;
    final appDarkTheme = activeConfig?.activeDarkTheme ?? AppTheme.darkTheme;

    return AppProviders(
      dependencies: dependencies,
      child: MaterialApp(
        title: appTitle,
        navigatorKey: DeepLinkService.instance.navigatorKey,
        debugShowCheckedModeBanner: false,
        theme: appTheme,
        darkTheme: appDarkTheme,
        themeMode: ThemeMode.light,
        initialRoute: AppRoutes.splash,
        onGenerateInitialRoutes: (String initialRoute) {
          final lower = initialRoute.toLowerCase();
          if (lower.startsWith('http://') ||
              lower.startsWith('https://') ||
              lower.startsWith('peersunity://')) {
            final parsedUri = Uri.tryParse(initialRoute);
            if (parsedUri != null) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                DeepLinkService.instance.didPushRouteInformation(
                  RouteInformation(uri: parsedUri),
                );
              });
            }
          }
          return [
            AppRouter.onGenerateRoute(
              const RouteSettings(name: AppRoutes.splash),
            ),
          ];
        },
        onGenerateRoute: AppRouter.onGenerateRoute,
        navigatorObservers: [AppRouter.routeObserver],
        builder: (context, child) => RepaintBoundary(
          key: AppScreenshotManager.rootRepaintKey,
          child: ConnectivityOverlay(
            child: ShorebirdUpdateOverlay(
              child: ValueListenableBuilder<MaintenanceModel?>(
                valueListenable:
                    MaintenanceService.instance.maintenanceNotifier,
                builder: (context, maintenance, _) {
                  if (maintenance != null && maintenance.isMaintenanceActive) {
                    return const MaintenanceScreen();
                  }
                  return BlocBuilder<ProfileBloc, ProfileState>(
                    builder: (context, profileState) {
                      final profile = profileState.profile;
                      final ownIndustryId =
                          profile?.mainBusinessCategoryId?.toString() ??
                          profile?.businessCategoryId?.toString() ??
                          profile?.categories
                              .map((category) => category.circleId)
                              .where((id) => id.isNotEmpty)
                              .firstOrNull;
                      final ownIndustryName =
                          profile?.mainBusinessCategory?.trim().isNotEmpty ==
                              true
                          ? profile!.mainBusinessCategory!.trim()
                          : profile?.businessCategory?.trim().isNotEmpty == true
                          ? profile!.businessCategory!.trim()
                          : profile?.businessSubCategory?.trim().isNotEmpty ==
                                true
                          ? profile!.businessSubCategory!.trim()
                          : profile?.businessType?.trim().isNotEmpty == true
                          ? profile!.businessType!.trim()
                          : profile?.categories
                                .map((category) => category.level1)
                                .whereType<String>()
                                .map((name) => name.trim())
                                .where((name) => name.isNotEmpty)
                                .firstOrNull;
                      return PeersTalkSession(
                        live: true,
                        createRaisedHandsBloc: (session) {
                          final repository = RaisedHandsRepositoryImpl(
                            TalkSessionRaisedHandsDataSource(session),
                          );
                          return RaisedHandsBloc(
                            watchRaisedHands: WatchRaisedHandsUseCase(
                              repository,
                            ),
                            setRaisedHand: SetRaisedHandUseCase(repository),
                            decideRaisedHand: DecideRaisedHandUseCase(
                              repository,
                            ),
                          );
                        },
                        ownIndustryId: ownIndustryId,
                        ownIndustryName: ownIndustryName,
                        industries: () async => {
                          for (final category
                              in await dependencies.circlesRepository
                                  .getCircleCategories())
                            if (category.isActive) category.id: category.name,
                        },
                        circles: () => {
                          for (final circle
                              in context
                                      .read<ProfileBloc>()
                                      .state
                                      .profile
                                      ?.circleMemberships ??
                                  const [])
                            circle.circleId: circle.circleName,
                        },
                        attendeeProfile:
                            dependencies.peersRepository.getMemberProfile,
                        sendInviteMessage: (peerId, content) async {
                          final chats = dependencies.chatRepository;
                          final chat = await chats.getOrCreateDirectChat(
                            peerId,
                          );
                          await chats.sendDirectMessage(
                            chat.id,
                            content: content,
                          );
                        },
                        connections: (search) async => {
                          for (final peer
                              in await dependencies.peersRepository.getAllPeers(
                                search: search,
                              ))
                            peer.id: {
                              'display_name': peer.displayName,
                              'profile_photo_url': peer.profilePhotoUrl,
                              'designation': peer.designation,
                              'company_name': peer.companyName,
                              'city': peer.city,
                              'category': peer.category,
                              'is_online': peer.isOnline,
                              'is_verified': peer.isVerified,
                              'is_pro': peer.isPro,
                            },
                        },
                        navigator: DeepLinkService.instance.navigatorKey,
                        signOut: context
                            .read<AuthBloc>()
                            .stream
                            .where((state) => state is AuthUnauthenticated)
                            .map<void>((_) {}),
                        child: child ?? const SizedBox.shrink(),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
