import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/features/circle_join/domain/entities/circle_category.dart';
import '../bloc/circle_join_request_bloc.dart';
import '../bloc/circles_bloc.dart';
import '../bloc/circles_state.dart';
import '../../domain/entities/circle_entity.dart';

class CircleRequestFormMigrated extends StatefulWidget {
  final double Function(double) scaleFor;

  const CircleRequestFormMigrated({super.key, required this.scaleFor});

  @override
  State<CircleRequestFormMigrated> createState() =>
      _CircleRequestFormMigratedState();
}

class _CircleRequestFormMigratedState extends State<CircleRequestFormMigrated> {
  final _formKey = GlobalKey<FormState>();
  final _typeAheadController = TextEditingController();
  final _reasonController = TextEditingController();

  @override
  void dispose() {
    _typeAheadController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scaleFor = widget.scaleFor;

    return BlocConsumer<CircleJoinRequestBloc, CircleJoinRequestState>(
      listener: (context, state) {
        if (state.isSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Join request submitted successfully!'),
              backgroundColor: AppColor.success,
            ),
          );
          _reasonController.clear();
          _typeAheadController.clear();
          // Optionally reset bloc state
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
      builder: (context, joinState) {
        return SingleChildScrollView(
          padding: EdgeInsets.all(scaleFor(20)),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Choose a Circle',
                  style: AppTypography.label.copyWith(
                    color: AppColor.textPrimary,
                  ),
                ),
                SizedBox(height: scaleFor(8)),
                BlocBuilder<CirclesBloc, CirclesState>(
                  builder: (context, circlesState) {
                    List<CircleEntity> allCircles = [];
                    if (circlesState is CirclesSuccess) {
                      allCircles = circlesState.allCircles;
                    }

                    return TypeAheadField<CircleEntity>(
                      controller: _typeAheadController,
                      autoFlipDirection: true,
                      constraints: const BoxConstraints(maxHeight: 200),
                      builder: (context, controller, focusNode) {
                        return TextFormField(
                          controller: controller,
                          focusNode: focusNode,
                          scrollPadding: const EdgeInsets.only(bottom: 220),
                          decoration: _inputDecoration(
                            'Search circles by name or city...',
                          ),
                          style: AppTypography.bodyMedium,
                        );
                      },
                      suggestionsCallback: (pattern) {
                        if (pattern.isEmpty) return allCircles;
                        final query = pattern.toLowerCase();
                        return allCircles.where((circle) {
                          return circle.name.toLowerCase().contains(query) ||
                              circle.cityName.toLowerCase().contains(query);
                        }).toList();
                      },
                      itemBuilder: (context, circle) {
                        return ListTile(
                          title: Text(
                            circle.name,
                            style: AppTypography.bodyMedium.semiBold,
                          ),
                          subtitle: Text(
                            circle.cityName,
                            style: AppTypography.captionSmall,
                          ),
                        );
                      },
                      onSelected: (circle) {
                        _typeAheadController.text = circle.name;
                        FocusScope.of(context).unfocus();
                        context.read<CircleJoinRequestBloc>().add(
                          SelectCircleEvent(circle),
                        );
                      },
                      emptyBuilder: (context) => Padding(
                        padding: EdgeInsets.all(scaleFor(16)),
                        child: Text(
                          'No circles found',
                          style: AppTypography.bodySmall,
                        ),
                      ),
                      decorationBuilder: (context, child) => Material(
                        type: MaterialType.card,
                        color: Colors.white,
                        elevation: 4,
                        borderRadius: BorderRadius.circular(12),
                        child: child,
                      ),
                    );
                  },
                ),

                if (joinState.selectedCircle != null) ...[
                  SizedBox(height: scaleFor(24)),
                  _buildCircleDetailsCard(joinState.selectedCircle!, joinState),

                  if (joinState.isLoading) ...[
                    SizedBox(height: scaleFor(24)),
                    const Center(child: CircularProgressIndicator()),
                  ] else if (joinState.sectors.isNotEmpty) ...[
                    SizedBox(height: scaleFor(24)),
                    _buildCategoryDropdowns(joinState),
                  ],

                  SizedBox(height: scaleFor(24)),
                  Text(
                    'Reason for Joining',
                    style: AppTypography.label.copyWith(
                      color: AppColor.textPrimary,
                    ),
                  ),
                  SizedBox(height: scaleFor(8)),
                  TextFormField(
                    controller: _reasonController,
                    maxLines: 3,
                    decoration: _inputDecoration(
                      'Why do you want to join this circle?',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Please provide a reason'
                        : null,
                  ),
                ],

                SizedBox(height: scaleFor(32)),
                SizedBox(
                  width: double.infinity,
                  child: joinState.isSubmitting
                      ? const Center(child: CircularProgressIndicator())
                      : PrimaryPillButton(
                          label: 'Submit Request',
                          onPressed: () {
                            if (_formKey.currentState!.validate()) {
                              context.read<CircleJoinRequestBloc>().add(
                                SubmitJoinRequestEvent(_reasonController.text),
                              );
                            }
                          },
                        ),
                ),
                if (MediaQuery.of(context).viewInsets.bottom > 0)
                  SizedBox(height: scaleFor(180)),
                SizedBox(height: scaleFor(40)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCategoryDropdowns(CircleJoinRequestState state) {
    final scaleFor = widget.scaleFor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (state.sectors.isNotEmpty)
          _buildDropdownField(
            label: state.sectors.any((e) => e.level == 4)
                ? 'Sub Category'
                : 'Select Sector',
            value: state.selectedSector,
            items: state.sectors,
            onChanged: (val) => context.read<CircleJoinRequestBloc>().add(
              SelectJoinSectorEvent(val),
            ),
          ),
        if (state.selectedSector != null &&
            state.selectedSector!.children.isNotEmpty) ...[
          SizedBox(height: scaleFor(16)),
          _buildDropdownField(
            label: 'Select Industry',
            value: state.selectedIndustry,
            items: state.selectedSector!.children,
            onChanged: (val) => context.read<CircleJoinRequestBloc>().add(
              SelectJoinIndustryEvent(val),
            ),
          ),
        ],
        if (state.selectedIndustry != null &&
            state.selectedIndustry!.children.isNotEmpty) ...[
          SizedBox(height: scaleFor(16)),
          _buildDropdownField(
            label: 'Select Role (Level 4)',
            value: state.selectedRole,
            items: state.selectedIndustry!.children,
            onChanged: (val) => context.read<CircleJoinRequestBloc>().add(
              SelectJoinRoleEvent(val),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDropdownField({
    required String label,
    required CircleCategoryEntity? value,
    required List<CircleCategoryEntity> items,
    required void Function(CircleCategoryEntity?) onChanged,
  }) {
    final scaleFor = widget.scaleFor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.label.copyWith(color: AppColor.textPrimary),
        ),
        SizedBox(height: scaleFor(8)),
        DropdownButtonFormField<CircleCategoryEntity>(
          initialValue: value,
          decoration: _inputDecoration('Choose $label'),
          items: items.map((e) {
            return DropdownMenuItem(
              value: e,
              child: Text(e.name, style: AppTypography.bodyMedium),
            );
          }).toList(),
          onChanged: onChanged,
          validator: (v) => v == null ? 'Please select $label' : null,
        ),
      ],
    );
  }

  Widget _buildCircleDetailsCard(
    CircleEntity circle,
    CircleJoinRequestState joinState,
  ) {
    final scaleFor = widget.scaleFor;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(scaleFor(16)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColor.primary.withValues(alpha: 0.1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.info_outline, color: AppColor.primary, size: 20),
              SizedBox(width: scaleFor(8)),
              Text(
                'Circle Details',
                style: AppTypography.label.bold.copyWith(
                  color: AppColor.primary,
                ),
              ),
            ],
          ),
          SizedBox(height: scaleFor(16)),
          _buildDetailRow('Name', circle.name),
          _buildDetailRow(
            'City',
            circle.cityName.isNotEmpty ? circle.cityName : 'N/A',
          ),
          _buildDetailRow(
            'Founder',
            circle.founderName.isNotEmpty ? circle.founderName : 'Unity Circle',
          ),
          _buildDetailRow('Type', circle.type.toUpperCase()),
          if (circle.categories.isNotEmpty)
            _buildDetailRow(
              'Category',
              circle.categories.first['category_name'] ??
                  circle.categories.first['name'] ??
                  'N/A',
            ),
          if (circle.ranking.isNotEmpty)
            _buildDetailRow('Ranking', circle.ranking),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: widget.scaleFor(80),
            child: Text(
              label,
              style: AppTypography.captionSmall.withColor(
                AppColor.textTertiary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTypography.bodySmall.semiBold.withColor(
                AppColor.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: AppTypography.bodySmall.withColor(AppColor.textTertiary),
      filled: true,

      fillColor: Colors.grey.shade50,
      contentPadding: EdgeInsets.symmetric(
        horizontal: widget.scaleFor(16),
        vertical: widget.scaleFor(12),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColor.primary, width: 1.5),
      ),
    );
  }
}
