import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class FindBuildCollaborationsScreen extends StatefulWidget {
  const FindBuildCollaborationsScreen({super.key});

  @override
  State<FindBuildCollaborationsScreen> createState() =>
      _FindBuildCollaborationsScreenState();
}

class _FindBuildCollaborationsScreenState
    extends State<FindBuildCollaborationsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _apiService = ApiService();

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _countriesController = TextEditingController();

  CollaborationTypeOption? _selectedCollaborationType;
  String? _selectedScope;
  String? _selectedPreferredModel;
  IndustryOption? _selectedIndustry;
  String? _selectedBusinessStage;
  String? _selectedYearsInOperation;
  String? _selectedUrgency;

  bool _isSubmitting = false;
  bool _isLoadingIndustries = false;
  String? _industriesError;
  List<IndustryOption> _industryOptions = [];

  @override
  void initState() {
    super.initState();
    _loadIndustries();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _countriesController.dispose();
    super.dispose();
  }

  Future<void> _loadIndustries() async {
    setState(() {
      _isLoadingIndustries = true;
      _industriesError = null;
    });

    try {
      final response = await _apiService.get('/industries/tree');
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final root = data is Map<String, dynamic> ? data['data'] : data;
        final List<IndustryOption> options = [];

        if (root is List) {
          for (final parent in root) {
            if (parent is Map<String, dynamic>) {
              final parentName = parent['name']?.toString() ?? '';
              final children = parent['children'];
              if (children is List) {
                for (final child in children) {
                  if (child is Map<String, dynamic>) {
                    final id = child['id']?.toString();
                    final name = child['name']?.toString();
                    if (id != null && name != null) {
                      options.add(
                        IndustryOption(
                          id: id,
                          label: '$parentName - $name',
                        ),
                      );
                    }
                  }
                }
              }
            }
          }
        }

        setState(() {
          _industryOptions = options;
          _isLoadingIndustries = false;
        });
      } else {
        throw Exception(_apiService.extractErrorMessage(response));
      }
    } catch (e) {
      setState(() {
        _isLoadingIndustries = false;
        _industriesError = 'Failed to load industries. Please try again.';
      });
    }
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;

    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }

    if (_selectedCollaborationType == null ||
        _selectedScope == null ||
        _selectedIndustry == null ||
        _selectedBusinessStage == null ||
        _selectedYearsInOperation == null ||
        _selectedUrgency == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all required fields.')),
      );
      return;
    }

    final description = _descriptionController.text.trim();
    if (description.length < 500) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Description must be at least 500 characters.'),
        ),
      );
      return;
    }

    List<String>? countriesOfInterest;
    if (_selectedScope == 'international') {
      final raw = _countriesController.text.trim();
      if (raw.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please specify Countries of Interest.'),
          ),
        );
        return;
      }
      countriesOfInterest = raw
          .split(RegExp(r'[,\s]+'))
          .where((c) => c.trim().isNotEmpty)
          .map((c) => c.trim().toUpperCase())
          .toList();
    }

    final Map<String, dynamic> body = {
      'collaboration_type_id': _selectedCollaborationType!.id,
      'title': _titleController.text.trim(),
      'description': description,
      'scope': _selectedScope,
      'industry_id': _selectedIndustry!.id,
      'business_stage': _selectedBusinessStage,
      'years_in_operation': _selectedYearsInOperation,
      'urgency': _selectedUrgency,
    };

    if (countriesOfInterest != null && countriesOfInterest.isNotEmpty) {
      body['countries_of_interest'] = countriesOfInterest;
    }

    if (_selectedPreferredModel != null &&
        _selectedPreferredModel!.isNotEmpty) {
      body['preferred_model'] = _selectedPreferredModel;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final response = await _apiService.post(
        '/collaborations',
        body: body,
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Collaboration opportunity submitted successfully.'),
          ),
        );
        Navigator.of(context).pop();
      } else {
        final message = _apiService.extractErrorMessage(response);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Failed to submit collaboration. Please check your connection and try again.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Find & Build Collaborations'),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bool isWide = constraints.maxWidth >= 700;
            final EdgeInsets contentPadding = isWide
                ? const EdgeInsets.symmetric(horizontal: 32, vertical: 24)
                : const EdgeInsets.all(16);

            Widget formContent = Form(
              key: _formKey,
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: contentPadding,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 640),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Find & Build Collaborations',
                                style: AppTypography.headingMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Find serious partners. Build real business.',
                                style: AppTypography.bodyMedium
                                    .withColor(AppColor.textSecondary),
                              ),
                              const SizedBox(height: 24),

                              // 1) What Are You Looking For? (Collaboration Type)
                              Text(
                                'What Are You Looking For?',
                                style: AppTypography.titleSmall,
                              ),
                              const SizedBox(height: 8),
                              DropdownButtonFormField<CollaborationTypeOption>(
                                decoration: const InputDecoration(
                                  labelText: 'Select Collaboration Type *',
                                ),
                                value: _selectedCollaborationType,
                                items: collaborationTypes
                                    .map(
                                      (option) => DropdownMenuItem(
                                        value: option,
                                        child: Text(option.label),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) {
                                  setState(() {
                                    _selectedCollaborationType = value;
                                  });
                                },
                                validator: (value) {
                                  if (value == null) {
                                    return 'Please select a collaboration type';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 24),

                              // 2) Opportunity Title
                              TextFormField(
                                controller: _titleController,
                                maxLength: 80,
                                decoration: const InputDecoration(
                                  labelText: 'Opportunity Title *',
                                  hintText:
                                      'Looking an export partner required for UAE market',
                                ),
                                validator: (value) {
                                  final text = value?.trim() ?? '';
                                  if (text.isEmpty) {
                                    return 'Please enter an opportunity title';
                                  }
                                  if (text.length > 80) {
                                    return 'Title must be 80 characters or less';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),

                              // 3) Describe Your Opportunity
                              TextFormField(
                                controller: _descriptionController,
                                maxLines: 8,
                                decoration: const InputDecoration(
                                  labelText: 'Describe Your Opportunity *',
                                  alignLabelWithHint: true,
                                  helperText:
                                      'Explain your business, current stage, what you expect from the collaborator, and proposed model. (Min 500 characters)',
                                ),
                                validator: (value) {
                                  final text = value?.trim() ?? '';
                                  if (text.isEmpty) {
                                    return 'Please describe your opportunity';
                                  }
                                  if (text.length < 500) {
                                    return 'Please write at least 500 characters';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 24),

                              // 4) Collaboration Scope & Geography
                              Text(
                                'Collaboration Scope & Geography',
                                style: AppTypography.titleSmall,
                              ),
                              const SizedBox(height: 8),
                              DropdownButtonFormField<String>(
                                decoration: const InputDecoration(
                                  labelText: 'Scope *',
                                ),
                                value: _selectedScope,
                                items: scopeOptions
                                    .map(
                                      (option) => DropdownMenuItem(
                                        value: option.value,
                                        child: Text(option.label),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) {
                                  setState(() {
                                    _selectedScope = value;
                                  });
                                },
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Please select collaboration scope';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 12),
                              if (_selectedScope == 'international') ...[
                                TextFormField(
                                  controller: _countriesController,
                                  decoration: const InputDecoration(
                                    labelText: 'Countries of Interest *',
                                    hintText: 'E.g., AE, SA, OM',
                                    helperText:
                                        'Enter country codes separated by comma or space (e.g., IN, AE, UK).',
                                  ),
                                ),
                                const SizedBox(height: 16),
                              ],

                              // 5) Preferred Collaboration Model (optional)
                              DropdownButtonFormField<String>(
                                decoration: const InputDecoration(
                                  labelText:
                                      'Preferred Collaboration Model (Optional)',
                                ),
                                value: _selectedPreferredModel,
                                items: preferredModelOptions
                                    .map(
                                      (option) => DropdownMenuItem(
                                        value: option.value,
                                        child: Text(option.label),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) {
                                  setState(() {
                                    _selectedPreferredModel = value;
                                  });
                                },
                              ),
                              const SizedBox(height: 24),

                              // 6) Industry
                              Text(
                                'Industry',
                                style: AppTypography.titleSmall,
                              ),
                              const SizedBox(height: 8),
                              if (_isLoadingIndustries)
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 8),
                                  child: LinearProgressIndicator(),
                                )
                              else if (_industriesError != null)
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _industriesError!,
                                      style: AppTypography.bodySmall
                                          .withColor(AppColor.error),
                                    ),
                                    TextButton(
                                      onPressed: _loadIndustries,
                                      child: const Text('Retry'),
                                    ),
                                  ],
                                )
                              else
                                DropdownButtonFormField<IndustryOption>(
                                  decoration: const InputDecoration(
                                    labelText: 'Select Industry *',
                                  ),
                                  value: _selectedIndustry,
                                  items: _industryOptions
                                      .map(
                                        (option) => DropdownMenuItem(
                                          value: option,
                                          child: Text(option.label),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (value) {
                                    setState(() {
                                      _selectedIndustry = value;
                                    });
                                  },
                                  validator: (value) {
                                    if (value == null) {
                                      return 'Please select an industry';
                                    }
                                    return null;
                                  },
                                ),
                              const SizedBox(height: 24),

                              // 7) Business Stage
                              DropdownButtonFormField<String>(
                                decoration: const InputDecoration(
                                  labelText: 'Business Stage *',
                                ),
                                value: _selectedBusinessStage,
                                items: businessStageOptions
                                    .map(
                                      (option) => DropdownMenuItem(
                                        value: option.value,
                                        child: Text(option.label),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) {
                                  setState(() {
                                    _selectedBusinessStage = value;
                                  });
                                },
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Please select business stage';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),

                              // 8) Years in Operation
                              DropdownButtonFormField<String>(
                                decoration: const InputDecoration(
                                  labelText: 'Years in Operation *',
                                ),
                                value: _selectedYearsInOperation,
                                items: yearsInOperationOptions
                                    .map(
                                      (option) => DropdownMenuItem(
                                        value: option.value,
                                        child: Text(option.label),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) {
                                  setState(() {
                                    _selectedYearsInOperation = value;
                                  });
                                },
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Please select years in operation';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),

                              // 9) Urgency
                              DropdownButtonFormField<String>(
                                decoration: const InputDecoration(
                                  labelText: 'Urgency *',
                                ),
                                value: _selectedUrgency,
                                items: urgencyOptions
                                    .map(
                                      (option) => DropdownMenuItem(
                                        value: option.value,
                                        child: Text(option.label),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) {
                                  setState(() {
                                    _selectedUrgency = value;
                                  });
                                },
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Please select urgency';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 24),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: isWide
                        ? const EdgeInsets.fromLTRB(32, 0, 32, 16)
                        : const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 640),
                        child: SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _isSubmitting ? null : _submit,
                            child: _isSubmitting
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor:
                                          AlwaysStoppedAnimation<Color>(
                                              Colors.white),
                                    ),
                                  )
                                : const Text(
                                    'Submit Collaboration Opportunity',
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );

            return formContent;
          },
        ),
      ),
    );
  }
}

class CollaborationTypeOption {
  final String id;
  final String label;

  const CollaborationTypeOption({
    required this.id,
    required this.label,
  });
}

// TODO: Replace the placeholder IDs below with actual collaboration_type_id
// values from your backend master data.
const List<CollaborationTypeOption> collaborationTypes = [
  CollaborationTypeOption(
    id: 'distributor_channel_partner',
    label: 'Distributor / Channel Partner',
  ),
  CollaborationTypeOption(
    id: 'investor_funding',
    label: 'Investor / Funding',
  ),
  CollaborationTypeOption(
    id: 'strategic_partner',
    label: 'Strategic Partner',
  ),
  CollaborationTypeOption(
    id: 'joint_venture',
    label: 'Joint Venture',
  ),
  CollaborationTypeOption(
    id: 'marketing_partner',
    label: 'Marketing Partner',
  ),
  CollaborationTypeOption(
    id: 'vendor_supplier',
    label: 'Vendor / Supplier',
  ),
  CollaborationTypeOption(
    id: 'export_import_partner',
    label: 'Export / Import Partner',
  ),
  CollaborationTypeOption(
    id: 'technology_partner',
    label: 'Technology Partner',
  ),
  CollaborationTypeOption(
    id: 'co_founder',
    label: 'Co-Founder',
  ),
  CollaborationTypeOption(
    id: 'franchise_partner',
    label: 'Franchise Partner',
  ),
  CollaborationTypeOption(
    id: 'advisory_mentor',
    label: 'Advisory / Mentor',
  ),
  CollaborationTypeOption(
    id: 'hiring_talent',
    label: 'Hiring / Talent',
  ),
  CollaborationTypeOption(
    id: 'other',
    label: 'Other',
  ),
];

class ScopeOption {
  final String value;
  final String label;

  const ScopeOption({required this.value, required this.label});
}

const List<ScopeOption> scopeOptions = [
  ScopeOption(value: 'same_city', label: 'Same City'),
  ScopeOption(value: 'same_state', label: 'Same State'),
  ScopeOption(value: 'same_country', label: 'Same Country'),
  ScopeOption(value: 'international', label: 'International'),
];

class PreferredModelOption {
  final String value;
  final String label;

  const PreferredModelOption({required this.value, required this.label});
}

const List<PreferredModelOption> preferredModelOptions = [
  PreferredModelOption(value: 'revenue_share', label: 'Revenue Share'),
  PreferredModelOption(value: 'commission_based', label: 'Commission Based'),
  PreferredModelOption(value: 'equity', label: 'Equity'),
  PreferredModelOption(value: 'profit_sharing', label: 'Profit Sharing'),
  PreferredModelOption(value: 'fixed_contract', label: 'Fixed Contract'),
  PreferredModelOption(
    value: 'open_for_discussion',
    label: 'Open for Discussion',
  ),
];

class BusinessStageOption {
  final String value;
  final String label;

  const BusinessStageOption({required this.value, required this.label});
}

const List<BusinessStageOption> businessStageOptions = [
  BusinessStageOption(value: 'idea_stage', label: 'Idea Stage'),
  BusinessStageOption(value: 'early_revenue', label: 'Early Revenue'),
  BusinessStageOption(
    value: 'growing_10l_1cr',
    label: 'Growing (₹10L–₹1Cr)',
  ),
  BusinessStageOption(
    value: 'scaling_1cr_10cr',
    label: 'Scaling (₹1Cr–₹10Cr)',
  ),
  BusinessStageOption(
    value: 'established_10cr_plus',
    label: 'Established (₹10Cr+)',
  ),
];

class YearsInOperationOption {
  final String value;
  final String label;

  const YearsInOperationOption({required this.value, required this.label});
}

const List<YearsInOperationOption> yearsInOperationOptions = [
  YearsInOperationOption(
    value: 'less_than_1_year',
    label: '<1 Year',
  ),
  YearsInOperationOption(
    value: '1_3_years',
    label: '1–3 Years',
  ),
  YearsInOperationOption(
    value: '3_7_years',
    label: '3–7 Years',
  ),
  YearsInOperationOption(
    value: '7_plus_years',
    label: '7+ Years',
  ),
];

class UrgencyOption {
  final String value;
  final String label;

  const UrgencyOption({required this.value, required this.label});
}

const List<UrgencyOption> urgencyOptions = [
  UrgencyOption(
    value: 'immediate_30_days',
    label: 'Immediate (Within 30 days)',
  ),
  UrgencyOption(
    value: 'one_to_three_months',
    label: '1–3 Months',
  ),
  UrgencyOption(
    value: 'three_to_six_months',
    label: '3–6 Months',
  ),
  UrgencyOption(
    value: 'exploratory',
    label: 'Exploratory',
  ),
];

class IndustryOption {
  final String id;
  final String label;

  const IndustryOption({
    required this.id,
    required this.label,
  });
}

