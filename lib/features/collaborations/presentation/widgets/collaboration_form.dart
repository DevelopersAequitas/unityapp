import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/collaborations/domain/entities/collaboration_params.dart';
import 'package:unity/features/collaborations/domain/entities/collaboration_type.dart';
import 'package:unity/features/collaborations/domain/entities/industry.dart';
import 'package:unity/shared_widgets/error_state_view.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/form_discard_barrier.dart';
import '../bloc/collaborations_bloc.dart';
import '../bloc/collaborations_event.dart';
import '../bloc/collaborations_state.dart';
import 'business_status_section.dart';
import 'collaboration_type_selector.dart';
import 'industry_picker_field.dart';
import 'opportunity_details_section.dart';
import 'scope_geography_section.dart';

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
      hasUnsavedChanges: () =>
          _titleController.text.trim().isNotEmpty ||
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
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor: AlwaysStoppedAnimation<Color>(AppColor.primary),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Loading options...',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColor.textSecondary,
                    ),
                  ),
                ],
              ),
            );
          }
          if (state is CollaborationsError &&
              state is! CollaborationsDataLoaded) {
            return Center(
              child: ErrorStateView(
                onRetry: () => context.read<CollaborationsBloc>().add(
                      LoadCollaborationsInitialData(),
                    ),
                errorMessage: state.message,
                screenName: 'CollaborationForm',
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
                            ? const EdgeInsets.all(24)
                            : const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 20,
                              ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 640),
                            child: Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildHeaderCard(),
                                  const SizedBox(height: 16),
                                  _buildSectionCard(
                                    title: 'What Are You Looking For?',
                                    icon: Icons.search_rounded,
                                    child: CollaborationTypeSelector(
                                      options: state.collaborationTypes,
                                      selectedType: _selectedType,
                                      onChanged: (val) =>
                                          setState(() => _selectedType = val),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  _buildSectionCard(
                                    title: 'Opportunity Details',
                                    icon: Icons.description_outlined,
                                    child: OpportunityDetailsSection(
                                      titleController: _titleController,
                                      descriptionController:
                                          _descriptionController,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  _buildSectionCard(
                                    title: 'Scope & Geography',
                                    icon: Icons.public_outlined,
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
                                  const SizedBox(height: 16),
                                  _buildSectionCard(
                                    title: 'Industry Sector',
                                    icon: Icons.business_outlined,
                                    child: IndustryPickerField(
                                      industries: state.industries,
                                      selectedIndustry: _selectedIndustry,
                                      onIndustrySelected: (industry) => setState(
                                        () => _selectedIndustry = industry,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  _buildSectionCard(
                                    title: 'Business Status',
                                    icon: Icons.trending_up_outlined,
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
                                      onUrgencyChanged: (val) => setState(
                                        () => _selectedUrgency = val,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    _buildSubmitButton(
                      state is CollaborationsSubmitting,
                      isWide,
                    ),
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

  Widget _buildHeaderCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColor.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColor.cardBorder.withValues(alpha: 0.8),
          width: 1.0,
        ),
        boxShadow: const [
          BoxShadow(
            color: AppColor.shadowLight,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColor.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.handshake_outlined,
              color: AppColor.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Partner Search',
                  style: AppTypography.headingMedium.copyWith(
                    color: AppColor.textHeading,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Find serious partners and build meaningful business collaborations.',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColor.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required Widget child,
    IconData? icon,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColor.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColor.cardBorder.withValues(alpha: 0.8),
          width: 1.0,
        ),
        boxShadow: const [
          BoxShadow(
            color: AppColor.shadowLight,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 20,
                  color: AppColor.primary,
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.cardTitle.copyWith(
                    color: AppColor.textHeading,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildSubmitButton(bool isSubmitting, bool isWide) {
    return Container(
      decoration: BoxDecoration(
        color: AppColor.cardBackground,
        border: Border(
          top: BorderSide(
            color: AppColor.borderLight.withValues(alpha: 0.8),
            width: 1.0,
          ),
        ),
        boxShadow: const [
          BoxShadow(
            color: AppColor.shadowLight,
            blurRadius: 10,
            offset: Offset(0, -3),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(
        isWide ? 32 : 16,
        14,
        isWide ? 32 : 16,
        isWide ? 24 : 16,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: SizedBox(
            width: double.infinity,
            child: PrimaryPillButton(
              onPressed: isSubmitting ? null : _submit,
              label: 'Submit Collaboration Opportunity',
              isLoading: isSubmitting,
              borderRadius: 14.0,
              hasElevation: true,
            ),
          ),
        ),
      ),
    );
  }
}


