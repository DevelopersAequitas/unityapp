import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import '../bloc/circle_join_bloc.dart';
import 'package:unity/features/circle_join/domain/entities/circle_category.dart';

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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          backgroundColor: AppColor.background,
          title: Text(
            'Join this Circle',
            style: AppTypography.dialogTitle,
          ),
          contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
          content: state.isLoading
              ? const SizedBox(
                  height: 200,
                  child: Center(
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(AppColor.primary),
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
                        Text(
                          'Why do you want to join?',
                          style: AppTypography.label.copyWith(color: AppColor.textPrimary),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _reasonController,
                          maxLines: 3,
                          style: AppTypography.body,
                          decoration: _inputDecoration('Enter your reason', hint: 'Tell us why you\'d like to be part of this community'),
                        ),
                        const SizedBox(height: 24),
                        if (state.circleBaseCategory != null) ...[
                          Text(
                            'Circle Category',
                            style: AppTypography.labelSmall.copyWith(color: AppColor.textSecondary),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            decoration: BoxDecoration(
                              color: AppColor.primary.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColor.primary.withOpacity(0.2)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.verified_rounded, size: 18, color: AppColor.primary),
                                const SizedBox(width: 12),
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
                          ),
                          const SizedBox(height: 24),
                        ],
                        if (state.sectors.isNotEmpty) ...[
                          Row(
                            children: [
                              const Icon(Icons.category_outlined, size: 18, color: AppColor.primary),
                              const SizedBox(width: 8),
                              Text(
                                'Select Hierarchy',
                                style: AppTypography.label.copyWith(color: AppColor.textPrimary),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          
                          // Level 1: Sector
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    'Sector',
                                    style: AppTypography.labelSmall.copyWith(color: AppColor.textSecondary),
                                  ),
                                  if (state.isSectorLocked) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: AppColor.primary.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        'FIXED',
                                        style: AppTypography.captionSmall.copyWith(
                                          color: AppColor.primary,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 8,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 6),
                              DropdownButtonFormField<CircleCategoryEntity>(
                                decoration: _inputDecoration(
                                  state.isSectorLocked ? 'Circle Base Category' : 'Select Sector',
                                ),
                                isExpanded: true,
                                value: state.selectedSector,
                                items: state.sectors.map((s) => _menuItem(s)).toList(),
                                onChanged: state.isSectorLocked 
                                  ? null 
                                  : (val) => context.read<CircleJoinBloc>().add(SelectSectorEvent(val)),
                                style: AppTypography.body.copyWith(
                                  color: state.isSectorLocked ? AppColor.textPrimary : null,
                                ),
                                icon: state.isSectorLocked 
                                  ? const Icon(Icons.lock_outline_rounded, size: 16, color: AppColor.textTertiary)
                                  : const Icon(Icons.keyboard_arrow_down_rounded, color: AppColor.textSecondary),
                                dropdownColor: AppColor.background,
                                disabledHint: state.selectedSector != null 
                                  ? Text(
                                      state.selectedSector!.name, 
                                      style: AppTypography.body.copyWith(color: AppColor.textPrimary, fontWeight: FontWeight.w600)
                                    )
                                  : null,
                              ),
                            ],
                          ),
                          
                          // Level 2: Industry
                          if (state.selectedSector != null && state.selectedSector!.children.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Industry',
                                  style: AppTypography.labelSmall.copyWith(color: AppColor.textSecondary),
                                ),
                                const SizedBox(height: 6),
                                DropdownButtonFormField<CircleCategoryEntity>(
                                  decoration: _inputDecoration('Select Industry'),
                                  isExpanded: true,
                                  value: state.selectedIndustry,
                                  items: state.selectedSector!.children.map((c) => _menuItem(c)).toList(),
                                  onChanged: (val) => context.read<CircleJoinBloc>().add(SelectIndustryEvent(val)),
                                  style: AppTypography.body,
                                  icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColor.textSecondary),
                                  dropdownColor: AppColor.background,
                                ),
                              ],
                            ),
                          ],
                          
                          // Level 3: Role / Specialization
                          if (state.selectedIndustry != null && state.selectedIndustry!.children.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Role / Specialization',
                                  style: AppTypography.labelSmall.copyWith(color: AppColor.textSecondary),
                                ),
                                const SizedBox(height: 6),
                                DropdownButtonFormField<CircleCategoryEntity>(
                                  decoration: _inputDecoration('Select Role'),
                                  isExpanded: true,
                                  value: state.selectedRole,
                                  items: state.selectedIndustry!.children.map((c) => _menuItem(c)).toList(),
                                  onChanged: (val) => context.read<CircleJoinBloc>().add(SelectRoleEvent(val)),
                                  style: AppTypography.body,
                                  icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColor.textSecondary),
                                  dropdownColor: AppColor.background,
                                ),
                              ],
                            ),
                          ],
                        ] else if (!state.isLoading) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColor.backgroundSecondary,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColor.borderLight),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.info_outline, size: 18, color: AppColor.textTertiary),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'No specific categories found for this circle. You can still submit your request.',
                                    style: AppTypography.caption.copyWith(fontStyle: FontStyle.italic),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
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
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    child: Text(
                      'Cancel',
                      style: AppTypography.buttonOutline.copyWith(color: AppColor.textSecondary),
                    ),
                  ),
                  ElevatedButton(
                    onPressed: state.isSubmitting || !_canSubmit(state)
                        ? null
                        : () {
                            final reason = _reasonController.text.trim();
                            if (reason.isEmpty) return;
                            context.read<CircleJoinBloc>().add(SubmitJoinEvent(
                                  circleId: widget.circleId,
                                  reason: reason,
                                ));
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColor.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      disabledBackgroundColor: AppColor.primary.withOpacity(0.5),
                    ),
                    child: state.isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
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

  bool _canSubmit(CircleJoinState state) {
    // If no sectors are available, they can submit with just a reason.
    if (state.sectors.isEmpty) return true;

    // Must select a sector.
    if (state.selectedSector == null) return false;

    // If sector has industries, one must be selected.
    if (state.selectedSector!.children.isNotEmpty) {
      if (state.selectedIndustry == null) return false;

      // If industry has roles, one must be selected.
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
      labelStyle: AppTypography.inputLabel.copyWith(color: AppColor.textSecondary),
      filled: true,
      fillColor: AppColor.backgroundLight,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColor.borderLight),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColor.borderLight),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColor.primary, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    );
  }

  DropdownMenuItem<CircleCategoryEntity> _menuItem(CircleCategoryEntity c) {
    return DropdownMenuItem(
      value: c,
      child: Text(
        c.name,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.bodyMedium.copyWith(color: AppColor.textPrimary),
      ),
    );
  }
}

