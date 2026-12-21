import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import '../../../../core/cache/hive_cache_store.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../data/datasources/auth_local_datasource.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/models/user_model.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../widgets/existing_account_dialog.dart';

class SocialAuthUser {
  final String provider; // 'google', 'facebook', 'linkedin', 'apple'
  final String providerUserId;
  final String email;
  final String firstName;
  final String lastName;
  final String? photoUrl;
  final String? dob;
  final String? location;
  final String? token;
  final String? serverAuthCode;

  const SocialAuthUser({
    required this.provider,
    required this.providerUserId,
    required this.email,
    required this.firstName,
    required this.lastName,
    this.photoUrl,
    this.dob,
    this.location,
    this.token,
    this.serverAuthCode,
  });

  String get fullName => '$firstName $lastName'.trim();

  Map<String, dynamic> toJson() => {
    'provider': provider,
    'provider_user_id': providerUserId,
    'email': email,
    'first_name': firstName,
    'last_name': lastName,
    'photo_url': photoUrl,
    if (dob != null) 'dob': dob,
    if (location != null) 'location': location,
  };
}

class SocialAuthResult {
  final bool isSuccess;
  final bool isExistingUser;
  final bool isCancelled;
  final UserModel? user;
  final String? sessionToken;
  final SocialAuthUser? socialUser;
  final String? errorMessage;

  const SocialAuthResult({
    required this.isSuccess,
    this.isExistingUser = false,
    this.isCancelled = false,
    this.user,
    this.sessionToken,
    this.socialUser,
    this.errorMessage,
  });

  factory SocialAuthResult.successExisting({
    required UserModel user,
    required String token,
  }) => SocialAuthResult(
    isSuccess: true,
    isExistingUser: true,
    user: user,
    sessionToken: token,
  );

  factory SocialAuthResult.successNew(SocialAuthUser socialUser) =>
      SocialAuthResult(
        isSuccess: true,
        isExistingUser: false,
        socialUser: socialUser,
      );

  factory SocialAuthResult.cancelled() =>
      const SocialAuthResult(isSuccess: false, isCancelled: true);

  factory SocialAuthResult.failure(String message) =>
      SocialAuthResult(isSuccess: false, errorMessage: message);
}

class SocialAuthHelper {
  SocialAuthHelper._();

  static const String _webClientId =
      '1064828045029-99r9vtr9bi68mn054gege8vup25s0t0j.apps.googleusercontent.com';

  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    serverClientId: _webClientId,
    scopes: ['email', 'profile'],
  );

  static Future<SocialAuthResult> signInWithGoogle(BuildContext context) async {
    try {
      // 1. Reset any stale cached session to ensure fresh ID token with serverClientId
      try {
        await _googleSignIn.signOut();
      } catch (_) {}

      // 2. Trigger Google client-side interactive sign-in
      final account = await _googleSignIn.signIn();
      if (account == null) {
        return SocialAuthResult.cancelled();
      }

      final auth = await account.authentication;
      final idToken = auth.idToken;
      final accessToken = auth.accessToken;
      final serverAuthCode = auth.serverAuthCode;

      debugPrint(
        '[SocialAuthHelper] 🔑 idToken: ${idToken != null && idToken.isNotEmpty ? "FOUND (${idToken.substring(0, idToken.length > 20 ? 20 : idToken.length)}...)" : "NULL"}',
      );
      debugPrint(
        '[SocialAuthHelper] 🔑 accessToken: ${accessToken != null && accessToken.isNotEmpty ? "FOUND" : "NULL"}',
      );

      final tokenToUse = (idToken != null && idToken.isNotEmpty)
          ? idToken
          : (accessToken ?? '');

      if (tokenToUse.isEmpty) {
        return SocialAuthResult.failure(
          'Google authentication failed: missing token credential.',
        );
      }

      final nameParts = (account.displayName ?? '').trim().split(' ');
      final firstName = nameParts.isNotEmpty ? nameParts.first : 'User';
      final lastName = nameParts.length > 1
          ? nameParts.sublist(1).join(' ')
          : '';

      final socialUser = SocialAuthUser(
        provider: 'google',
        providerUserId: account.id,
        email: account.email,
        firstName: firstName,
        lastName: lastName,
        photoUrl: account.photoUrl,
        token: tokenToUse,
        serverAuthCode: serverAuthCode,
      );

      // 2. Validate token on PHP backend
      final remoteDataSource = AuthRemoteDataSourceImpl(dioClient: DioClient());
      try {
        final authResponse = await remoteDataSource.loginWithGoogle(
          idToken: tokenToUse,
          accessToken: accessToken,
          serverAuthCode: serverAuthCode,
          email: account.email,
          name: account.displayName,
          photoUrl: account.photoUrl,
        );

        if (authResponse.user != null &&
            authResponse.token != null &&
            authResponse.token!.isNotEmpty) {
          final hasPhone =
              authResponse.user!.phone != null &&
              authResponse.user!.phone!.isNotEmpty;
          if (hasPhone) {
            return SocialAuthResult.successExisting(
              user: authResponse.user!,
              token: authResponse.token!,
            );
          } else {
            final suWithToken = SocialAuthUser(
              provider: 'google',
              providerUserId: authResponse.user?.id ?? account.id,
              email: account.email,
              firstName: firstName,
              lastName: lastName,
              photoUrl: authResponse.user?.avatarUrl,
              token: authResponse.token,
              serverAuthCode: serverAuthCode,
            );
            return SocialAuthResult(
              isSuccess: true,
              isExistingUser: false,
              user: authResponse.user,
              sessionToken: authResponse.token,
              socialUser: suWithToken,
            );
          }
        }
      } catch (e) {
        debugPrint(
          '[SocialAuthHelper] Google login returned new user or error: $e',
        );
      }

      return SocialAuthResult.successNew(socialUser);
    } catch (e) {
      debugPrint('[SocialAuthHelper] Google sign in exception: $e');
      return SocialAuthResult.failure(
        'Google sign-in was interrupted. Please try again.',
      );
    }
  }

  /// Requests `user_birthday`, `user_location`, and `user_hometown` alongside
  /// `public_profile` and `email`, falling back automatically to basic scopes
  /// if Meta rejects unreviewed extended scopes for non-tester users.
  static const bool _requestExtendedFacebookScopes = true;

  static String? _normalizeFacebookBirthday(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    final isoMatch = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(trimmed);
    if (isoMatch != null) {
      final y = int.tryParse(isoMatch.group(1)!);
      final m = int.tryParse(isoMatch.group(2)!);
      final d = int.tryParse(isoMatch.group(3)!);
      if (y != null &&
          m != null &&
          d != null &&
          m >= 1 &&
          m <= 12 &&
          d >= 1 &&
          d <= 31) {
        return trimmed;
      }
      return null;
    }

    final usMatch = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$').firstMatch(trimmed);
    if (usMatch != null) {
      final m = int.tryParse(usMatch.group(1)!);
      final d = int.tryParse(usMatch.group(2)!);
      final y = int.tryParse(usMatch.group(3)!);
      if (y != null &&
          m != null &&
          d != null &&
          m >= 1 &&
          m <= 12 &&
          d >= 1 &&
          d <= 31) {
        return '${usMatch.group(3)}-${usMatch.group(1)}-${usMatch.group(2)}';
      }
    }
    return null;
  }

  static Future<SocialAuthResult> signInWithFacebook(
    BuildContext context,
  ) async {
    try {
      // 1. Trigger Facebook client-side sign-in (with automatic fallback to basic scopes)
      LoginResult result = await FacebookAuth.instance.login(
        permissions: [
          'public_profile',
          'email',
          if (_requestExtendedFacebookScopes) ...[
            'user_birthday',
            'user_location',
            'user_hometown',
          ],
        ],
      );

      if (_requestExtendedFacebookScopes &&
          result.status == LoginStatus.failed) {
        result = await FacebookAuth.instance.login(
          permissions: const ['public_profile', 'email'],
        );
      }

      if (result.status == LoginStatus.cancelled) {
        return SocialAuthResult.cancelled();
      }

      if (result.status != LoginStatus.success || result.accessToken == null) {
        return SocialAuthResult.failure(
          result.message ?? 'Facebook sign-in failed.',
        );
      }

      final tokenObj = result.accessToken!;
      final accessToken = tokenObj.tokenString;
      final tokenType = tokenObj.type.name;
      final nonce = tokenObj is LimitedToken ? tokenObj.nonce : null;

      // Fetch user profile data via Graph API (with safe fallback when
      // extended scopes or Limited Login Graph calls are unavailable).
      Map<String, dynamic> userData = const {};
      try {
        userData = await FacebookAuth.instance.getUserData(
          fields:
              'id,name,first_name,last_name,email,picture.width(400),birthday,location,hometown',
        );
      } catch (_) {
        try {
          userData = await FacebookAuth.instance.getUserData(
            fields: 'id,name,first_name,last_name,email,picture.width(400)',
          );
        } catch (_) {
          userData = const {};
        }
      }

      final limitedUserId = tokenObj is LimitedToken ? tokenObj.userId : '';
      final limitedUserName = tokenObj is LimitedToken ? tokenObj.userName : '';
      final limitedUserEmail = tokenObj is LimitedToken
          ? (tokenObj.userEmail ?? '')
          : '';

      final fbUserId = (userData['id']?.toString().trim().isNotEmpty ?? false)
          ? userData['id'].toString().trim()
          : limitedUserId;
      final rawFullName =
          (userData['name'] as String?)?.trim().isNotEmpty == true
          ? (userData['name'] as String).trim()
          : (limitedUserName.trim().isNotEmpty
                ? limitedUserName.trim()
                : 'User');
      final email = (userData['email'] as String?)?.trim().isNotEmpty == true
          ? (userData['email'] as String).trim()
          : limitedUserEmail.trim();

      final apiFirstName = (userData['first_name'] as String?)?.trim() ?? '';
      final apiLastName = (userData['last_name'] as String?)?.trim() ?? '';
      final nameParts = rawFullName
          .split(RegExp(r'\s+'))
          .where((s) => s.isNotEmpty)
          .toList();
      final firstName = apiFirstName.isNotEmpty
          ? apiFirstName
          : (nameParts.isNotEmpty ? nameParts.first : rawFullName);
      final lastName = apiLastName.isNotEmpty
          ? apiLastName
          : (nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '');
      final fullName = '$firstName $lastName'.trim().isNotEmpty
          ? '$firstName $lastName'.trim()
          : rawFullName;

      String? photoUrl;
      try {
        final pic = userData['picture'];
        if (pic is Map && pic['data'] is Map) {
          final url = pic['data']['url'] as String?;
          if (url != null && url.trim().isNotEmpty) {
            photoUrl = url.trim();
          }
        }
      } catch (_) {}

      final dob = _normalizeFacebookBirthday(userData['birthday']?.toString());
      String? location;
      final rawLocation = userData['location'];
      if (rawLocation is Map) {
        final locName = rawLocation['name']?.toString().trim() ?? '';
        if (locName.isNotEmpty) location = locName;
      }
      if (location == null) {
        final rawHometown = userData['hometown'];
        if (rawHometown is Map) {
          final homeName = rawHometown['name']?.toString().trim() ?? '';
          if (homeName.isNotEmpty) location = homeName;
        }
      }

      final socialUser = SocialAuthUser(
        provider: 'facebook',
        providerUserId: fbUserId,
        email: email,
        firstName: firstName,
        lastName: lastName,
        photoUrl: photoUrl,
        dob: dob,
        location: location,
        token: accessToken,
      );

      // 2. Validate token on PHP backend
      final remoteDataSource = AuthRemoteDataSourceImpl(dioClient: DioClient());
      try {
        final authResponse = await remoteDataSource.loginWithFacebook(
          accessToken: accessToken,
          facebookId: fbUserId,
          email: email,
          name: fullName,
          firstName: firstName,
          lastName: lastName,
          photoUrl: photoUrl,
          dob: dob,
          location: location,
          tokenType: tokenType,
          nonce: nonce,
        );

        if (authResponse.user != null &&
            authResponse.token != null &&
            authResponse.token!.isNotEmpty) {
          final hasPhone =
              authResponse.user!.phone != null &&
              authResponse.user!.phone!.isNotEmpty;
          if (hasPhone) {
            return SocialAuthResult.successExisting(
              user: authResponse.user!,
              token: authResponse.token!,
            );
          } else {
            final suWithToken = SocialAuthUser(
              provider: 'facebook',
              providerUserId: authResponse.user?.id ?? fbUserId,
              email: email,
              firstName: firstName,
              lastName: lastName,
              photoUrl: photoUrl,
              dob: dob,
              location: location,
              token: authResponse.token,
            );
            return SocialAuthResult(
              isSuccess: true,
              isExistingUser: false,
              user: authResponse.user,
              sessionToken: authResponse.token,
              socialUser: suWithToken,
            );
          }
        }
      } catch (e) {
        debugPrint(
          '[SocialAuthHelper] Facebook login returned new user or error: $e',
        );
      }

      return SocialAuthResult.successNew(socialUser);
    } catch (e) {
      debugPrint('[SocialAuthHelper] Facebook sign in exception: $e');
      return SocialAuthResult.failure(
        'Facebook sign-in was interrupted. Please try again.',
      );
    }
  }

  /// Apple Developer Services ID (must match backend `APPLE_CLIENT_ID`).
  /// Required only for Android/Web OAuth redirects; iOS uses the native app ID.
  static const String _appleServicesId = 'com.peersunity.signin';

  static String _sha256ofString(String input) {
    final bytes = utf8.encode(input);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  static Future<SocialAuthResult> signInWithApple(BuildContext context) async {
    try {
      final isAppleNative = !kIsWeb && (Platform.isIOS || Platform.isMacOS);
      if (!isAppleNative &&
          (_appleServicesId.isEmpty || _appleServicesId.startsWith('<'))) {
        return SocialAuthResult.failure(
          'Apple Sign-In on Android requires configuring the Apple Services ID.',
        );
      }

      final rawNonce = generateNonce();
      final hashedNonce = _sha256ofString(rawNonce);

      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: hashedNonce,
        webAuthenticationOptions: isAppleNative
            ? null
            : WebAuthenticationOptions(
                clientId: _appleServicesId,
                redirectUri: Uri.parse(ApiEndpoints.appleCallbackUrl),
              ),
      );

      final identityToken = credential.identityToken?.trim() ?? '';
      if (identityToken.isEmpty) {
        return SocialAuthResult.failure(
          'Apple authentication failed: missing identity token.',
        );
      }

      final givenName = credential.givenName?.trim() ?? '';
      final familyName = credential.familyName?.trim() ?? '';
      final fullName = '$givenName $familyName'.trim();
      final email = credential.email?.trim() ?? '';

      final remoteDataSource = AuthRemoteDataSourceImpl(dioClient: DioClient());
      final authResponse = await remoteDataSource.loginWithApple(
        identityToken: identityToken,
        authorizationCode: credential.authorizationCode,
        nonce: rawNonce,
        email: email.isNotEmpty ? email : null,
        name: fullName.isNotEmpty ? fullName : null,
        firstName: givenName.isNotEmpty ? givenName : null,
        lastName: familyName.isNotEmpty ? familyName : null,
        platform: (!kIsWeb && Platform.isIOS) ? 'ios' : 'android',
      );

      if (authResponse.user != null &&
          authResponse.token != null &&
          authResponse.token!.isNotEmpty) {
        final user = authResponse.user!;
        final hasPhone = user.phone != null && user.phone!.isNotEmpty;
        if (hasPhone) {
          return SocialAuthResult.successExisting(
            user: user,
            token: authResponse.token!,
          );
        }

        final backendFirst = user.firstName?.trim() ?? '';
        final backendLast = user.lastName?.trim() ?? '';
        final backendNameParts = (user.name ?? '')
            .trim()
            .split(RegExp(r'\s+'))
            .where((s) => s.isNotEmpty)
            .toList();
        final resolvedFirstName = givenName.isNotEmpty
            ? givenName
            : (backendFirst.isNotEmpty
                  ? backendFirst
                  : (backendNameParts.isNotEmpty
                        ? backendNameParts.first
                        : 'User'));
        final resolvedLastName = familyName.isNotEmpty
            ? familyName
            : (backendLast.isNotEmpty
                  ? backendLast
                  : (backendNameParts.length > 1
                        ? backendNameParts.sublist(1).join(' ')
                        : ''));
        final resolvedEmail = email.isNotEmpty ? email : user.email;

        final suWithToken = SocialAuthUser(
          provider: 'apple',
          providerUserId: user.id.isNotEmpty
              ? user.id
              : (credential.userIdentifier ?? ''),
          email: resolvedEmail,
          firstName: resolvedFirstName,
          lastName: resolvedLastName,
          photoUrl: user.avatarUrl,
          token: authResponse.token,
        );
        return SocialAuthResult(
          isSuccess: true,
          isExistingUser: false,
          user: user,
          sessionToken: authResponse.token,
          socialUser: suWithToken,
        );
      }

      return SocialAuthResult.failure(
        authResponse.message.isNotEmpty
            ? authResponse.message
            : 'Apple authentication failed.',
      );
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) {
        return SocialAuthResult.cancelled();
      }
      debugPrint(
        '[SocialAuthHelper] Apple auth error (${e.code}): ${e.message}',
      );
      return SocialAuthResult.failure(
        e.message.isNotEmpty
            ? e.message
            : 'Apple sign-in could not be completed.',
      );
    } catch (e) {
      debugPrint('[SocialAuthHelper] Apple sign in exception: $e');
      final msg = e.toString().replaceFirst('Exception: ', '').trim();
      return SocialAuthResult.failure(
        msg.isNotEmpty
            ? msg
            : 'Apple sign-in was interrupted. Please try again.',
      );
    }
  }

  static Future<void> completeSocialSignIn(
    BuildContext context,
    SocialAuthResult result, {
    required String fallbackError,
  }) async {
    if (result.isCancelled) return;
    if (!result.isSuccess) {
      AppSnackBar.showError(context, result.errorMessage ?? fallbackError);
      return;
    }

    if (result.isExistingUser && result.user != null) {
      final existingUser = result.user!;
      final accountInfo = ExistingAccountInfo.fromUserModel(existingUser);
      final shouldLogin = await ExistingAccountDialog.show(
        context,
        message: 'An account already exists with this profile.',
        account: accountInfo,
        cancelLabel: 'Cancel',
        loginLabel: 'Login',
      );

      if (!context.mounted) return;

      if (shouldLogin == true) {
        final email = existingUser.email.trim();
        final phone = (existingUser.phone ?? '').trim();
        if (email.isNotEmpty) {
          Navigator.of(context).pushNamedAndRemoveUntil(
            AppRoutes.login,
            (route) => route.isFirst,
            arguments: {
              'email': email,
              'autoSendOtp': true,
            },
          );
          return;
        } else if (phone.isNotEmpty) {
          Navigator.of(context).pushNamedAndRemoveUntil(
            AppRoutes.login,
            (route) => route.isFirst,
            arguments: {
              'phone': phone.replaceAll(RegExp(r'[^\d]'), ''),
              'autoSendOtp': true,
            },
          );
          return;
        }

        // Fallback if neither email nor phone is present on user model
        final sessionToken = result.sessionToken;
        if (sessionToken != null && sessionToken.isNotEmpty) {
          final store = HiveCacheStore();
          final localDataSource = AuthLocalDataSourceImpl(cacheStore: store);
          await localDataSource.saveAuthData(
            user: existingUser,
            token: sessionToken,
          );
        }
        if (context.mounted) {
          context.read<AuthBloc>().add(const AuthCheckRequested());
          AppSnackBar.showSuccess(
            context,
            'Welcome back, ${existingUser.name ?? "Member"}!',
          );
          Navigator.of(
            context,
          ).pushNamedAndRemoveUntil(AppRoutes.home, (route) => false);
        }
      } else {
        Navigator.of(
          context,
        ).pushNamedAndRemoveUntil(AppRoutes.authOptions, (route) => route.isFirst);
      }
    } else if (result.socialUser != null) {
      final sessionToken = result.sessionToken ?? result.socialUser?.token;
      if (sessionToken != null && sessionToken.isNotEmpty) {
        final store = HiveCacheStore();
        final localDataSource = AuthLocalDataSourceImpl(cacheStore: store);
        final user = UserModel(
          id: result.socialUser!.providerUserId.isNotEmpty
              ? result.socialUser!.providerUserId
              : 'usr_${DateTime.now().millisecondsSinceEpoch}',
          email: result.socialUser!.email,
          name: result.socialUser!.fullName,
          avatarUrl: result.socialUser!.photoUrl,
        );
        await localDataSource.saveAuthData(user: user, token: sessionToken);
      }
      if (!context.mounted) return;
      Navigator.of(
        context,
      ).pushNamed(AppRoutes.socialRegistration, arguments: result.socialUser);
    }
  }
}
