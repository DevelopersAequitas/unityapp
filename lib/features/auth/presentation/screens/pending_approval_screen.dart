import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/bloc/auth/auth_bloc.dart';
import 'package:unity/bloc/auth/auth_event.dart';
import 'package:unity/constants/app_assets.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/screen/login_screen.dart';
import 'package:unity/screen/welcomescreen.dart';
import 'package:unity/features/auth/presentation/screens/register_screen.dart';
import 'package:unity/features/auth/presentation/bloc/register_bloc.dart';
import 'package:unity/features/auth/presentation/bloc/register_event.dart';
import 'package:unity/screen/main_layout_screen.dart';
import 'package:unity/features/subscription/presentation/screens/subscription_screen.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

/// Ultra-smooth, elegant and premium screen shown after registration
/// while awaiting admin approval. Automatically polls in background
/// and logs in seamlessly the instant approval is granted.
class PendingApprovalScreen extends StatefulWidget {
  const PendingApprovalScreen({super.key});

  @override
  State<PendingApprovalScreen> createState() => _PendingApprovalScreenState();
}

class _PendingApprovalScreenState extends State<PendingApprovalScreen> {
  final AuthStorage _authStorage = AuthStorage();
  final ApiService _apiService = ApiService();
  Timer? _pollingTimer;
  bool _isCheckingStatus = false;
  bool _isApproved = false;
  bool _isRejected = false;
  String? _rejectionReason;

  @override
  void initState() {
    super.initState();
    _startPeriodicApprovalCheck();
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  /// Automatically polls the server every 10 seconds to check if admin approved the account
  void _startPeriodicApprovalCheck() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!_isCheckingStatus && !_isApproved && !_isRejected) {
        _checkStatus(isAutoPoll: true);
      }
    });
  }

  /// Verifies if the account has been approved by checking `/profile`
  Future<void> _checkStatus({bool isAutoPoll = false}) async {
    if (_isCheckingStatus) return;

    if (!isAutoPoll) {
      HapticFeedback.lightImpact();
    }
    setState(() => _isCheckingStatus = true);

    try {
      final token = await _authStorage.getToken();
      if (token == null || token.isEmpty) {
        if (!isAutoPoll && mounted) {
          setState(() => _isCheckingStatus = false);
          AppSnackBar.showInfo(
            context,
            'Your account is under review by the community team. We will notify you once approved!',
          );
        } else if (mounted) {
          setState(() => _isCheckingStatus = false);
        }
        return;
      }

      final response = await _apiService.get(
        '/profile',
        requiresAuth: true,
        suppressDialog: true,
      );

      debugPrint('[PendingApproval] Check status response: ${response.statusCode} - ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final body = jsonDecode(response.body);
        Map<String, dynamic> data = {};
        if (body is Map<String, dynamic>) {
          if (body['data'] is Map<String, dynamic>) {
            data = Map<String, dynamic>.from(body['data'] as Map);
          } else {
            data = Map<String, dynamic>.from(body);
          }
        }

        final status = (data['status'] ?? data['approval_status'] ?? '').toString().toLowerCase().trim();
        final isApprovedFlag = data['is_approved'];
        final isActiveFlag = data['is_active'];

        // 1. Check if application was explicitly rejected/declined
        final isRejected = status == 'rejected' ||
            status == 'declined' ||
            status == 'disapproved' ||
            status == 'cancelled' ||
            data['is_rejected'] == true ||
            data['is_rejected'] == 1 ||
            data['is_rejected'] == '1';

        if (isRejected) {
          _isRejected = true;
          _pollingTimer?.cancel();
          await _authStorage.clearPendingApproval();
          await _authStorage.clearToken();
          if (mounted) {
            setState(() {
              _rejectionReason = data['rejection_reason']?.toString() ??
                  data['reason']?.toString() ??
                  data['remarks']?.toString();
              _isCheckingStatus = false;
            });
          }
          return;
        }

        // 2. Check if application is still under review / pending
        final isStillPending = status == 'pending' ||
            status == 'under_review' ||
            status == 'review' ||
            status == 'unapproved' ||
            status == 'submitted' ||
            isApprovedFlag == false ||
            isApprovedFlag == 0 ||
            isApprovedFlag == '0' ||
            isActiveFlag == false ||
            isActiveFlag == 0 ||
            isActiveFlag == '0';

        if (isStillPending) {
          if (mounted) {
            setState(() => _isCheckingStatus = false);
            if (!isAutoPoll) {
              AppSnackBar.showInfo(
                context,
                'Your application is currently under review. We will automatically log you in once approved!',
              );
            }
          }
          return;
        }

        // 3. Application is APPROVED!
        _isApproved = true;
        _isRejected = false;
        _pollingTimer?.cancel();
        await _authStorage.clearPendingApproval();

        if (mounted) {
          setState(() => _isCheckingStatus = false);
          HapticFeedback.mediumImpact();
          context.read<AuthBloc>().add(AuthLoggedIn(token));
          AppSnackBar.showSuccess(context, 'Account approved! Welcome to ${AppEnvironment.appName}!');

          final bool isFampreneur = AppEnvironment.product == Product.fampreneur;
          final bool hasCompletedOffer = await _authStorage.hasCompletedPostApprovalOffer();
          if (!mounted) return;

          if (isFampreneur && !hasCompletedOffer) {
            Navigator.of(context).pushAndRemoveUntil(
              SubscriptionScreen.route(isPostApproval: true),
              (route) => false,
            );
            return;
          }

          Navigator.of(context).pushAndRemoveUntil(
            PageRouteBuilder(
              pageBuilder: (context, animation, secondaryAnimation) =>
                  const MainLayoutScreen(),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) {
                    return FadeTransition(opacity: animation, child: child);
                  },
              transitionDuration: const Duration(milliseconds: 600),
            ),
            (route) => false,
          );
        }
        return;
      } else if (response.statusCode == 403) {
        // Inspect 403 Forbidden body: is it an explicit rejection or simply pending approval?
        String? reason;
        bool isExplicitlyRejected = false;

        try {
          final body = jsonDecode(response.body);
          if (body is Map<String, dynamic>) {
            final rawMessage = (body['message'] ?? body['error'] ?? body['reason'] ?? '').toString();
            final msgLower = rawMessage.toLowerCase();
            final statLower = (body['status'] ?? body['approval_status'] ?? '').toString().toLowerCase();

            isExplicitlyRejected = statLower == 'rejected' ||
                statLower == 'declined' ||
                statLower == 'disapproved' ||
                statLower == 'cancelled' ||
                msgLower.contains('reject') ||
                msgLower.contains('declin') ||
                msgLower.contains('disapprov') ||
                msgLower.contains('cancelled') ||
                msgLower.contains('denied');

            reason = body['rejection_reason']?.toString() ??
                body['reason']?.toString() ??
                (isExplicitlyRejected ? rawMessage : null);
          }
        } catch (_) {}

        if (isExplicitlyRejected) {
          _isRejected = true;
          _pollingTimer?.cancel();
          await _authStorage.clearPendingApproval();
          await _authStorage.clearToken();

          if (mounted) {
            setState(() {
              _rejectionReason = reason;
              _isCheckingStatus = false;
            });
          }
          return;
        }

        // Not explicitly rejected -> The 403 is because user is STILL PENDING approval!
        if (mounted) {
          setState(() {
            _isRejected = false;
            _isCheckingStatus = false;
          });
          if (!isAutoPoll) {
            AppSnackBar.showInfo(
              context,
              'Your application is currently under review. We will automatically log you in once approved!',
            );
          }
        }
        return;
      } else {
        // Any other HTTP code (e.g. 401, 500)
        if (mounted) {
          setState(() => _isCheckingStatus = false);
          if (!isAutoPoll) {
            AppSnackBar.showInfo(
              context,
              'Your application is currently under review. Please check back shortly!',
            );
          }
        }
        return;
      }
    } catch (e) {
      debugPrint('[PendingApproval] Error checking approval status: $e');
      if (mounted) {
        setState(() => _isCheckingStatus = false);
        if (!isAutoPoll) {
          AppSnackBar.showInfo(
            context,
            'Your application is currently under review. We will notify you once approved!',
          );
        }
      }
    }
  }

  void _navigateToWelcome() async {
    _pollingTimer?.cancel();
    await _authStorage.clearPendingApproval();
    await _authStorage.clearToken();
    if (mounted) {
      context.read<RegisterBloc>().add(const ResetRegister());
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const WelcomeScreen()),
        (route) => false,
      );
    }
  }

  void _navigateToRegister() async {
    _pollingTimer?.cancel();
    await _authStorage.clearPendingApproval();
    await _authStorage.clearToken();
    if (mounted) {
      context.read<RegisterBloc>().add(const ResetRegister());
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const RegisterScreen()),
        (route) => false,
      );
    }
  }

  void _navigateToLogin() async {
    _pollingTimer?.cancel();
    await _authStorage.clearPendingApproval();
    await _authStorage.clearToken();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = AppColor.primary;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Stack(
        children: [
          // Background ambient soft glow circles
          Positioned(
            top: -100,
            right: -80,
            child: Container(
              width: 280,
              height: 280,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: (_isRejected ? const Color(0xFFEF4444) : primaryColor).withValues(alpha: 0.08),
              ),
            ).animate().fadeIn(duration: 800.ms),
          ),
          Positioned(
            bottom: -80,
            left: -80,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: (_isRejected ? const Color(0xFFF97316) : const Color(0xFF0FAD91)).withValues(alpha: 0.06),
              ),
            ).animate().fadeIn(duration: 800.ms),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
              child: Column(
                children: [
                  // 1. Top Brand Logo & App Name
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.asset(
                        AppAssets.unityLogo,
                        height: 38,
                        errorBuilder: (_, _, _) => Icon(
                          Icons.diversity_1_rounded,
                          color: primaryColor,
                          size: 36,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        AppEnvironment.appName,
                        style: AppTypography.headingMedium.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                          color: AppColor.textPrimary,
                        ),
                      ),
                    ],
                  ).animate().fadeIn(duration: 500.ms).slideY(begin: -0.15, end: 0),

                  const Spacer(flex: 2),

                  // 2. Central Premium Glass Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(28.0),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24.0),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0F172A).withValues(alpha: 0.06),
                          blurRadius: 28,
                          offset: const Offset(0, 10),
                        ),
                      ],
                      border: Border.all(
                        color: _isRejected ? const Color(0xFFFEE2E2) : const Color(0xFFF1F5F9),
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Animated Hero Icon
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 90,
                              height: 90,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: (_isRejected
                                        ? const Color(0xFFEF4444)
                                        : primaryColor)
                                    .withValues(alpha: 0.08),
                              ),
                            )
                                .animate(onPlay: (c) => c.repeat(reverse: true))
                                .scale(
                                  begin: const Offset(1, 1),
                                  end: const Offset(1.18, 1.18),
                                  duration: 1800.ms,
                                ),
                            Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: _isRejected
                                      ? [const Color(0xFFEF4444), const Color(0xFFDC2626)]
                                      : [primaryColor, primaryColor.withValues(alpha: 0.85)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: (_isRejected ? const Color(0xFFEF4444) : primaryColor)
                                        .withValues(alpha: 0.3),
                                    blurRadius: 16,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: Icon(
                                _isRejected ? Iconsax.close_circle : Iconsax.shield_tick,
                                color: Colors.white,
                                size: 34,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 22),

                        // Status Badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: _isRejected ? const Color(0xFFFEE2E2) : const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: _isRejected ? const Color(0xFFFECACA) : const Color(0xFFFDE68A),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: _isRejected ? const Color(0xFFDC2626) : const Color(0xFFD97706),
                                  shape: BoxShape.circle,
                                ),
                              )
                                  .animate(onPlay: (c) => c.repeat(reverse: true))
                                  .scale(begin: const Offset(0.8, 0.8), end: const Offset(1.3, 1.3), duration: 800.ms),
                              const SizedBox(width: 7),
                              Text(
                                _isRejected ? 'APPLICATION DECLINED' : 'UNDER REVIEW',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: _isRejected ? const Color(0xFF991B1B) : const Color(0xFF92400E),
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Heading
                        Text(
                          _isRejected ? 'Application Not Approved' : 'Application Submitted',
                          style: AppTypography.headingMedium.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: 21,
                            color: AppColor.textPrimary,
                          ),
                          textAlign: TextAlign.center,
                        ),

                        const SizedBox(height: 10),

                        // Subtitle Explanation
                        Text(
                          _isRejected
                              ? 'Thank you for your interest in ${AppEnvironment.appName}. After reviewing your details, the community administrators were unable to approve your application at this time.'
                              : 'Your profile details have been submitted and are being reviewed by the community team. Once approved, the app will log you in automatically.',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColor.textSecondary,
                            height: 1.5,
                            fontSize: 13.5,
                          ),
                          textAlign: TextAlign.center,
                        ),

                        const SizedBox(height: 20),

                        // When rejected: show note / support message
                        if (_isRejected) ...[
                          if (_rejectionReason != null && _rejectionReason!.trim().isNotEmpty) ...[
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF2F2),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFFFEE2E2)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: const [
                                      Icon(Iconsax.info_circle, size: 16, color: Color(0xFFB91C1C)),
                                      SizedBox(width: 6),
                                      Text(
                                        'Reason:',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFFB91C1C),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    _rejectionReason!,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF7F1D1D),
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ] else ...[
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFFE2E8F0)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Iconsax.message_question, size: 18, color: Color(0xFF64748B)),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'If you believe this is a mistake or have questions, please reach out to our team.',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: AppColor.textSecondary,
                                        height: 1.4,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ] else ...[
                          // Steps Progress Indicator
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Row(
                              children: [
                                _buildStepDot(Icons.check_rounded, 'Registered', true),
                                _buildStepConnector(true),
                                _buildStepDot(Icons.hourglass_top_rounded, 'Review', true, isCurrent: true),
                                _buildStepConnector(false),
                                _buildStepDot(Icons.lock_open_rounded, 'Access', false),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ).animate().fadeIn(duration: 600.ms).scale(begin: const Offset(0.95, 0.95), end: const Offset(1, 1)),

                  const Spacer(flex: 3),

                  // 3. Primary Action Button
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 2,
                        shadowColor: primaryColor.withValues(alpha: 0.4),
                      ),
                      onPressed: _isRejected
                          ? _navigateToWelcome
                          : (_isCheckingStatus ? null : () => _checkStatus(isAutoPoll: false)),
                      child: _isRejected
                          ? Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: const [
                                Icon(Icons.home_rounded, size: 18),
                                SizedBox(width: 8),
                                Text(
                                  'Back to Home',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ],
                            )
                          : _isCheckingStatus
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.white,
                                  ),
                                )
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: const [
                                    Icon(Iconsax.refresh, size: 18),
                                    SizedBox(width: 8),
                                    Text(
                                      'Check Approval Status',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.2,
                                      ),
                                    ),
                                  ],
                                ),
                    ),
                  ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.2, end: 0),

                  if (_isRejected) ...[
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: _navigateToRegister,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColor.textSecondary,
                      ),
                      child: Text(
                        'Submit New Application',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColor.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ).animate().fadeIn(delay: 400.ms),
                  ] else ...[
                    const SizedBox(height: 12),

                    // 4. Secondary Action
                    TextButton(
                      onPressed: _navigateToLogin,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColor.textSecondary,
                      ),
                      child: Text(
                        'Sign In with Another Account',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColor.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ).animate().fadeIn(delay: 400.ms),
                  ],

                  const SizedBox(height: 6),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepDot(IconData icon, String label, bool isCompleted, {bool isCurrent = false}) {
    final color = isCurrent
        ? const Color(0xFFD97706)
        : isCompleted
            ? const Color(0xFF0FAD91)
            : const Color(0xFF94A3B8);

    final bgColor = isCurrent
        ? const Color(0xFFFEF3C7)
        : isCompleted
            ? const Color(0xFFE6F7F4)
            : const Color(0xFFF1F5F9);

    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: bgColor,
              shape: BoxShape.circle,
              border: Border.all(color: color.withValues(alpha: 0.5)),
            ),
            child: Icon(icon, color: color, size: 15),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: isCurrent ? FontWeight.bold : FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepConnector(bool isActive) {
    return Container(
      width: 24,
      height: 2,
      margin: const EdgeInsets.only(bottom: 16),
      color: isActive ? const Color(0xFF0FAD91) : const Color(0xFFCBD5E1),
    );
  }
}
