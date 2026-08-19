import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import '../bloc/circle_join_bloc.dart';
import 'circle_join_category_hierarchy.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/features/subscription/presentation/screens/subscription_screen.dart';

class CircleJoinDialog extends StatefulWidget {
  final String circleId;

  const CircleJoinDialog({super.key, required this.circleId});

  @override
  State<CircleJoinDialog> createState() => _CircleJoinDialogState();
}

class _CircleJoinDialogState extends State<CircleJoinDialog> {
  final TextEditingController _reasonController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CircleJoinBloc, CircleJoinState>(
      listener: (context, state) {
        if (state.isSuccess) {
          Navigator.of(context).pop(true);
          final bool isFem = AppEnvironment.product == Product.fampreneur;
          if (!isFem && AccessControlService.isFreePeer) {
            Navigator.push(context, SubscriptionScreen.route());
          }
        }
        if (state.error != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.error!),
              backgroundColor: AppColor.error,
            ),
          );
        }
      },
      builder: (context, state) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          backgroundColor: AppColor.background,
          title: Text('Join this Circle', style: AppTypography.dialogTitle),
          contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
          content: state.isLoading
              ? SizedBox(
                  height: 200,
                  child: Center(
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppColor.primary,
                      ),
                    ),
                  ),
                )
              : SizedBox(
                  width: MediaQuery.of(context).size.width * 0.9,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (state.circleBaseCategory != null) ...[
                          Text(
                            'Circle Category',
                            style: AppTypography.labelSmall.copyWith(
                              color: AppColor.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _buildFixedCategoryBanner(state),
                          const SizedBox(height: 24),
                        ],
                        CircleJoinCategoryHierarchy(state: state),
                        const SizedBox(height: 24),
                        Text(
                          'Why do you want to join?',
                          style: AppTypography.label.copyWith(
                            color: AppColor.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _reasonController,
                          maxLines: 3,
                          style: AppTypography.body,
                          decoration: _inputDecoration(
                            'Enter your reason',
                            hint:
                                'Tell us why you\'d like to be part of this community',
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(bottom: 12, right: 8),
              child: Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    child: Text(
                      'Cancel',
                      style: AppTypography.buttonOutline.copyWith(
                        color: AppColor.textSecondary,
                      ),
                    ),
                  ),
                  ElevatedButton(
                    onPressed: state.isSubmitting || !_canSubmit(state)
                        ? null
                        : () {
                            final reason = _reasonController.text.trim();
                            if (reason.isEmpty) return;
                            context.read<CircleJoinBloc>().add(
                              SubmitJoinEvent(
                                circleId: widget.circleId,
                                reason: reason,
                              ),
                            );
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColor.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      disabledBackgroundColor: AppColor.primary.withValues(
                        alpha: 0.5,
                      ),
                    ),
                    child: state.isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        : Text('Submit Request', style: AppTypography.button),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildFixedCategoryBanner(CircleJoinState state) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColor.primary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColor.primary.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          // Icon(Icons.verified_rounded, size: 18, color: AppColor.primary),
          // const SizedBox(width: 12),
          Expanded(
            child: Text(
              state.selectedSector?.name ?? state.circleBaseCategory!,
              style: AppTypography.body.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColor.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _canSubmit(CircleJoinState state) {
    if (state.sectors.isEmpty) return true;
    if (state.selectedSector == null) return false;
    if (state.selectedSector!.children.isNotEmpty) {
      if (state.selectedIndustry == null) return false;
      if (state.selectedIndustry!.children.isNotEmpty) {
        if (state.selectedRole == null) return false;
      }
    }
    return true;
  }

  InputDecoration _inputDecoration(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      hintStyle: AppTypography.inputHint,
      labelStyle: AppTypography.inputLabel.copyWith(
        color: AppColor.textSecondary,
      ),
      filled: true,
      fillColor: AppColor.backgroundLight,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColor.borderLight),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColor.borderLight),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColor.primary, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    );
  }
}
