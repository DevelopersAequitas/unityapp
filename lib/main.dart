import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:sizer/sizer.dart';

import 'package:unity/bloc/auth/auth_bloc.dart';
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/bloc/login/login_bloc.dart';
import 'package:unity/bloc/post_feed/post_feed_bloc.dart';
import 'package:unity/bloc/register/register_bloc.dart';
import 'package:unity/firebase_options.dart';
import 'package:unity/http_overrides_stub.dart'
    if (dart.library.io) 'package:unity/http_overrides_io.dart' as http_overrides;
import 'package:unity/models/chat_models.dart';
import 'package:unity/screen/chat_screen.dart';
import 'package:unity/screen/splash_screen.dart';
import 'package:unity/services/auth_api_service.dart';
import 'package:unity/services/auth_service.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/services/push_notification_service.dart';
import 'package:unity/services/settings_preferences_service.dart';
import 'package:unity/services/storage_service.dart';
import 'package:unity/theme/avatar/app_avatar_sizes.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/coin_notification_dialog.dart';
import 'package:unity/screen/chat_list_screen.dart';
import 'package:unity/screen/support_options_screen.dart' show showSupportOptionsModal;

/// Global navigator key so we can show in‑app notification banners and
/// navigate to chat screens from anywhere (including FCM listeners).
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

/// When true, the Genie floating button is visible. Set to false while the support modal is open.
final ValueNotifier<bool> genieVisibleNotifier = ValueNotifier<bool>(true);

/// Current on-screen alignment for the Genie floating button.
/// Defaults to bottom-right, but is updated as the user drags it.
final ValueNotifier<Alignment> genieAlignmentNotifier =
    ValueNotifier<Alignment>(Alignment.bottomRight);

/// Platform channel to trigger Zoho SalesIQ UI from Flutter.
const MethodChannel _salesIqChannel =
    MethodChannel('peers_global_geeni/salesiq');

/// Top-level background message handler for Firebase Cloud Messaging (FCM).
///
/// This is invoked when a push notification is received while the app is in
/// the background or terminated. It runs in its own isolate, so we must
/// re-initialize Firebase here.
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  debugPrint(
    '[FCM] Background message: '
    'id=${message.messageId}, '
    'title=${message.notification?.title}, '
    'body=${message.notification?.body}, '
    'data=${message.data}',
  );
}

void main() async {
  // Ensure Flutter bindings are initialized before Firebase or any plugins.
  WidgetsFlutterBinding.ensureInitialized();

  // Allow self-signed certs for peersunity.com API (fixes CERTIFICATE_VERIFY_FAILED)
  http_overrides.initHttpOverrides();

  // Initialize Firebase (core SDK).
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Register the background message handler before any other messaging usage.
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  // Initialize FCM permissions, token handling, and foreground listeners.
  await PushNotificationService.instance.init();

  // Listen for foreground FCM messages and show a WhatsApp-style
  // in‑app banner when a chat message arrives while the app is open.
  // Respects the user's "Chat Alerts" setting.
  FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
    final chatAlertsOn = await SettingsPreferencesService.getChatAlerts();
    if (!chatAlertsOn) return;

    final notification = message.notification;
    final data = message.data;

    final title =
        notification?.title ?? data['title']?.toString() ?? 'New message';
    final body = notification?.body ?? data['body']?.toString() ?? '';

    final chatId = data['chat_id']?.toString();
    final userId =
        data['user_id']?.toString() ?? data['sender_id']?.toString();
    final avatarUrl = data['sender_avatar']?.toString();

    if (title.isEmpty && body.isEmpty) return;

    _showInAppChatNotificationBanner(
      title: title,
      body: body,
      chatId: chatId,
      userId: userId,
      avatarUrl: avatarUrl,
    );
  });

  runApp(
    Sizer(
      builder: (context, orientation, deviceType) {
        return const MyApp();
      },
    ),
  );
}

/// MyApp - Root widget of the application
/// 
/// Provides BLoCs for state management:
/// - AuthBloc: Manages authentication state
/// - LoginBloc: Handles login business logic
/// - RegisterBloc: Handles registration business logic
/// 
/// Uses SplashScreen as the initial route, which checks authentication
/// and navigates to appropriate screen (HomeScreen or WelcomeScreen)
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Initialize services
    final authApiService = AuthApiService();
    final authService = AuthService();
    final storageService = StorageService();

    return MultiBlocProvider(
      providers: [
        // Auth BLoC for managing authentication state
        BlocProvider<AuthBloc>(
          create: (context) => AuthBloc(storageService: storageService),
        ),
        // Login BLoC for login functionality
        BlocProvider<LoginBloc>(
          create: (context) => LoginBloc(authApiService: authApiService),
        ),
        // Register BLoC for registration functionality
        BlocProvider<RegisterBloc>(
          create: (context) => RegisterBloc(authService: authService),
        ),
        // Post Feed BLoC for managing posts feed
        BlocProvider<PostFeedBloc>(
          create: (context) => PostFeedBloc(),
        ),
        // Coin BLoC for managing coins
        BlocProvider<CoinBloc>(
          create: (context) => CoinBloc(),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Unity App',
        navigatorKey: rootNavigatorKey,
        builder: (context, child) {
          final mediaQuery = MediaQuery.of(context);
          final clampedTextScaler = mediaQuery.textScaler.clamp(
            minScaleFactor: 0.85,
            maxScaleFactor: 1.3,
          );

          // Wrap every screen in a Stack so we can show a single,
          // global floating Peers Global Geeni button in the
          // bottom‑right corner without duplicating code per screen.
          final wrappedChild = MediaQuery(
            data: mediaQuery.copyWith(textScaler: clampedTextScaler),
            child: child!,
          );

          return Stack(
            children: [
              wrappedChild,
              // Global floating Peers Global Geeni launcher button.
              // Hidden while the support modal is open (genieVisibleNotifier).
              ValueListenableBuilder<bool>(
                valueListenable: genieVisibleNotifier,
                builder: (_, visible, __) {
                  if (!visible) return const SizedBox.shrink();
                  return ValueListenableBuilder<Alignment>(
                    valueListenable: genieAlignmentNotifier,
                    builder: (_, alignment, __) {
                      return Align(
                        alignment: alignment,
                        child: SafeArea(
                          minimum: const EdgeInsets.only(right: 16),
                          child: Padding(
                            padding: const EdgeInsets.only(
                              bottom: 32.0 + kBottomNavigationBarHeight,
                            ),
                            child: const _PeersGlobalGeeniButton(),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ],
          );
        },
        theme: ThemeData(
          primaryColor: AppColor.primary,
          useMaterial3: true,
          fontFamily: null, // Uses system font for better accessibility
          
          // Color Scheme
          colorScheme: ColorScheme.fromSeed(
            seedColor: AppColor.primary,
            primary: AppColor.primary,
            secondary: AppColor.secondary,
            surface: AppColor.background,
            error: AppColor.error,
          ),
          
          // Scaffold Background
          scaffoldBackgroundColor: AppColor.background,
          
          // AppBar Theme
          appBarTheme: AppBarTheme(
            titleTextStyle: AppTypography.appBarTitle,
            elevation: 0,
            scrolledUnderElevation: 0.5,
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            iconTheme: const IconThemeData(color: AppColor.textHeading),
            actionsIconTheme: const IconThemeData(color: AppColor.textHeading),
          ),
          
          // Text Theme - Maps to Material 3 text styles
          textTheme: TextTheme(
            // Display styles (for large headlines)
            displayLarge: AppTypography.headingLarge,
            displayMedium: AppTypography.headingMedium,
            displaySmall: AppTypography.title,
            
            // Headline styles
            headlineLarge: AppTypography.headingLarge,
            headlineMedium: AppTypography.headingMedium,
            headlineSmall: AppTypography.title,
            
            // Title styles
            titleLarge: AppTypography.title,
            titleMedium: AppTypography.titleSmall,
            titleSmall: AppTypography.cardTitle,
            
            // Body styles
            bodyLarge: AppTypography.body,
            bodyMedium: AppTypography.bodyMedium,
            bodySmall: AppTypography.bodySmall,
            
            // Label styles
            labelLarge: AppTypography.label,
            labelMedium: AppTypography.labelMedium,
            labelSmall: AppTypography.labelSmall,
          ),
          
          // Elevated Button Theme
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              textStyle: AppTypography.button,
              backgroundColor: AppColor.buttonPrimary,
              foregroundColor: AppColor.textOnPrimary,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          
          // Outlined Button Theme
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              textStyle: AppTypography.button,
              foregroundColor: AppColor.primary,
              side: const BorderSide(color: AppColor.primary),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          
          // Text Button Theme
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
              textStyle: AppTypography.button,
              foregroundColor: AppColor.primary,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            ),
          ),
          
          // Input Decoration Theme
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: AppColor.inputBackground,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            hintStyle: AppTypography.inputHint,
            labelStyle: AppTypography.inputLabel,
            errorStyle: AppTypography.caption.withColor(AppColor.error),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColor.inputBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColor.inputBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColor.inputBorderFocused, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColor.error),
            ),
          ),
          
          // Card Theme
          cardTheme: CardThemeData(
            color: AppColor.cardBackground,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: AppColor.cardBorder, width: 1),
            ),
          ),
          
          // Divider Theme
          dividerTheme: const DividerThemeData(
            color: AppColor.divider,
            thickness: 1,
            space: 1,
          ),
          
          // Tab Bar Theme
          tabBarTheme: TabBarThemeData(
            labelStyle: AppTypography.tabLabelSelected,
            unselectedLabelStyle: AppTypography.tabLabel,
            labelColor: AppColor.primary,
            unselectedLabelColor: AppColor.textSecondary,
            indicatorColor: AppColor.primary,
            indicatorSize: TabBarIndicatorSize.tab,
          ),
          
          // Bottom Navigation Theme
          bottomNavigationBarTheme: BottomNavigationBarThemeData(
            backgroundColor: Colors.white,
            selectedItemColor: AppColor.primary,
            unselectedItemColor: AppColor.textSecondary,
            selectedLabelStyle: AppTypography.bottomNavLabel.withColor(AppColor.primary),
            unselectedLabelStyle: AppTypography.bottomNavLabel,
            type: BottomNavigationBarType.fixed,
            elevation: 8,
          ),
          
          // Dialog Theme
          dialogTheme: DialogThemeData(
            titleTextStyle: AppTypography.dialogTitle,
            contentTextStyle: AppTypography.dialogBody,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          
          // Snackbar Theme
          snackBarTheme: SnackBarThemeData(
            backgroundColor: AppColor.textHeading,
            contentTextStyle: AppTypography.body.withColor(Colors.white),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          
          // Chip Theme
          chipTheme: ChipThemeData(
            labelStyle: AppTypography.labelSmall,
            backgroundColor: AppColor.backgroundSecondary,
            selectedColor: AppColor.primaryUltraLight,
            side: BorderSide.none,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
        // SplashScreen checks token and navigates accordingly
        home: const SplashScreen(),
      ),
    );
  }
}

/// Global Peers Global Geeni floating button (bottom‑right).
///
/// Uses the custom asset `assets/peersglobalgeeni.png`.
class _PeersGlobalGeeniButton extends StatelessWidget {
  const _PeersGlobalGeeniButton();

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return GestureDetector(
      onPanUpdate: (details) {
        // Convert pixel drag delta into alignment delta in the [-1, 1] range.
        final current = genieAlignmentNotifier.value;
        final dx = current.x + (details.delta.dx / (size.width / 2));
        final dy = current.y + (details.delta.dy / (size.height / 2));

        // Clamp within the screen bounds so the button stays visible.
        genieAlignmentNotifier.value = Alignment(
          dx.clamp(-1.0, 1.0),
          dy.clamp(-1.0, 1.0),
        );
      },
      onTap: () {
        final navigatorContext = rootNavigatorKey.currentState?.context;
        if (navigatorContext != null) {
          genieVisibleNotifier.value = false;
          showSupportOptionsModal(
            navigatorContext,
            onClosed: () => genieVisibleNotifier.value = true,
          );
        }
      },
      child: SizedBox(
        // Slightly larger size so Geeni feels more prominent.
        width: 72,
        height: 72,
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            // Match HomeScreen app bar background (light blue).
            color: Colors.blue.shade50,
          ),
          padding: const EdgeInsets.all(4),
          child: ClipOval(
            child: Image.asset(
              'assets/peersglobalgeeni.png',
              fit: BoxFit.cover,
            ),
          ),
        ),
      ),
    );
  }
}

/// Shows a WhatsApp-style in‑app notification banner at the top of the
/// current screen when a new chat message arrives while the app is open.
void _showInAppChatNotificationBanner({
  required String title,
  required String body,
  String? chatId,
  String? userId,
  String? avatarUrl,
}) {
  final navigator = rootNavigatorKey.currentState;
  if (navigator == null) return;

  final overlay = navigator.overlay;
  if (overlay == null) return;

  late OverlayEntry entry;

  // Play sound only if user has Notification Sound on (handled inside playSoundOnly).
  CoinNotificationDialog.playSoundOnly();

  entry = OverlayEntry(
    builder: (context) {
      final mediaQuery = MediaQuery.of(context);
      final topPadding = mediaQuery.padding.top + 8;

      return Positioned(
        top: topPadding,
        left: 8,
        right: 8,
        child: Material(
          color: Colors.transparent,
          child: Dismissible(
            key: UniqueKey(),
            direction: DismissDirection.horizontal,
            onDismissed: (_) {
              if (entry.mounted) {
                entry.remove();
              }
            },
            child: GestureDetector(
              onTap: () {
                if (entry.mounted) {
                  entry.remove();
                }
                _handleChatNotificationTap(
                  chatId: chatId,
                  userId: userId,
                );
              },
              child: AnimatedOpacity(
                opacity: 1.0,
                duration: const Duration(milliseconds: 150),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF075E54), // WhatsApp-style green
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.28),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      CircleAvatar(
                        radius: AppAvatarSizes.large,
                        backgroundColor: Colors.white24,
                        backgroundImage: (avatarUrl != null &&
                                avatarUrl.isNotEmpty)
                            ? NetworkImage(avatarUrl)
                            : null,
                        child: (avatarUrl == null || avatarUrl.isEmpty)
                            ? Text(
                                title.isNotEmpty
                                    ? title[0].toUpperCase()
                                    : '?',
                                style: AppTypography.titleSmall
                                    .withColor(Colors.white),
                              )
                            : null,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'New message',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.captionSmall
                                  .withColor(Colors.white70),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.bodyMedium
                                  .withColor(Colors.white)
                                  .semiBold,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              body,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.bodySmall
                                  .withColor(Colors.white),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.chat_bubble_rounded,
                        color: Colors.white70,
                        size: 22,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  overlay.insert(entry);

  // Auto-dismiss a little after 3 seconds to ensure the banner is
  // fully visible for at least 3 seconds on screen unless the user
  // swipes it away manually.
  Future.delayed(const Duration(milliseconds: 3200), () {
    if (entry.mounted) {
      entry.remove();
    }
  });
}

/// Handles tapping the in‑app chat notification banner by navigating
/// to the appropriate `ChatScreen`.
Future<void> _handleChatNotificationTap({
  String? chatId,
  String? userId,
}) async {
  final navigator = rootNavigatorKey.currentState;
  if (navigator == null) return;

  try {
    final chatService = ChatService();
    Chat? chat;

    // 1) If we have a chat id, try to find it from the chat list.
    if (chatId != null && chatId.isNotEmpty) {
      final chats = await chatService.getChats(perPage: 200);
      chat = chats.firstWhere(
        (c) => c.id == chatId,
        orElse: () => Chat(
          id: '',
          user1Id: '',
          user2Id: '',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );
      if (chat.id.isEmpty) {
        chat = null;
      }
    }

    // 2) Fallback: if we only know the other user's id, create/fetch chat.
    if (chat == null &&
        userId != null &&
        userId.isNotEmpty) {
      chat = await chatService.createOrGetChatWithUser(userId);
    }

    if (chat == null) {
      return;
    }

    await navigator.push(
      MaterialPageRoute(
        builder: (_) => ChatScreen(chat: chat!),
      ),
    );
  } catch (_) {
    // Silently ignore navigation errors so they do not crash the app.
  }
}

