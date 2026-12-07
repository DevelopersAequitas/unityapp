import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/app_environment.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/services/deep_link_service.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import '../widgets/linkedin_auth_sheet.dart';
import 'social_auth_helper.dart';

class LinkedInAuthHelper {
  LinkedInAuthHelper._();

  static bool _isProcessingCode = false;
  static String? _lastProcessedCode;

  static String get defaultRedirectUri {
    try {
      final uri = Uri.parse(AppEnvironment.baseUrl);
      if (uri.scheme.isNotEmpty && uri.authority.isNotEmpty) {
        if (!AppEnvironment.isDevEnvironmentActive &&
            uri.authority.contains(AppEnvironment.defaultDevDomain)) {
          return 'https://${AppEnvironment.defaultProdDomain}/api/v1/auth/linkedin/callback';
        }
        return '${uri.scheme}://${uri.authority}/api/v1/auth/linkedin/callback';
      }
    } catch (_) {}
    return 'https://${AppEnvironment.defaultProdDomain}/api/v1/auth/linkedin/callback';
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
      debugPrint('[LinkedInAuthHelper] 🔗 Received Callback URI: $uri');
      final isLinkedInCallback =
          (uri.scheme == 'peersunity' && uri.path.contains('linkedin')) ||
          uri.path.contains('/auth/linkedin/callback') ||
          (uri.queryParameters.containsKey('code') &&
              (uri.queryParameters.containsKey('state') ||
                  uri.toString().toLowerCase().contains('linkedin') ||
                  uri.toString().toLowerCase().contains('peersglobal') ||
                  uri.toString().toLowerCase().contains('peersunity')));

      if (isLinkedInCallback) {
        final code = uri.queryParameters['code'];
        if (code != null && code.isNotEmpty && !completer.isCompleted) {
          debugPrint('[LinkedInAuthHelper] 🎯 Captured OAuth Code: $code');
          completer.complete(code.trim());
        }
      }
    }

    try {
      onStartLoading?.call();

      // 1. Get OAuth authorization URL from backend
      final authUrl = await remoteDataSource.getLinkedInAuthUrl(
        defaultRedirectUri,
      );
      onStopLoading?.call();

      if (!context.mounted) return;

      // 2. Wire up both AppLinks stream & DeepLinkService hook
      DeepLinkService.instance.onLinkedInCallback = handleCallbackUri;

      appLinkSub = appLinks.uriLinkStream.listen(
        handleCallbackUri,
        onError: (err) {
          debugPrint('[LinkedInAuthHelper] AppLinks error: $err');
        },
      );

      // Check initial link in case it was already launched
      try {
        final initialUri = await appLinks.getInitialLink();
        if (initialUri != null) {
          handleCallbackUri(initialUri);
        }
      } catch (_) {}

      // 3. Launch Chrome Custom Tab (inAppBrowserView) for a seamless in-app overlay.
      // If the device does not support Custom Tabs (e.g. some Vivo/Oppo roms), fallback to externalApplication.
      final uri = Uri.parse(authUrl);
      bool launched = false;
      try {
        debugPrint('[LinkedInAuthHelper] 🌐 Launching via inAppBrowserView: $uri');
        launched = await launchUrl(
          uri,
          mode: LaunchMode.inAppBrowserView,
        );
      } catch (e) {
        debugPrint('[LinkedInAuthHelper] ⚠️ inAppBrowserView failed: $e');
      }

      // If Custom Tab couldn't launch, fallback to full external browser
      if (!launched) {
        try {
          debugPrint('[LinkedInAuthHelper] 🌐 Launching via externalApplication fallback: $uri');
          launched = await launchUrl(
            uri,
            mode: LaunchMode.externalApplication,
          );
        } catch (e) {
          debugPrint('[LinkedInAuthHelper] ⚠️ externalApplication failed: $e');
        }
      }

      // If browser couldn't open at all, fallback to embedded in-app WebView sheet
      if (!launched && context.mounted) {
        debugPrint('[LinkedInAuthHelper] 📱 Falling back to in-app LinkedInAuthSheet');
        final sheetCode = await showModalBottomSheet<String>(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => LinkedInAuthSheet(
            authUrl: authUrl,
            redirectUri: defaultRedirectUri,
          ),
        );
        if (sheetCode != null && sheetCode.isNotEmpty && !completer.isCompleted) {
          completer.complete(sheetCode.trim());
        }
      }

      // 4. Wait for code from deep link callback (with 2-minute timeout)
      final code = await completer.future.timeout(
        const Duration(minutes: 2),
        onTimeout: () => null,
      );

      // Cleanup listeners
      DeepLinkService.instance.onLinkedInCallback = null;
      await appLinkSub.cancel();

      // Close in-app browser tab if still open
      try {
        await closeInAppWebView();
      } catch (_) {}

      if (code == null || code.isEmpty || !context.mounted) {
        return;
      }

      await processOAuthCode(context, code);
    } catch (e) {
      DeepLinkService.instance.onLinkedInCallback = null;
      await appLinkSub?.cancel();
      onStopLoading?.call();
      if (context.mounted) {
        _dismissLoadingDialog(context);
        final msg = e.toString().replaceAll('Exception:', '').trim();
        AppSnackBar.showError(
          context,
          msg.isNotEmpty
              ? msg
              : 'LinkedIn sign-in was interrupted. Please try again.',
        );
      }
    }
  }

  static Future<void> processOAuthCode(BuildContext context, String code) async {
    final cleanCode = code.trim();
    if (_isProcessingCode || _lastProcessedCode == cleanCode) {
      debugPrint('[LinkedInAuthHelper] ⚠️ Skipping duplicate processOAuthCode for code: $cleanCode');
      return;
    }
    _isProcessingCode = true;
    _lastProcessedCode = cleanCode;

    final remoteDataSource = AuthRemoteDataSourceImpl(dioClient: DioClient());
    try {
      _showLoadingDialog(context, 'Signing you in with LinkedIn...');

      final profile = await remoteDataSource.getLinkedInProfile(
        code: cleanCode,
        redirectUri: defaultRedirectUri,
      );
      AppEnvironment.adjustEnvironmentForIdentifier(
        profile.email,
        phone: profile.phone,
      );

      final navContext = DeepLinkService.instance.navigatorKey.currentContext ?? context;
      if (context.mounted) {
        _dismissLoadingDialog(context);
      } else if (navContext.mounted) {
        _dismissLoadingDialog(navContext);
      }

      // If user is already registered in Peers Unity, perform direct login
      if (profile.isRegistered) {
        try {
          final authResponse = await remoteDataSource.loginWithLinkedIn(
            code: cleanCode,
            redirectUri: defaultRedirectUri,
          );
          final user = authResponse.user;
          final token = authResponse.token;
          if (user != null && token != null && token.isNotEmpty) {
            AppEnvironment.adjustEnvironmentForIdentifier(
              user.email.isNotEmpty ? user.email : profile.email,
              phone: user.phone ?? profile.phone,
            );
            if (navContext.mounted) {
              await SocialAuthHelper.completeSocialSignIn(
                navContext,
                SocialAuthResult.successExisting(
                  user: user,
                  token: token,
                ),
                fallbackError:
                    'LinkedIn sign-in was interrupted. Please try again.',
              );
              return;
            }
          }
        } catch (e) {
          debugPrint('[LinkedInAuthHelper] loginWithLinkedIn error, continuing to register: $e');
        }
      }

      // New LinkedIn user: ensure session token if backend supports creating account on loginWithLinkedIn
      String? sessionToken = profile.token;
      String? createdUserId = profile.linkedinId;
      if (sessionToken == null || sessionToken.isEmpty) {
        try {
          final authResponse = await remoteDataSource.loginWithLinkedIn(
            code: cleanCode,
            redirectUri: defaultRedirectUri,
          );
          if (authResponse.token != null && authResponse.token!.isNotEmpty) {
            sessionToken = authResponse.token;
          }
          if (authResponse.user?.id.isNotEmpty == true) {
            createdUserId = authResponse.user!.id;
          }
        } catch (e) {
          debugPrint('[LinkedInAuthHelper] loginWithLinkedIn for new user note: $e');
        }
      }

      final socialUser = SocialAuthUser(
        provider: 'linkedin',
        providerUserId: createdUserId ?? '',
        email: profile.email,
        firstName: profile.firstName,
        lastName: profile.lastName,
        photoUrl: profile.avatar,
        dob: profile.dob,
        location: profile.city,
        token: sessionToken,
      );

      if (navContext.mounted) {
        await SocialAuthHelper.completeSocialSignIn(
          navContext,
          SocialAuthResult(
            isSuccess: true,
            isExistingUser: false,
            sessionToken: sessionToken,
            socialUser: socialUser,
          ),
          fallbackError: 'LinkedIn sign-in was interrupted. Please try again.',
        );
      } else {
        final nav = DeepLinkService.instance.navigatorKey.currentState;
        nav?.pushNamed(
          AppRoutes.socialRegistration,
          arguments: socialUser,
        );
      }
    } catch (e) {
      final navContext = DeepLinkService.instance.navigatorKey.currentContext ?? context;
      if (context.mounted) {
        _dismissLoadingDialog(context);
      } else if (navContext.mounted) {
        _dismissLoadingDialog(navContext);
      }
      final msg = e.toString().replaceAll('Exception:', '').trim();
      if (navContext.mounted) {
        AppSnackBar.showError(
          navContext,
          msg.isNotEmpty
              ? msg
              : 'LinkedIn sign-in was interrupted. Please try again.',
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
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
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
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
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
