import 'package:flutter/material.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../domain/entities/ask_form_config_entity.dart';
import '../../domain/entities/ask_submission_entity.dart';
import '../widgets/ask_bottom_button.dart';
import '../widgets/ask_choice_chips_group.dart';
import '../widgets/ask_step_header.dart';
import '../widgets/ask_text_input_group.dart';

class AskStep2FiltersScreen extends StatefulWidget {
  final AskSubmissionEntity submission;

  const AskStep2FiltersScreen({
    super.key,
    required this.submission,
  });

  @override
  State<AskStep2FiltersScreen> createState() => _AskStep2FiltersScreenState();
}

class _AskStep2FiltersScreenState extends State<AskStep2FiltersScreen> {
  final Map<String, TextEditingController> _filterTextControllers = {};
  final Map<String, Set<String>> _selectedFilterOptions = {};

  @override
  void initState() {
    super.initState();
    final ind = widget.submission.industry ??
        (widget.submission.customAnswers['referral_industry'] is List
            ? (widget.submission.customAnswers['referral_industry'] as List).firstOrNull?.toString()
            : widget.submission.customAnswers['referral_industry']?.toString());
    if (ind != null && ind.isNotEmpty) {
      _selectedFilterOptions['industry'] = {ind};
      _selectedFilterOptions['referral_industry'] = {ind};
    }

    final geo = widget.submission.geography ??
        (widget.submission.customAnswers['referral_geography'] is List
            ? (widget.submission.customAnswers['referral_geography'] as List).firstOrNull?.toString()
            : widget.submission.customAnswers['referral_geography']?.toString());
    if (geo != null && geo.isNotEmpty) {
      _selectedFilterOptions['geography'] = {geo};
      _selectedFilterOptions['referral_geography'] = {geo};
    }

    if (widget.submission.businessStage != null) {
      _selectedFilterOptions['business_stage'] = {widget.submission.businessStage!};
    }
    if (widget.submission.timeline != null) {
      _selectedFilterOptions['timeline'] = {widget.submission.timeline!};
    }
    if (widget.submission.expectedOutcome.isNotEmpty) {
      _getController('expected_outcome').text = widget.submission.expectedOutcome;
    }
  }

  @override
  void dispose() {
    for (final ctrl in _filterTextControllers.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  TextEditingController _getController(String key) {
    return _filterTextControllers.putIfAbsent(key, () => TextEditingController());
  }

  void _onOptionToggled(AskOptionGroupEntity group, String optionCode) {
    setState(() {
      final current = _selectedFilterOptions[group.code] ?? <String>{};
      if (group.isMultiSelect) {
        if (current.contains(optionCode)) {
          current.remove(optionCode);
        } else {
          current.add(optionCode);
        }
      } else {
        current.clear();
        current.add(optionCode);
      }
      _selectedFilterOptions[group.code] = current;

      // Sync between aliases so checking either key works uniformly
      if (group.code == 'referral_industry') {
        _selectedFilterOptions['industry'] = Set.from(current);
      } else if (group.code == 'industry') {
        _selectedFilterOptions['referral_industry'] = Set.from(current);
      } else if (group.code == 'referral_geography') {
        _selectedFilterOptions['geography'] = Set.from(current);
      } else if (group.code == 'geography') {
        _selectedFilterOptions['referral_geography'] = Set.from(current);
      }
    });
  }

  String _formatFilterLabel(String key) {
    switch (key.toLowerCase()) {
      case 'referral_industry':
      case 'industry':
        return 'Industry';
      case 'referral_geography':
      case 'geography':
        return 'Geography';
      case 'business_stage':
        return 'Business stage';
      case 'timeline':
      case 'help_timing':
        return 'Timeline';
      case 'expected_outcome':
        return 'Expected outcome';
      default:
        return key
            .replaceAll('_', ' ')
            .split(' ')
            .map((w) => w.isNotEmpty ? '${w[0].toUpperCase()}${w.substring(1)}' : '')
            .join(' ');
    }
  }

  List<String> _getEffectiveFilterKeys(AskFormConfigEntity config) {
    final isReferral = widget.submission.flow.code.toLowerCase() == 'referral';
    List<String> filterKeys = config.filterSectionKeys;
    if (filterKeys.isEmpty) {
      final detailKeySet = config.detailSectionKeys.toSet();
      filterKeys = config.groups
          .where((g) => !detailKeySet.contains(g.code))
          .map((g) => g.code)
          .toList();
    }

    if (filterKeys.isEmpty) {
      if (isReferral) {
        filterKeys = ['referral_industry', 'referral_geography'];
      } else {
        // Collaboration and all other general flows
        filterKeys = [
          'industry',
          'geography',
          'business_stage',
          'timeline',
          'expected_outcome',
        ];
      }
    }
    return filterKeys;
  }

  AskOptionGroupEntity? _resolveGroup(AskFormConfigEntity config, String key) {
    var group = config.getGroupByCode(key);
    if (group != null && group.isActive && group.options.isNotEmpty) {
      return group;
    }

    final lowerKey = key.toLowerCase();
    if (lowerKey.contains('industry')) {
      return AskOptionGroupEntity(
        id: 'fallback_$key',
        code: key,
        name: 'Industry',
        description: 'Select industry',
        inputType: 'single_select',
        isMultiSelect: false,
        isRequired: true,
        options: const [
          AskOptionEntity(id: '1', code: 'tech', label: 'Tech & Software'),
          AskOptionEntity(id: '2', code: 'manufacturing', label: 'Manufacturing'),
          AskOptionEntity(id: '3', code: 'retail', label: 'Retail & E-commerce'),
          AskOptionEntity(id: '4', code: 'food', label: 'Food & Beverage'),
          AskOptionEntity(id: '5', code: 'healthcare', label: 'Healthcare'),
          AskOptionEntity(id: '6', code: 'finance', label: 'Finance & Fintech'),
          AskOptionEntity(id: '7', code: 'real_estate', label: 'Real Estate'),
          AskOptionEntity(id: '8', code: 'auto_components', label: 'Auto components'),
          AskOptionEntity(id: '9', code: 'services', label: 'Professional Services'),
          AskOptionEntity(id: '10', code: 'other', label: 'Other'),
        ],
      );
    }

    if (lowerKey.contains('geography')) {
      return AskOptionGroupEntity(
        id: 'fallback_$key',
        code: key,
        name: 'Geography',
        description: 'Select geography',
        inputType: 'single_select',
        isMultiSelect: false,
        isRequired: true,
        options: const [
          AskOptionEntity(id: '1', code: 'my_city', label: 'My city'),
          AskOptionEntity(id: '2', code: 'pan_india', label: 'Pan-India'),
          AskOptionEntity(id: '3', code: 'international', label: 'International'),
        ],
      );
    }

    if (lowerKey.contains('business_stage') || lowerKey.contains('stage')) {
      return AskOptionGroupEntity(
        id: 'fallback_$key',
        code: key,
        name: 'Business stage',
        description: 'Select business stage',
        inputType: 'single_select',
        isMultiSelect: false,
        isRequired: false,
        options: const [
          AskOptionEntity(id: '1', code: 'idea_prototype', label: 'Idea / Prototype'),
          AskOptionEntity(id: '2', code: 'early_stage', label: 'Early stage'),
          AskOptionEntity(id: '3', code: 'growth_stage', label: 'Growth stage'),
          AskOptionEntity(id: '4', code: 'established', label: 'Established'),
          AskOptionEntity(id: '5', code: 'any_stage', label: 'Any stage'),
        ],
      );
    }

    if (lowerKey.contains('timeline') || lowerKey.contains('timing')) {
      return AskOptionGroupEntity(
        id: 'fallback_$key',
        code: key,
        name: 'Timeline',
        description: 'Select timeline',
        inputType: 'single_select',
        isMultiSelect: false,
        isRequired: false,
        options: const [
          AskOptionEntity(id: '1', code: 'immediate', label: 'Immediate (< 1 mo)'),
          AskOptionEntity(id: '2', code: '1_3_months', label: '1 - 3 months'),
          AskOptionEntity(id: '3', code: '3_6_months', label: '3 - 6 months'),
          AskOptionEntity(id: '4', code: 'flexible', label: 'Flexible'),
        ],
      );
    }

    return group;
  }

  bool _canContinue(AskFormConfigEntity config) {
    final filterKeys = _getEffectiveFilterKeys(config);
    final rendered = <String>{};

    for (final key in filterKeys) {
      if (rendered.contains(key.toLowerCase())) continue;
      rendered.add(key.toLowerCase());

      final group = _resolveGroup(config, key);

      // Expected outcome is optional and does not block continuing
      if (key == 'expected_outcome') {
        continue;
      }

      if (group != null && group.options.isNotEmpty) {
        final isMandatory = key.contains('industry') ||
            key.contains('geography') ||
            group.isRequired;

        if (isMandatory) {
          final selected = _selectedFilterOptions[group.code] ??
              _selectedFilterOptions[key] ??
              _selectedFilterOptions[key.replaceAll('referral_', '')] ??
              {};
          if (selected.isEmpty) {
            return false;
          }
        }
      } else {
        if (group?.isRequired == true) {
          final ctrl = _filterTextControllers[key];
          if (ctrl == null || ctrl.text.trim().isEmpty) {
            return false;
          }
        }
      }
    }
    return true;
  }

  void _onPreview() {
    final customAnswers = Map<String, dynamic>.from(widget.submission.customAnswers);
    for (final entry in _filterTextControllers.entries) {
      if (entry.value.text.trim().isNotEmpty) {
        customAnswers[entry.key] = entry.value.text.trim();
      }
    }
    for (final entry in _selectedFilterOptions.entries) {
      if (entry.value.isNotEmpty) {
        customAnswers[entry.key] = entry.value.toList();
      }
    }

    final selectedIndustry = _selectedFilterOptions['industry']?.firstOrNull ??
        _selectedFilterOptions['referral_industry']?.firstOrNull;
    final selectedGeography = _selectedFilterOptions['geography']?.firstOrNull ??
        _selectedFilterOptions['referral_geography']?.firstOrNull;
    final selectedStage = _selectedFilterOptions['business_stage']?.firstOrNull;
    final selectedTimeline = _selectedFilterOptions['timeline']?.firstOrNull ??
        _selectedFilterOptions['help_timing']?.firstOrNull;

    if (selectedIndustry != null) {
      customAnswers['industry'] = [selectedIndustry];
      customAnswers['referral_industry'] = [selectedIndustry];
    }
    if (selectedGeography != null) {
      customAnswers['geography'] = [selectedGeography];
      customAnswers['referral_geography'] = [selectedGeography];
    }
    if (selectedStage != null) {
      customAnswers['business_stage'] = [selectedStage];
    }
    if (selectedTimeline != null) {
      customAnswers['timeline'] = [selectedTimeline];
    }

    final updatedSubmission = widget.submission.copyWith(
      industry: selectedIndustry,
      geography: selectedGeography,
      businessStage: selectedStage,
      timeline: selectedTimeline,
      expectedOutcome: _filterTextControllers['expected_outcome']?.text.trim() ?? '',
      customAnswers: customAnswers,
    );

    final isReferral = widget.submission.flow.code.toLowerCase() == 'referral';

    if (isReferral) {
      Navigator.of(context).pushNamed(
        AppRoutes.askReferralReason,
        arguments: updatedSubmission,
      );
    } else {
      Navigator.of(context).pushNamed(
        AppRoutes.askPreview,
        arguments: updatedSubmission,
      );
    }
  }

  List<Widget> _buildFilterSections(AskFormConfigEntity config) {
    final widgets = <Widget>[];
    final filterKeys = _getEffectiveFilterKeys(config);
    final rendered = <String>{};

    for (final key in filterKeys) {
      if (rendered.contains(key.toLowerCase())) continue;
      rendered.add(key.toLowerCase());

      final group = _resolveGroup(config, key);

      if (group != null && group.options.isNotEmpty) {
        final selected = _selectedFilterOptions[group.code] ??
            _selectedFilterOptions[key] ??
            <String>{};
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AskChoiceChipsGroup(
              group: group,
              selectedCodes: selected,
              onOptionToggled: (code) => _onOptionToggled(group, code),
            ),
          ),
        );
      } else {
        final ctrl = _getController(key);
        final label = group != null && group.name.isNotEmpty
            ? group.name
            : _formatFilterLabel(key);
        final hint = group != null && group.description.isNotEmpty
            ? group.description
            : (key == 'expected_outcome'
                ? 'One line: what success looks like (optional)'
                : 'Enter ${label.toLowerCase()}');

        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AskTextInputGroup(
              label: label,
              hintText: hint,
              controller: ctrl,
              onChanged: (_) => setState(() {}),
            ),
          ),
        );
      }
    }

    return widgets;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final config = widget.submission.formConfig ?? const AskFormConfigEntity();
    final isReferral = widget.submission.flow.code.toLowerCase() == 'referral';

    final headerTitle = isReferral ? 'Industry and geography' : 'A few filters';
    final headerSubtitle = isReferral ? 'Step 2 of 3' : 'Step 2 of 3 · Helps us find the right fit';
    final buttonLabel = isReferral ? 'Continue' : 'Preview my request';

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      appBar: AppCommonBar(
        title: widget.submission.flow.name,
        showBack: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            AskStepHeader(
              title: headerTitle,
              subtitle: headerSubtitle,
            ),
            const SizedBox(height: 4),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final w = constraints.maxWidth;
                  final hPad = w < 380 ? 12.0 : (w > 600 ? 24.0 : 14.0);
                  return SingleChildScrollView(
                    padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 6),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 680),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: _buildFilterSections(config),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            AskBottomButton(
              label: buttonLabel,
              onPressed: _canContinue(config) ? _onPreview : null,
            ),
          ],
        ),
      ),
    );
  }
}
