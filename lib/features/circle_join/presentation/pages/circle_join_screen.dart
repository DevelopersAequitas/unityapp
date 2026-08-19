import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/features/subscription/presentation/screens/subscription_screen.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/shared_widgets/platform_back_button.dart';
import 'package:unity/services/app_config_service.dart';
import 'package:unity/core/constants/app_environment.dart';
import '../bloc/circle_join_bloc.dart';
import '../../data/repositories_impl/circle_join_repository_impl.dart';
import '../widgets/circle_join_category_hierarchy.dart';

class CircleJoinScreen extends StatefulWidget {
  final String circleId;
  final String? defaultSectorName;
  final int? defaultSectorId;

  const CircleJoinScreen({
    super.key,
    required this.circleId,
    this.defaultSectorName,
    this.defaultSectorId,
  });

  static Route<bool> route({
    required String circleId,
    String? defaultSectorName,
    int? defaultSectorId,
  }) {
    return MaterialPageRoute<bool>(
      builder: (_) => BlocProvider(
        create: (_) => CircleJoinBloc(CircleJoinRepositoryImpl(ApiService()))
          ..add(
            FetchCategoriesEvent(
              circleId,
              defaultSectorName: defaultSectorName,
              defaultSectorId: defaultSectorId,
            ),
          ),
        child: CircleJoinScreen(
          circleId: circleId,
          defaultSectorName: defaultSectorName,
          defaultSectorId: defaultSectorId,
        ),
      ),
    );
  }

  @override
  State<CircleJoinScreen> createState() => _CircleJoinScreenState();
}

class _CircleJoinScreenState extends State<CircleJoinScreen> {
  final TextEditingController _reasonController = TextEditingController();
  final TextEditingController _customCategoryController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    _customCategoryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isFem = AppEnvironment.product == Product.fampreneur;

    return BlocConsumer<CircleJoinBloc, CircleJoinState>(
      listener: (context, state) {
        if (state.isSuccess) {
          Navigator.of(context).pop(true);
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
        return Scaffold(
          backgroundColor: AppColor.background,
          appBar: AppBar(
            backgroundColor: AppColor.background,
            elevation: 0,
            leading: PlatformBackButton(
              color: AppColor.textPrimary,
              onPressed: () => Navigator.of(context).pop(false),
            ),
            title: Text(
              AppConfigService.instance.translate(
                'join_this_circle',
                isFem ? 'Join this Chapter' : 'Join this Circle',
              ),
              style: AppTypography.dialogTitle.copyWith(
                color: AppColor.textPrimary,
              ),
            ),
            centerTitle: false,
          ),
          body: SafeArea(
            child: state.isLoading
                ? Center(
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppColor.primary,
                      ),
                    ),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (state.circleBaseCategory != null) ...[
                          Text(
                            AppConfigService.instance.translate(
                              'circle_category',
                              isFem ? 'Chapter Category' : 'Circle Category',
                            ),
                            style: AppTypography.labelSmall.copyWith(
                              color: AppColor.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _buildFixedCategoryBanner(state),
                          const SizedBox(height: 24),
                        ],
                        if (state.sectors.isNotEmpty) ...[
                          CircleJoinCategoryHierarchy(
                            state: state,
                            customCategoryController: _customCategoryController,
                          ),
                          const SizedBox(height: 24),
                        ],
                        Text(
                          'Why do you want to join?',
                          style: AppTypography.label.copyWith(
                            color: AppColor.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _reasonController,
                          maxLines: 4,
                          style: AppTypography.body,
                          decoration: _inputDecoration(
                            'Enter your reason',
                            hint:
                                'Tell us why you\'d like to be part of this community',
                          ),
                        ),
                        const SizedBox(height: 32),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: state.isSubmitting || !_canSubmit(state)
                                ? null
                                : () {
                                    String reason =
                                        _reasonController.text.trim();
                                    final customCategory =
                                        _customCategoryController.text.trim();
                                    if (customCategory.isNotEmpty) {
                                      reason =
                                          'Custom Category: $customCategory\n$reason'
                                              .trim();
                                    }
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
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              disabledBackgroundColor: AppColor.primary
                                  .withValues(alpha: 0.5),
                            ),
                            child: state.isSubmitting
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor:
                                          AlwaysStoppedAnimation<Color>(
                                        Colors.white,
                                      ),
                                    ),
                                  )
                                : Text(
                                    'Submit Request',
                                    style: AppTypography.button.copyWith(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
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
      child: Text(
        state.selectedSector?.name ?? state.circleBaseCategory!,
        style: AppTypography.body.copyWith(
          fontWeight: FontWeight.w600,
          color: AppColor.textPrimary,
        ),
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
