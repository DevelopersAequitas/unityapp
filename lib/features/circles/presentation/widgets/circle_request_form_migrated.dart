import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/features/circle_join/domain/entities/circle_category.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import '../bloc/circle_join_request_bloc.dart';
import '../bloc/circles_bloc.dart';
import '../bloc/circles_state.dart';
import '../../domain/entities/circle_entity.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/features/subscription/presentation/screens/subscription_screen.dart';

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

  final _otherCategoryNameController = TextEditingController();
  bool _isOtherSelected = false;

  @override
  void dispose() {
    _typeAheadController.dispose();
    _reasonController.dispose();
    _otherCategoryNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scaleFor = widget.scaleFor;
    final bool isFem = AppEnvironment.product == Product.fampreneur;

    return BlocConsumer<CircleJoinRequestBloc, CircleJoinRequestState>(
      listener: (context, state) {
        if (state.isSuccess) {
          if (!isFem && AccessControlService.isFreePeer) {
            _reasonController.clear();
            _typeAheadController.clear();
            _otherCategoryNameController.clear();
            Navigator.pop(context);
            Navigator.push(context, SubscriptionScreen.route());
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  isFem
                      ? 'Chapter join request submitted successfully!'
                      : 'Join request submitted successfully!',
                ),
                backgroundColor: AppColor.success,
              ),
            );
            _reasonController.clear();
            _typeAheadController.clear();
            _otherCategoryNameController.clear();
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

                    String? userCity;
                    final profileState = context.read<ProfileBloc>().state;
                    if (profileState is ProfileSuccess) {
                      userCity = profileState.profile.city;
                    }

                    return TextFormField(
                      controller: _typeAheadController,
                      readOnly: true,
                      onTap: () async {
                        if (!context.mounted) return;
                        _showCircleSelectionBottomSheet(
                          context,
                          allCircles,
                          userCity,
                        );
                      },
                      decoration: _inputDecoration(
                        'Select a Circle...',
                      ).copyWith(
                        suffixIcon: Icon(
                          Icons.arrow_drop_down,
                          color: AppColor.textSecondary,
                        ),
                      ),
                      style: AppTypography.bodyMedium,
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Please select a circle'
                          : null,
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
                          onPressed: () async {
                            if (!context.mounted) return;
                            if (_formKey.currentState!.validate()) {
                              context.read<CircleJoinRequestBloc>().add(
                                SubmitJoinRequestEvent(
                                  _reasonController.text,
                                  isOtherCategory: _isOtherSelected,
                                  otherCategoryName: _isOtherSelected
                                      ? _otherCategoryNameController.text.trim()
                                      : null,
                                ),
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

    List<CircleCategoryEntity> listToRender = List.from(state.sectors);
    if (listToRender.isNotEmpty) {
      final hasOther = listToRender.any(
        (e) => e.name.trim().toLowerCase() == 'other' || e.name.trim().toLowerCase() == 'others',
      );
      if (!hasOther) {
        listToRender.add(
          CircleCategoryEntity(id: -1, name: 'Other', level: 4),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (state.sectors.isNotEmpty)
          _buildDropdownField(
            label: state.sectors.any((e) => e.level == 4)
                ? 'Sub Category'
                : 'Select Sector',
            value: state.selectedSector,
            items: listToRender,
            onChanged: (val) {
              final isOther = val != null &&
                  (val.id == -1 ||
                      val.name.trim().toLowerCase() == 'other' ||
                      val.name.trim().toLowerCase() == 'others');
              setState(() {
                _isOtherSelected = isOther;
              });
              context.read<CircleJoinRequestBloc>().add(
                SelectJoinSectorEvent(val),
              );
            },
          ),
        if (_isOtherSelected) ...[
          SizedBox(height: scaleFor(16)),
          Text(
            'Specify Category Name',
            style: AppTypography.label.copyWith(color: AppColor.textPrimary),
          ),
          SizedBox(height: scaleFor(8)),
          TextFormField(
            controller: _otherCategoryNameController,
            decoration: _inputDecoration('e.g. Robotics & Automation'),
            style: AppTypography.bodyMedium,
            validator: (v) => (_isOtherSelected && (v == null || v.trim().isEmpty))
                ? 'Please enter category name'
                : null,
          ),
        ],
        if (!_isOtherSelected &&
            state.selectedSector != null &&
            state.selectedSector!.children.isNotEmpty) ...[
          SizedBox(height: scaleFor(16)),
          _buildDropdownField(
            label: 'Select Industry',
            value: state.selectedIndustry,
            items: state.selectedIndustry != null
                ? state.selectedSector!.children
                : () {
                    final list = List<CircleCategoryEntity>.from(state.selectedSector!.children);
                    if (!list.any((e) => e.name.trim().toLowerCase() == 'other')) {
                      list.add(CircleCategoryEntity(id: -1, name: 'Other', level: 4));
                    }
                    return list;
                  }(),
            onChanged: (val) {
              final isOther = val != null &&
                  (val.id == -1 ||
                      val.name.trim().toLowerCase() == 'other' ||
                      val.name.trim().toLowerCase() == 'others');
              setState(() {
                _isOtherSelected = isOther;
              });
              context.read<CircleJoinRequestBloc>().add(
                SelectJoinIndustryEvent(val),
              );
            },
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
              Icon(Icons.info_outline, color: AppColor.primary, size: 20),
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
        borderSide: BorderSide(color: AppColor.primary, width: 1.5),
      ),
    );
  }

  void _showCircleSelectionBottomSheet(
    BuildContext context,
    List<CircleEntity> allCircles,
    String? userCity,
  ) {
    final cleanCity = userCity?.toLowerCase().trim();
    final circleJoinRequestBloc = context.read<CircleJoinRequestBloc>();

    // Sort circles: User's city circles first
    final List<CircleEntity> sortedCircles = List.from(allCircles);
    if (cleanCity != null && cleanCity.isNotEmpty) {
      sortedCircles.sort((a, b) {
        final aMatch = a.cityName.toLowerCase().trim() == cleanCity;
        final bMatch = b.cityName.toLowerCase().trim() == cleanCity;
        if (aMatch && !bMatch) return -1;
        if (!aMatch && bMatch) return 1;
        return 0;
      });
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (modalContext) {
        String searchQuery = '';
        return BlocProvider.value(
          value: circleJoinRequestBloc,
          child: StatefulBuilder(
            builder: (context, setModalState) {
            // Filter based on search query
            final filteredCircles = sortedCircles.where((circle) {
              final query = searchQuery.toLowerCase().trim();
              if (query.isEmpty) return true;
              return circle.name.toLowerCase().contains(query) ||
                  circle.cityName.toLowerCase().contains(query);
            }).toList();

            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.75,
              ),
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Drag handle
                  const SizedBox(height: 12),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Choose a Circle',
                    style: AppTypography.label.bold.copyWith(
                      color: AppColor.textPrimary,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Search bar
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      onChanged: (val) {
                        setModalState(() {
                          searchQuery = val;
                        });
                      },
                      decoration: InputDecoration(
                        hintText: 'Search circles by name or city...',
                        prefixIcon: Icon(Icons.search, color: AppColor.textSecondary),
                        suffixIcon: searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 20),
                                onPressed: () {
                                  setModalState(() {
                                    searchQuery = '';
                                  });
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: Colors.grey.shade50,
                        contentPadding: const EdgeInsets.symmetric(vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: Colors.grey.shade200),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: Colors.grey.shade200),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: AppColor.primary, width: 1.5),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Divider(color: Colors.grey.shade200, height: 1),
                  Flexible(
                    child: filteredCircles.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(32),
                            child: Text(
                              'No circles found',
                              style: AppTypography.bodyMedium.copyWith(color: AppColor.textSecondary),
                            ),
                          )
                        : ListView.builder(
                            shrinkWrap: true,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            itemCount: filteredCircles.length,
                            itemBuilder: (context, index) {
                              final circle = filteredCircles[index];

                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                                title: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        circle.name,
                                        style: AppTypography.bodyMedium.semiBold.copyWith(
                                          color: AppColor.textPrimary,
                                        ),
                                      ),
                                    ),
                                    if (circle.ranking.isNotEmpty) ...[
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: AppColor.warningLight,
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          circle.ranking,
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: AppColor.warning,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                subtitle: Text(
                                  circle.founderName.isNotEmpty
                                      ? 'Founder: ${circle.founderName}'
                                      : 'Unity Circle',
                                  style: AppTypography.captionSmall.copyWith(
                                    color: AppColor.textSecondary,
                                  ),
                                ),
                                onTap: () {
                                  _typeAheadController.text = circle.name;
                                  context.read<CircleJoinRequestBloc>().add(
                                    SelectCircleEvent(circle),
                                  );
                                  Navigator.pop(context);
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        ),
      );
    },
  );
}
}
