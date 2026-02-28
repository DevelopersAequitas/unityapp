import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

/// Support phone number for "Call us now". Set to your real number (e.g. +1234567890).
/// If empty, "Call us now" will still open the phone dialer so the user can type a number.
const String supportPhoneNumber = '';

const _salesIqChannel = MethodChannel('peers_global_geeni/salesiq');

/// Called when the support modal is closed (dismissed). Used to show the Genie button again.
typedef OnSupportModalClosed = void Function();

/// Shows the Peers Global support widget as a **modal overlay** when user taps Genie.
/// [onClosed] is called when the sheet is dismissed so the Genie button can be shown again.
void showSupportOptionsModal(
  BuildContext context, {
  OnSupportModalClosed? onClosed,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => const _SupportOptionsWidget(),
  ).whenComplete(() => onClosed?.call());
}

/// Support options widget: "Peers Global" header + Chat / Call cards.
/// Used inside the modal bottom sheet (no back button, no full screen).
class _SupportOptionsWidget extends StatelessWidget {
  const _SupportOptionsWidget();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColor.background,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(context),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              child: Column(
                children: [
                  _buildOptionCard(
                    context: context,
                    icon: Icons.chat_bubble_outline,
                    iconColor: AppColor.primaryUltraLight,
                    label: 'Chat with us now',
                    onTap: () => _onChatTap(context),
                  ),
                  const SizedBox(height: 12),
                  _buildOptionCard(
                    context: context,
                    icon: Icons.phone_outlined,
                    iconColor: AppColor.primaryUltraLight,
                    label: 'Call us now',
                    onTap: () => _onCallTap(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      decoration: const BoxDecoration(
        color: AppColor.primary,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColor.textOnPrimary.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Color(0x26000000),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              Icons.support_agent,
              size: 32,
              color: AppColor.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Peers Global',
            style: AppTypography.headingLarge.copyWith(
              color: AppColor.textOnPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'We are here to help you!',
            style: AppTypography.body.copyWith(
              color: AppColor.textOnPrimary.withValues(alpha: 0.95),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionCard({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: AppColor.cardBackground,
      borderRadius: BorderRadius.circular(16),
      elevation: 1,
      shadowColor: AppColor.cardShadow,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: iconColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 26, color: AppColor.primary),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.title.copyWith(color: AppColor.textPrimary),
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: AppColor.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _onChatTap(BuildContext context) {
    _openZohoSalesIQ();
    Navigator.of(context).pop();
  }

  void _onCallTap(BuildContext context) async {
    await _openPhoneCall(context);
    if (context.mounted) Navigator.of(context).pop();
  }

  Future<void> _openZohoSalesIQ() async {
    try {
      await _salesIqChannel.invokeMethod('openSalesIQ');
    } catch (e, stack) {
      debugPrint('Failed to open Zoho SalesIQ: $e');
      debugPrint('$stack');
    }
  }

  Future<void> _openPhoneCall(BuildContext context) async {
    final number = supportPhoneNumber.trim();
    final uri = number.isEmpty
        ? Uri.parse('tel:')
        : Uri(scheme: 'tel', path: number.replaceAll(RegExp(r'[\s\-\(\)]'), ''));

    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to open phone dialer.')),
        );
      } else if (number.isEmpty && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'To show your support number when calling, set supportPhoneNumber in lib/screen/support_options_screen.dart',
            ),
            duration: Duration(seconds: 4),
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to open phone dialer.')),
        );
      }
    }
  }
}
