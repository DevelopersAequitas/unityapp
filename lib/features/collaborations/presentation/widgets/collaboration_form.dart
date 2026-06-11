import 'package:flutter/material.dart';
import 'package:unity/widgets/form_discard_barrier.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/collaborations/domain/entities/collaboration_params.dart';
import 'package:unity/features/collaborations/domain/entities/collaboration_type.dart';
import 'package:unity/features/collaborations/domain/entities/industry.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import '../bloc/collaborations_bloc.dart';
import '../bloc/collaborations_event.dart';
import '../bloc/collaborations_state.dart';
import 'industry_picker_field.dart';
import 'collaboration_type_selector.dart';
import 'opportunity_details_section.dart';
import 'scope_geography_section.dart';
import 'business_status_section.dart';

class CollaborationForm extends StatefulWidget {
  const CollaborationForm({super.key});

  @override
  State<CollaborationForm> createState() => _CollaborationFormState();
}

class _CollaborationFormState extends State<CollaborationForm> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _countriesController = TextEditingController();

  CollaborationType? _selectedType;
  String? _selectedScope;
  String? _selectedPreferredModel;
  Industry? _selectedIndustry;
  String? _selectedBusinessStage;
  String? _selectedYearsInOperation;
  String? _selectedUrgency;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _countriesController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      if (_selectedType == null ||
          _selectedScope == null ||
          _selectedIndustry == null ||
          _selectedBusinessStage == null ||
          _selectedYearsInOperation == null ||
          _selectedUrgency == null) {
        return;
      }

      List<String>? countries;
      if (_selectedScope == 'international') {
        countries = _countriesController.text
            .trim()
            .split(RegExp(r'[,\s]+'))
            .where((c) => c.trim().isNotEmpty)
            .map((c) => c.trim().toUpperCase())
            .toList();
      }

      final params = CollaborationParams(
        collaborationTypeId: _selectedType!.id,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        scope: _selectedScope!,
        industryId: _selectedIndustry!.id,
        businessStage: _selectedBusinessStage!,
        yearsInOperation: _selectedYearsInOperation!,
        urgency: _selectedUrgency!,
        countriesOfInterest: countries,
        preferredModel: _selectedPreferredModel,
      );

      context.read<CollaborationsBloc>().add(SubmitCollaborationEvent(params));
    }
  }

  @override
  Widget build(BuildContext context) {
    return FormDiscardBarrier(
      hasUnsavedChanges: () => _titleController.text.trim().isNotEmpty ||
          _descriptionController.text.trim().isNotEmpty ||
          _countriesController.text.trim().isNotEmpty ||
          _selectedType != null ||
          _selectedScope != null ||
          _selectedPreferredModel != null ||
          _selectedIndustry != null ||
          _selectedBusinessStage != null ||
          _selectedYearsInOperation != null ||
          _selectedUrgency != null,
      child: BlocBuilder<CollaborationsBloc, CollaborationsState>(
        builder: (context, state) {
          if (state is CollaborationsLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is CollaborationsError &&
              state is! CollaborationsDataLoaded) {
            return Center(
              child: PrimaryPillButton(
                onPressed: () => context.read<CollaborationsBloc>().add(
                  LoadCollaborationsInitialData(),
                ),
                label: 'Retry',
              ),
            );
          }
          if (state is CollaborationsDataLoaded) {
            return LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 700;
                return Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: isWide
                            ? const EdgeInsets.all(32)
                            : const EdgeInsets.all(16),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 640),
                            child: Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // _buildHeader(),
                                  // const SizedBox(height: 24),
                                  _buildSection(
                                    title: 'What Are You Looking For?',
                                    child: CollaborationTypeSelector(
                                      options: state.collaborationTypes,
                                      selectedType: _selectedType,
                                      onChanged: (val) =>
                                          setState(() => _selectedType = val),
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  _buildSection(
                                    title: 'Opportunity Details',
                                    child: OpportunityDetailsSection(
                                      titleController: _titleController,
                                      descriptionController:
                                          _descriptionController,
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  _buildSection(
                                    title: 'Scope & Geography',
                                    child: ScopeGeographySection(
                                      selectedScope: _selectedScope,
                                      selectedPreferredModel:
                                          _selectedPreferredModel,
                                      countriesController: _countriesController,
                                      onScopeChanged: (val) =>
                                          setState(() => _selectedScope = val),
                                      onModelChanged: (val) => setState(
                                        () => _selectedPreferredModel = val,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  _buildSection(
                                    title: 'Industry',
                                    child: IndustryPickerField(
                                      industries: state.industries,
                                      selectedIndustry: _selectedIndustry,
                                      onIndustrySelected: (industry) => setState(
                                        () => _selectedIndustry = industry,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  _buildSection(
                                    title: 'Business Status',
                                    child: BusinessStatusSection(
                                      selectedBusinessStage:
                                          _selectedBusinessStage,
                                      selectedYearsInOperation:
                                          _selectedYearsInOperation,
                                      selectedUrgency: _selectedUrgency,
                                      onStageChanged: (val) => setState(
                                        () => _selectedBusinessStage = val,
                                      ),
                                      onYearsChanged: (val) => setState(
                                        () => _selectedYearsInOperation = val,
                                      ),
                                      onUrgencyChanged: (val) =>
                                          setState(() => _selectedUrgency = val),
                                    ),
                                  ),
                                  const SizedBox(height: 40),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    _buildSubmitButton(state is CollaborationsSubmitting, isWide),
                  ],
                );
              },
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }

  // Widget _buildHeader() {
  //   return Container(
  //     width: double.infinity,
  //     padding: const EdgeInsets.all(20),
  //     decoration: BoxDecoration(
  //       color: Colors.white.withValues(alpha: 0.6),
  //       borderRadius: BorderRadius.circular(20),
  //       border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
  //     ),
  //     child: Column(
  //       crossAxisAlignment: CrossAxisAlignment.start,
  //       children: [
  //         Text(
  //           'Partner Search',
  //           style: AppTypography.h3.copyWith(color: AppColor.primary),
  //         ),
  //         const SizedBox(height: 4),
  //         Text(
  //           'Find serious partners. Build real business.',
  //           style: AppTypography.bodyMedium.copyWith(
  //             color: AppColor.textSecondary,
  //           ),
  //         ),
  //       ],
  //     ),
  //   );
  // }

  Widget _buildSection({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(12),
        // boxShadow: [
        //   BoxShadow(
        //     color: Colors.black.withValues(alpha: 0.05),
        //     blurRadius: 10,
        //     offset: const Offset(0, 4),
        //   ),
        // ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTypography.titleSmall.copyWith(
              color: AppColor.textPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildSubmitButton(bool isSubmitting, bool isWide) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        isWide ? 32 : 16,
        16,
        isWide ? 32 : 16,
        isWide ? 32 : 24,
      ),

      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: PrimaryPillButton(
            onPressed: isSubmitting ? null : _submit,
            label: 'Submit Collaboration Opportunity',
            isLoading: isSubmitting,
            // isAnimated: true,
          ),
        ),
      ),
    );
  }
}
