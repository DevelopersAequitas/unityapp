import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/app_environment.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/services/deep_link_service.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import 'social_auth_helper.dart';

class GoogleAuthHelper {
  GoogleAuthHelper._();

  static bool _isProcessingCode = false;
  static String? _lastProcessedCode;

  static String get defaultRedirectUri {
    try {
      final uri = Uri.parse(AppEnvironment.baseUrl);
      if (uri.scheme.isNotEmpty && uri.authority.isNotEmpty) {
        if (!AppEnvironment.isDevEnvironmentActive &&
            uri.authority.contains(AppEnvironment.defaultDevDomain)) {
          return 'https://${AppEnvironment.defaultProdDomain}/api/v1/auth/google/callback';
        }
        return '${uri.scheme}://${uri.authority}/api/v1/auth/google/callback';
      }
    } catch (_) {}
    return 'https://${AppEnvironment.defaultProdDomain}/api/v1/auth/google/callback';
  }

  static Future<void> start({
    required BuildContext context,
    VoidCallback? onStartLoading,
    VoidCallback? onStopLoading,
  }) async {
    final remoteDataSource = AuthRemoteDataSourceImpl(dioClient: DioClient());
    final appLinks = AppLinks();
    StreamSubscription<Uri>? appLinkSub;
    final completer = Completer<String?>();

    void handleCallbackUri(Uri uri) {
      debugPrint('[GoogleAuthHelper] 🔗 Received Callback URI: $uri');
      final isGoogleCallback =
          (uri.scheme == 'peersunity' && uri.path.contains('google')) ||
          uri.path.contains('/auth/google/callback') ||
          (uri.queryParameters.containsKey('code') &&
              (uri.toString().toLowerCase().contains('google') ||
                  uri.toString().toLowerCase().contains('peersglobal') ||
                  uri.toString().toLowerCase().contains('peersunity')));

      if (isGoogleCallback) {
        final code = uri.queryParameters['code'];
        if (code != null && code.isNotEmpty && !completer.isCompleted) {
          debugPrint('[GoogleAuthHelper] 🎯 Captured Google OAuth Code: $code');
          completer.complete(code.trim());
        }
      }
    }

    try {
      onStartLoading?.call();

      // 1. Get OAuth authorization URL
      final authUrl = await remoteDataSource.getGoogleAuthUrl(defaultRedirectUri);
      onStopLoading?.call();

      if (!context.mounted) return;

      // 2. Wire up both AppLinks stream & DeepLinkService hook
      DeepLinkService.instance.onGoogleCallback = handleCallbackUri;

      appLinkSub = appLinks.uriLinkStream.listen(
        handleCallbackUri,
        onError: (err) {
          debugPrint('[GoogleAuthHelper] AppLinks error: $err');
        },
      );

      // 3. Launch Chrome Custom Tab / Safari View Controller
      final uri = Uri.parse(authUrl);
      bool launched = false;
      try {
        debugPrint('[GoogleAuthHelper] 🌐 Launching via inAppBrowserView: $uri');
        launched = await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
      } catch (e) {
        debugPrint('[GoogleAuthHelper] ⚠️ inAppBrowserView failed: $e');
      }

      if (!launched) {
        try {
          launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
        } catch (_) {}
      }

      // 4. Wait for callback code
      final code = await completer.future.timeout(
        const Duration(minutes: 2),
        onTimeout: () => null,
      );

      // Cleanup
      DeepLinkService.instance.onGoogleCallback = null;
      await appLinkSub.cancel();
      try {
        await closeInAppWebView();
      } catch (_) {}

      if (code == null || code.isEmpty || !context.mounted) {
        return;
      }

      await processOAuthCode(context, code);
    } catch (e) {
      DeepLinkService.instance.onGoogleCallback = null;
      await appLinkSub?.cancel();
      onStopLoading?.call();
      if (context.mounted) {
        _dismissLoadingDialog(context);
        AppSnackBar.showError(
          context,
          'Google sign-in was interrupted. Please try again.',
        );
      }
    }
  }

  static Future<void> processOAuthCode(BuildContext context, String code) async {
    final cleanCode = code.trim();
    if (_isProcessingCode || _lastProcessedCode == cleanCode) {
      return;
    }
    _isProcessingCode = true;
    _lastProcessedCode = cleanCode;

    final remoteDataSource = AuthRemoteDataSourceImpl(dioClient: DioClient());
    try {
      _showLoadingDialog(context, 'Signing you in with Google...');

      final response = await remoteDataSource.loginWithGoogle(
        idToken: cleanCode,
        serverAuthCode: cleanCode,
      );

      final navContext =
          DeepLinkService.instance.navigatorKey.currentContext ?? context;

      if (navContext.mounted) {
        _dismissLoadingDialog(navContext);

        if (response.user != null &&
            response.token != null &&
            response.token!.isNotEmpty) {
          final hasPhone =
              response.user!.phone != null &&
              response.user!.phone!.trim().isNotEmpty;
          final result = hasPhone
              ? SocialAuthResult.successExisting(
                  user: response.user!,
                  token: response.token!,
                )
              : SocialAuthResult(
                  isSuccess: true,
                  isExistingUser: false,
                  user: response.user,
                  sessionToken: response.token,
                  socialUser: SocialAuthUser(
                    provider: 'google',
                    providerUserId: response.user!.id,
                    email: response.user!.email,
                    firstName: response.user!.firstName ?? '',
                    lastName: response.user!.lastName ?? '',
                    photoUrl: response.user!.avatarUrl,
                    token: response.token,
                  ),
                );
          await SocialAuthHelper.completeSocialSignIn(
            navContext,
            result,
            fallbackError: 'Google sign-in failed. Please try again.',
          );
        } else {
          final user = response.user;
          final socialUser = SocialAuthUser(
            provider: 'google',
            providerUserId: user?.id ?? '',
            email: user?.email ?? '',
            firstName: user?.firstName ?? '',
            lastName: user?.lastName ?? '',
            photoUrl: user?.avatarUrl,
            token: response.token,
          );
          await SocialAuthHelper.completeSocialSignIn(
            navContext,
            SocialAuthResult.successNew(socialUser),
            fallbackError: 'Google sign-in failed. Please try again.',
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        _dismissLoadingDialog(context);
        AppSnackBar.showError(
          context,
          'Google sign-in failed. Please try again.',
        );
      }
    } finally {
      _isProcessingCode = false;
    }
  }

  static void _showLoadingDialog(BuildContext context, String message) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Row(
              children: [
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator.adaptive(strokeWidth: 2.5),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    message,
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static void _dismissLoadingDialog(BuildContext context) {
    if (Navigator.of(context, rootNavigator: true).canPop()) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }
}
