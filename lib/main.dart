import 'package:flutter/material.dart';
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
    if (dart.library.io) 'package:unity/http_overrides_io.dart'
    as http_overrides;
import 'package:unity/screen/splash_screen.dart';
import 'package:unity/services/auth_api_service.dart';
import 'package:unity/services/auth_service.dart';
import 'package:unity/services/push_notification_service.dart';
import 'package:unity/services/settings_preferences_service.dart';
import 'package:unity/services/storage_service.dart';
import 'package:unity/theme/app_theme.dart';
import 'package:unity/utils/chat_notification_helper.dart';
import 'package:unity/services/deep_link_service.dart';

import 'package:unity/bloc/chat_list/chat_list_bloc.dart';
import 'package:unity/bloc/chat_list/chat_list_event.dart';
import 'package:unity/services/chat_cache_service.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/services/connection_service.dart';

/// Global navigator key so we can show in‑app notification banners and
/// navigate to screens from anywhere (including FCM listeners).
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

/// Top-level background message handler for Firebase Cloud Messaging (FCM).
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint('[FCM] Background message: id=${message.messageId}');
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Allow self-signed certs (api fix)
  http_overrides.initHttpOverrides();

  // Initialize Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  // Initialize Services
  await PushNotificationService.instance.init();
  DeepLinkService.instance.init();

  // Listen for foreground FCM messages
  FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
    final chatAlertsOn = await SettingsPreferencesService.getChatAlerts();
    if (!chatAlertsOn) return;

    final notification = message.notification;
    final data = message.data;

    final title = notification?.title ?? data['title']?.toString() ?? 'New message';
    final body = notification?.body ?? data['body']?.toString() ?? '';
    if (title.isEmpty && body.isEmpty) return;

    ChatNotificationHelper.showInAppChatNotificationBanner(
      navigatorKey: rootNavigatorKey,
      title: title,
      body: body,
      chatId: data['chat_id']?.toString(),
      userId: data['user_id']?.toString() ?? data['sender_id']?.toString(),
      avatarUrl: data['sender_avatar']?.toString(),
    );

    // Instant Chat List Update (WhatsApp style)
    // If a notification comes in, we trigger a background refresh of the chat list
    // so the dots and messages are updated before the user even opens the screen.
    try {
      final context = rootNavigatorKey.currentContext;
      if (context != null) {
        context.read<ChatListBloc>().add(const FetchChatList(showLoading: false));
      }
    } catch (_) {}
  });

  runApp(
    Sizer(
      builder: (context, orientation, deviceType) => const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final authApiService = AuthApiService();
    final authService = AuthService();
    final storageService = StorageService();

    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>(create: (context) => AuthBloc(storageService: storageService)),
        BlocProvider<LoginBloc>(create: (context) => LoginBloc(authApiService: authApiService)),
        BlocProvider<RegisterBloc>(create: (context) => RegisterBloc(authService: authService)),
        BlocProvider<PostFeedBloc>(create: (context) => PostFeedBloc()),
        BlocProvider<CoinBloc>(create: (context) => CoinBloc()),
        BlocProvider<ChatListBloc>(
          create: (context) => ChatListBloc(
            chatService: ChatService(),
            connectionService: ConnectionService(),
            cacheService: ChatCacheService(),
          ),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Unity App',
        navigatorKey: rootNavigatorKey,
        theme: AppTheme.lightTheme,
        home: const SplashScreen(),
        builder: (context, child) {
          final mediaQuery = MediaQuery.of(context);
          return MediaQuery(
            data: mediaQuery.copyWith(
              textScaler: mediaQuery.textScaler.clamp(
                minScaleFactor: 0.85, 
                maxScaleFactor: 1.3,
              ),
            ),
            child: child!,
          );
        },
      ),
    );
  }
}
