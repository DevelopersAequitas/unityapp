import 'package:flutter/material.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/services/circle_service.dart';
import 'package:unity/models/circle_model.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/circle_join/presentation/bloc/circle_join_bloc.dart';
import 'package:unity/features/circle_join/presentation/widgets/circle_join_category_hierarchy.dart';
import 'package:unity/features/circle_join/data/repositories_impl/circle_join_repository_impl.dart';
import 'dart:convert';

class CircleRequestForm extends StatefulWidget {
  final double Function(double) scaleFor;

  const CircleRequestForm({super.key, required this.scaleFor});

  @override
  State<CircleRequestForm> createState() => _CircleRequestFormState();
}

class _CircleRequestFormState extends State<CircleRequestForm> {
  final _formKey = GlobalKey<FormState>();
  final _typeAheadController = TextEditingController();
  final _reasonController = TextEditingController();
  String? _selectedCircleId;
  CircleModel? _selectedCircle;
  bool _isLoading = false;
  bool _isFetchingCircles = true;
  bool _isSelecting = false;
  List<CircleModel> _allCircles = [];
  final ApiService _apiService = ApiService();
  final CircleService _circleService = CircleService();

  @override
  void initState() {
    super.initState();
    _loadCircles();
    _typeAheadController.addListener(_onSearchChanged);
  }

  void _onSearchChanged() {
    if (_isSelecting) return;
    // If the text no longer matches the selected circle name, clear the selection
    if (_selectedCircle != null &&
        _typeAheadController.text != _selectedCircle!.name) {
      setState(() {
        _selectedCircle = null;
        _selectedCircleId = null;
      });
    }
  }

  Future<void> _loadCircles() async {
    try {
      final circles = await _circleService.fetchAllCircles();
      if (mounted) {
        setState(() {
          _allCircles = circles;
          _isFetchingCircles = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isFetchingCircles = false);
      }
    }
  }

  @override
  void dispose() {
    _typeAheadController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit(CircleJoinState joinState) async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedCircle == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a circle from the suggestions.'),
          backgroundColor: AppColor.error,
        ),
      );
      return;
    }

    // Category validation: if categories exist, one must be selected up to the leaf (role)
    if (joinState.sectors.isNotEmpty) {
      if (joinState.selectedSector == null ||
          (joinState.selectedSector!.children.isNotEmpty &&
              joinState.selectedIndustry == null) ||
          (joinState.selectedIndustry != null &&
              joinState.selectedIndustry!.children.isNotEmpty &&
              joinState.selectedRole == null)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select a complete category hierarchy.'),
            backgroundColor: AppColor.error,
          ),
        );
        return;
      }
    }

    final token = await AuthStorage().getToken();
    if (token == null || token.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please sign in to submit this form.'),
            backgroundColor: AppColor.error,
          ),
        );
      }
      return;
    }

    setState(() => _isLoading = true);

    try {
      final body = <String, dynamic>{
        'circle_id': _selectedCircleId,
        'reason_for_joining': _reasonController.text.trim().isNotEmpty
            ? _reasonController.text.trim()
            : 'I have interest in joining this circle.',
      };

      if (joinState.selectedRole != null) {
        body['level4_category_id'] = joinState.selectedRole!.id;
      } else if (joinState.selectedIndustry != null &&
          joinState.selectedIndustry!.children.isEmpty) {
        body['level4_category_id'] = joinState.selectedIndustry!.id;
      } else if (joinState.selectedSector != null &&
          joinState.selectedSector!.children.isEmpty) {
        body['level4_category_id'] = joinState.selectedSector!.id;
      }

      final response = await _apiService.post(
        '/circle-join-requests',
        body: body,
        requiresAuth: true,
      );

      if (mounted) {
        if (response.statusCode == 200 || response.statusCode == 201) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Join request submitted successfully!'),
              backgroundColor: AppColor.success,
            ),
          );
          setState(() {
            _selectedCircleId = null;
            _selectedCircle = null;
            _typeAheadController.clear();
            _reasonController.clear();
          });
          context.read<CircleJoinBloc>().add(
            FetchCategoriesEvent(''),
          ); // Clear categories
        } else {
          String errorMessage =
              'Failed to submit request (Status: ${response.statusCode})';
          try {
            final decoded = jsonDecode(response.body);
            if (decoded is Map && decoded.containsKey('message')) {
              errorMessage = decoded['message'];
            } else if (decoded is Map && decoded.containsKey('error')) {
              errorMessage = decoded['error'];
            }
          } catch (_) {}

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMessage),
              backgroundColor: AppColor.error,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: AppColor.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scaleFor = widget.scaleFor;

    return BlocProvider(
      create: (context) =>
          CircleJoinBloc(CircleJoinRepositoryImpl(_apiService)),
      child: BlocBuilder<CircleJoinBloc, CircleJoinState>(
        builder: (context, joinState) {
          return SingleChildScrollView(
            padding: EdgeInsets.all(scaleFor(20)),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Circle Name Dropdown
                  Text(
                    'Circle Name',
                    style: AppTypography.label.copyWith(
                      color: AppColor.textPrimary,
                    ),
                  ),
                  SizedBox(height: scaleFor(8)),
                  _isFetchingCircles
                      ? const Center(child: CircularProgressIndicator())
                      : TypeAheadField<CircleModel>(
                          controller: _typeAheadController,
                          builder: (context, controller, focusNode) {
                            return TextFormField(
                              controller: controller,
                              focusNode: focusNode,
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColor.textPrimary,
                              ),
                              decoration:
                                  _inputDecoration(
                                    'Search for a circle...',
                                  ).copyWith(
                                    suffixIcon: const Icon(
                                      Icons.search,
                                      color: AppColor.textTertiary,
                                    ),
                                  ),
                              validator: (v) {
                                if (v == null || v.trim().isEmpty)
                                  return 'Please select a circle';
                                if (_selectedCircleId == null)
                                  return 'Select from suggestions';
                                return null;
                              },
                            );
                          },
                          suggestionsCallback: (pattern) {
                            if (pattern.isEmpty) return _allCircles;
                            return _allCircles
                                .where(
                                  (circle) => circle.name
                                      .toLowerCase()
                                      .contains(pattern.toLowerCase()),
                                )
                                .toList();
                          },
                          itemBuilder: (context, circle) {
                            return ListTile(
                              title: Text(
                                circle.name,
                                style: AppTypography.bodySmall.copyWith(
                                  color: AppColor.textPrimary,
                                ),
                              ),
                              subtitle: circle.cityName.isNotEmpty
                                  ? Text(
                                      circle.cityName,
                                      style: AppTypography.captionSmall
                                          .copyWith(
                                            color: AppColor.textSecondary,
                                          ),
                                    )
                                  : null,
                            );
                          },
                          onSelected: (circle) {
                            _isSelecting = true;
                            setState(() {
                              _selectedCircleId = circle.id;
                              _selectedCircle = circle;
                              _typeAheadController.text = circle.name;
                            });

                            // Trigger category fetch for the selected circle
                            final String? circleCategoryName =
                                circle.categories.isNotEmpty
                                ? circle.categories.first['category_name']
                                      ?.toString()
                                : null;

                            final int? circleCategoryId =
                                circle.categories.isNotEmpty
                                ? int.tryParse(
                                    circle.categories.first['id'].toString(),
                                  )
                                : null;

                            context.read<CircleJoinBloc>().add(
                              FetchCategoriesEvent(
                                circle.id,
                                defaultSectorName: circle.industryTag.isNotEmpty
                                    ? circle.industryTag
                                    : circleCategoryName,
                                defaultSectorId: circleCategoryId,
                              ),
                            );

                            // Reset after a short delay to allow listener to process
                            Future.delayed(
                              const Duration(milliseconds: 100),
                              () {
                                if (mounted) _isSelecting = false;
                              },
                            );
                          },
                          emptyBuilder: (context) => Padding(
                            padding: EdgeInsets.all(scaleFor(16)),
                            child: Text(
                              'No circles found',
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColor.textSecondary,
                              ),
                            ),
                          ),
                        ),
                  if (_selectedCircle != null) ...[
                    SizedBox(height: scaleFor(24)),
                    _buildCircleDetailsCard(
                      _selectedCircle!,
                      scaleFor,
                      joinState,
                    ),

                    if (joinState.isLoading) ...[
                      SizedBox(height: scaleFor(24)),
                      const Center(child: CircularProgressIndicator()),
                    ] else if (joinState.sectors.isNotEmpty) ...[
                      SizedBox(height: scaleFor(24)),
                      CircleJoinCategoryHierarchy(state: joinState),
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
                      decoration:
                          _inputDecoration(
                            'Why do you want to join this circle?',
                          ).copyWith(
                            hintText:
                                'e.g. I have too much Intrest in this circle for Joining',
                          ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Please provide a reason'
                          : null,
                    ),
                  ],
                  SizedBox(height: scaleFor(32)),

                  // Submit Button
                  SizedBox(
                    width: double.infinity,
                    child: _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : PrimaryPillButton(
                            label: 'Submit Request',
                            onPressed: () => _handleSubmit(joinState),
                          ),
                  ),
                  SizedBox(height: scaleFor(100)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCircleDetailsCard(
    CircleModel circle,
    double Function(double) scaleFor,
    CircleJoinState joinState,
  ) {
    String category = circle.industryTag;
    if (category.isEmpty) {
      category =
          joinState.selectedSector?.name ??
          joinState.circleBaseCategory ??
          'N/A';
    }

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
              Icon(
                Icons.info_outline,
                color: AppColor.primary,
                size: scaleFor(20),
              ),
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
          _buildDetailRow('Name', circle.name, scaleFor),
          _buildDetailRow(
            'Privacy',
            circle.type.isNotEmpty ? circle.type : 'Public',
            scaleFor,
          ),
          _buildDetailRow(
            'Founder',
            circle.founderName.isNotEmpty ? circle.founderName : 'N/A',
            scaleFor,
          ),
          _buildDetailRow(
            'City',
            circle.cityName.isNotEmpty ? circle.cityName : 'N/A',
            scaleFor,
          ),
          _buildDetailRow('Category', category, scaleFor),
        ],
      ),
    );
  }

  Widget _buildDetailRow(
    String label,
    String value,
    double Function(double) scaleFor,
  ) {
    return Padding(
      padding: EdgeInsets.only(bottom: scaleFor(8)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: scaleFor(80),
            child: Text(
              '$label:',
              style: AppTypography.bodySmall.bold.copyWith(
                color: AppColor.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTypography.bodySmall.copyWith(
                color: AppColor.textPrimary,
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
      hintStyle: AppTypography.bodySmall.copyWith(color: AppColor.textTertiary),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColor.error),
      ),
    );
  }
}
