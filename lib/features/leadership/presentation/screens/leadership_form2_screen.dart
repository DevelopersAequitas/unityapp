import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../data/repositories/leadership_repository.dart';

const _kTurnoverBands = [
  '< ₹1 Cr',
  '₹1 Cr - ₹5 Cr',
  '₹5 Cr - ₹25 Cr',
  '₹25 Cr - ₹100 Cr',
  '₹100 Cr+',
];

class LeadershipForm2Screen extends StatefulWidget {
  final String nominationId;

  const LeadershipForm2Screen({super.key, required this.nominationId});

  @override
  State<LeadershipForm2Screen> createState() => _LeadershipForm2ScreenState();
}

class _LeadershipForm2ScreenState extends State<LeadershipForm2Screen> {
  final _repo = LeadershipRepository();
  bool _loading = true;
  bool _submitting = false;
  bool _isSubmitted = false;
  String? _error;
  int _step = 0;
  int _minBenchCount = 7;

  // Step 1: Section A & B
  final _businessTypeCtrl = TextEditingController();
  final _yearFoundedCtrl = TextEditingController();
  String _turnoverBand = _kTurnoverBands[1];
  final _teamSizeCtrl = TextEditingController();
  final _achievementsCtrl = TextEditingController();
  final _leadershipRolesCtrl = TextEditingController();
  final _largestCommunityCtrl = TextEditingController();
  final _developedLeadersCtrl = TextEditingController();
  final _failureLearningCtrl = TextEditingController();

  // Step 2: Section C & D
  final _associationsCtrl = TextEditingController();
  final _institutionsCtrl = TextEditingController();
  final _sponsorsCtrl = TextEditingController();
  bool _benchDeclaration = false;
  final List<Map<String, TextEditingController>> _benchControllers = [];

  // Step 3: Section E & F
  final _targetsCtrl = TextEditingController();
  final _first90Ctrl = TextEditingController();
  final _fundingPlanCtrl = TextEditingController();
  final _biggestRiskCtrl = TextEditingController();
  final _hoursPerWeekCtrl = TextEditingController();
  final _competingCtrl = TextEditingController();
  final _whyPeersCtrl = TextEditingController();
  final _roleUnderstandingCtrl = TextEditingController();
  bool _tenureAccepted = false;

  // Step 4: Section G & H
  final _ref1NameCtrl = TextEditingController();
  final _ref1RelCtrl = TextEditingController();
  final _ref1MobCtrl = TextEditingController();
  final _ref1YearsCtrl = TextEditingController();
  final _ref2NameCtrl = TextEditingController();
  final _ref2RelCtrl = TextEditingController();
  final _ref2MobCtrl = TextEditingController();
  final _ref2YearsCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [
      _businessTypeCtrl,
      _yearFoundedCtrl,
      _teamSizeCtrl,
      _achievementsCtrl,
      _leadershipRolesCtrl,
      _largestCommunityCtrl,
      _developedLeadersCtrl,
      _failureLearningCtrl,
      _associationsCtrl,
      _institutionsCtrl,
      _sponsorsCtrl,
      _targetsCtrl,
      _first90Ctrl,
      _fundingPlanCtrl,
      _biggestRiskCtrl,
      _hoursPerWeekCtrl,
      _competingCtrl,
      _whyPeersCtrl,
      _roleUnderstandingCtrl,
      _ref1NameCtrl,
      _ref1RelCtrl,
      _ref1MobCtrl,
      _ref1YearsCtrl,
      _ref2NameCtrl,
      _ref2RelCtrl,
      _ref2MobCtrl,
      _ref2YearsCtrl,
    ]) {
      c.dispose();
    }
    for (final m in _benchControllers) {
      for (final c in m.values) {
        c.dispose();
      }
    }
    super.dispose();
  }

  void _addBenchRow() {
    _benchControllers.add({
      'name': TextEditingController(),
      'mobile': TextEditingController(),
      'city': TextEditingController(),
      'industry': TextEditingController(),
      'relationship': TextEditingController(),
      'proposed_role': TextEditingController(),
      'status': TextEditingController(text: 'Committed'),
      'timeline': TextEditingController(text: '30'),
    });
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await _repo.fetchForm2Structure(widget.nominationId);
      final data = res['data'] is Map ? res['data'] as Map : res;
      _isSubmitted = data['is_submitted'] == true;
      final benchReq = data['bench_requirement'];
      if (benchReq is Map) {
        _minBenchCount =
            int.tryParse((benchReq['min_count'] ?? 7).toString()) ?? 7;
      }
      if (_benchControllers.isEmpty) {
        for (int i = 0; i < _minBenchCount; i++) {
          _addBenchRow();
        }
      }
    } catch (e) {
      _error = 'Unable to load Form 2.';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _fillTestData() {
    setState(() {
      _businessTypeCtrl.text = 'IT Services / Consulting';
      _yearFoundedCtrl.text = '2018';
      _turnoverBand = _kTurnoverBands[2];
      _teamSizeCtrl.text = '25';
      _achievementsCtrl.text =
          '1. Scaled across 3 states\n2. 15+ enterprise clients\n3. State Innovation Award';
      _leadershipRolesCtrl.text = 'VP, Chamber of Commerce (2021-2024)';
      _largestCommunityCtrl.text = 'Led 40-member founder council';
      _developedLeadersCtrl.text = 'Mentored 2 Circle Chairs';
      _failureLearningCtrl.text =
          'Learned to delegate early and set clear milestones';
      _associationsCtrl.text = 'CII, FICCI, BNI';
      _institutionsCtrl.text = 'Local University & Startup Incubator';
      _sponsorsCtrl.text = 'Apex Tech & Metro Bank';
      for (int i = 0; i < _benchControllers.length; i++) {
        final m = _benchControllers[i];
        m['name']!.text = 'Leader ${i + 1}';
        m['mobile']!.text = '+91987654321$i';
        m['city']!.text = 'Ahmedabad';
        m['industry']!.text = 'Technology';
        m['relationship']!.text = 'Business Colleague';
        m['proposed_role']!.text = 'Industry Director';
      }
      _benchDeclaration = true;
      _targetsCtrl.text =
          '6M: 5 Circles, 120 Peers | 12M: 12 Circles, 350 Peers';
      _first90Ctrl.text =
          '1. Advisory council\n2. Regional convening\n3. Launch 2 Circles';
      _fundingPlanCtrl.text = 'Self-funded via business operations';
      _biggestRiskCtrl.text = 'Time management — mitigated via dedicated team';
      _hoursPerWeekCtrl.text = '10-12 hours/week';
      _competingCtrl.text = 'None';
      _whyPeersCtrl.text = 'High-trust ethical peer collaboration';
      _roleUnderstandingCtrl.text =
          'Build and mentor sustainable local circles';
      _tenureAccepted = true;
      _ref1NameCtrl.text = 'Dr. Sunil Mehta';
      _ref1RelCtrl.text = 'Business Mentor';
      _ref1MobCtrl.text = '+919822001122';
      _ref1YearsCtrl.text = '6';
      _ref2NameCtrl.text = 'Sunita Trivedi';
      _ref2RelCtrl.text = 'Chamber Director';
      _ref2MobCtrl.text = '+919822003344';
      _ref2YearsCtrl.text = '4';
    });
    AppSnackBar.showSuccess(context, 'Test data filled for all 4 steps!');
  }

  bool _validateCurrentStep() {
    String? err;
    if (_step == 0) {
      if (_businessTypeCtrl.text.trim().isEmpty ||
          _yearFoundedCtrl.text.trim().isEmpty ||
          _teamSizeCtrl.text.trim().isEmpty ||
          _achievementsCtrl.text.trim().isEmpty ||
          _leadershipRolesCtrl.text.trim().isEmpty ||
          _largestCommunityCtrl.text.trim().isEmpty ||
          _developedLeadersCtrl.text.trim().isEmpty ||
          _failureLearningCtrl.text.trim().isEmpty) {
        err =
            'Please fill all required (*) fields in Business Credibility & Leadership Track Record.';
      }
    } else if (_step == 1) {
      if (_associationsCtrl.text.trim().isEmpty ||
          _institutionsCtrl.text.trim().isEmpty ||
          _sponsorsCtrl.text.trim().isEmpty) {
        err = 'Please fill all required (*) fields in Network Strength.';
      } else {
        for (int i = 0; i < _benchControllers.length; i++) {
          final m = _benchControllers[i];
          if (m['name']!.text.trim().isEmpty ||
              m['mobile']!.text.trim().isEmpty ||
              m['city']!.text.trim().isEmpty ||
              m['industry']!.text.trim().isEmpty ||
              m['relationship']!.text.trim().isEmpty ||
              m['proposed_role']!.text.trim().isEmpty) {
            err =
                'Please complete all required (*) fields for Bench Member #${i + 1}.';
            break;
          }
        }
        if (err == null && !_benchDeclaration) {
          err = 'Please confirm the Leadership Bench declaration.';
        }
      }
    } else if (_step == 2) {
      if (_targetsCtrl.text.trim().isEmpty ||
          _first90Ctrl.text.trim().isEmpty ||
          _fundingPlanCtrl.text.trim().isEmpty ||
          _biggestRiskCtrl.text.trim().isEmpty ||
          _hoursPerWeekCtrl.text.trim().isEmpty ||
          _competingCtrl.text.trim().isEmpty ||
          _whyPeersCtrl.text.trim().isEmpty ||
          _roleUnderstandingCtrl.text.trim().isEmpty) {
        err =
            'Please fill all required (*) fields in 12-Month Plan & Commitment.';
      } else if (!_tenureAccepted) {
        err = 'Please accept the 1-Year Stewardship Tenure.';
      }
    } else if (_step == 3) {
      if (_ref1NameCtrl.text.trim().isEmpty ||
          _ref1RelCtrl.text.trim().isEmpty ||
          _ref1MobCtrl.text.trim().isEmpty ||
          _ref1YearsCtrl.text.trim().isEmpty ||
          _ref2NameCtrl.text.trim().isEmpty ||
          _ref2RelCtrl.text.trim().isEmpty ||
          _ref2MobCtrl.text.trim().isEmpty ||
          _ref2YearsCtrl.text.trim().isEmpty) {
        err = 'Please fill all required (*) fields for both References.';
      }
    }
    if (err != null) {
      AppSnackBar.showError(context, err);
      return false;
    }
    return true;
  }

  Future<void> _submit() async {
    if (_submitting || !_validateCurrentStep()) return;
    if (!_benchDeclaration || !_tenureAccepted) {
      AppSnackBar.showError(
        context,
        'Please accept the Bench Declaration and 1-Year Tenure.',
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      await _repo.submitForm2(widget.nominationId, {
        'section_a_business_credibility': {
          'business_type': _businessTypeCtrl.text.trim(),
          'year_founded': _yearFoundedCtrl.text.trim(),
          'annual_turnover_band': _turnoverBand,
          'team_size': _teamSizeCtrl.text.trim(),
          'achievements': _achievementsCtrl.text.trim(),
        },
        'section_b_leadership_track_record': {
          'leadership_roles': _leadershipRolesCtrl.text.trim(),
          'largest_community': _largestCommunityCtrl.text.trim(),
          'developed_leaders': _developedLeadersCtrl.text.trim(),
          'leadership_failure_learning': _failureLearningCtrl.text.trim(),
        },
        'section_c_network_strength': {
          'associations': _associationsCtrl.text.trim(),
          'institutions_access': _institutionsCtrl.text.trim(),
          'sponsors_partners': _sponsorsCtrl.text.trim(),
        },
        'section_d_leadership_bench': {
          'declaration_confirmed': true,
          'bench_members': _benchControllers
              .map((m) => m.map((k, v) => MapEntry(k, v.text.trim())))
              .toList(),
        },
        'section_e_12_month_plan': {
          'targets_6_12_months': _targetsCtrl.text.trim(),
          'first_90_days': _first90Ctrl.text.trim(),
          'funding_plan': _fundingPlanCtrl.text.trim(),
          'biggest_risk': _biggestRiskCtrl.text.trim(),
        },
        'section_f_commitment_fit': {
          'hours_per_week': _hoursPerWeekCtrl.text.trim(),
          'competing_commitments': _competingCtrl.text.trim(),
          'why_peers_global': _whyPeersCtrl.text.trim(),
          'role_understanding': _roleUnderstandingCtrl.text.trim(),
          'performance_tenure_accepted': true,
        },
        'section_g_references': {
          'ref_1_name': _ref1NameCtrl.text.trim(),
          'ref_1_relationship': _ref1RelCtrl.text.trim(),
          'ref_1_mobile': _ref1MobCtrl.text.trim(),
          'ref_1_years': _ref1YearsCtrl.text.trim(),
          'ref_2_name': _ref2NameCtrl.text.trim(),
          'ref_2_relationship': _ref2RelCtrl.text.trim(),
          'ref_2_mobile': _ref2MobCtrl.text.trim(),
          'ref_2_years': _ref2YearsCtrl.text.trim(),
        },
        'section_h_documents': {},
      });
      if (!mounted) return;
      AppSnackBar.showSuccess(context, 'Form 2 submitted successfully!');
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) AppSnackBar.showError(context, 'Unable to submit Form 2.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppCommonBar(title: 'Jury Evaluation', showBack: true),
      body: SafeArea(
        top: false,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? AppErrorView(
                title: 'Form 2 Unavailable',
                message: _error!,
                onRetry: _load,
              )
            : _isSubmitted
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.verified_rounded,
                        size: 56,
                        color: Colors.green,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Jury Evaluation Portfolio Submitted',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              )
            : Column(
                children: [
                  if (kDebugMode)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _fillTestData,
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            'Fill Test Data',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: _buildStepContent(),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: Row(
                      children: [
                        if (_step > 0)
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => setState(() => _step -= 1),
                              child: const Text('Back'),
                            ),
                          ),
                        if (_step > 0) const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _submitting
                                ? null
                                : (_step < 3
                                      ? () => setState(() => _step += 1)
                                      : _submit),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColor.primaryBlue,
                              foregroundColor: Colors.white,
                            ),
                            child: _submitting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(_step < 3 ? 'Next' : 'Submit Form 2'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  List<Widget> _buildStepContent() {
    switch (_step) {
      case 0:
        return [
          _title('Business Credibility'),
          _tf(_businessTypeCtrl, 'Business / Industry Sector *'),
          _tf(_yearFoundedCtrl, 'Year Founded *', kb: TextInputType.number),
          DropdownButtonFormField<String>(
            initialValue: _turnoverBand,
            decoration: InputDecoration(
              labelText: 'Annual Turnover Band *',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            items: _kTurnoverBands
                .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _turnoverBand = v);
            },
          ),
          const SizedBox(height: 12),
          _tf(_teamSizeCtrl, 'Core Team Size *', kb: TextInputType.number),
          _tf(
            _achievementsCtrl,
            'Key Business Milestones & Scale Achievements *',
            lines: 3,
          ),
          _title('Leadership Track Record'),
          _tf(
            _leadershipRolesCtrl,
            'Past/Current Leadership Roles Held',
            lines: 2,
          ),
          _tf(_largestCommunityCtrl, 'Largest Community / Team Led'),
          _tf(_developedLeadersCtrl, 'Leaders Developed / Mentored', lines: 2),
          _tf(
            _failureLearningCtrl,
            'Key Leadership Setback & Learning',
            lines: 2,
          ),
        ];
      case 1:
        return [
          _title('Network Strength'),
          _tf(_associationsCtrl, 'Associations'),
          _tf(_institutionsCtrl, 'Institutions Access'),
          _tf(_sponsorsCtrl, 'Sponsors / Partners'),
          _title('Leadership Bench (Min $_minBenchCount)'),
          ...List.generate(_benchControllers.length, (i) {
            final m = _benchControllers[i];
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bench Member ${i + 1}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    _tf(m['name']!, 'Full Name *'),
                    _tf(m['mobile']!, 'Mobile *', kb: TextInputType.phone),
                    _tf(m['city']!, 'City *'),
                    _tf(m['industry']!, 'Industry *'),
                    _tf(m['relationship']!, 'Relationship *'),
                    _tf(m['proposed_role']!, 'Proposed Role *'),
                  ],
                ),
              ),
            );
          }),
          const Padding(
            padding: EdgeInsets.only(top: 6, bottom: 8),
            child: Text(
              'By submitting, you solemnly confirm the Leadership Bench details.',
              style: TextStyle(fontSize: 12.5, fontStyle: FontStyle.italic),
            ),
          ),
        ];
      case 2:
        return [
          _title('12-Month Plan'),
          _tf(_targetsCtrl, '6–12 Month Targets *', lines: 2),
          _tf(_first90Ctrl, 'First 90 Days Plan *', lines: 2),
          _tf(_fundingPlanCtrl, 'Funding Plan *', lines: 2),
          _tf(_biggestRiskCtrl, 'Biggest Risk & Mitigation *', lines: 2),
          _title('Commitment & Fit'),
          _tf(_hoursPerWeekCtrl, 'Hours Per Week *'),
          _tf(_competingCtrl, 'Competing Commitments *'),
          _tf(_whyPeersCtrl, 'Why Peers Global? *', lines: 2),
          _tf(_roleUnderstandingCtrl, 'Role Understanding *', lines: 2),
          const Padding(
            padding: EdgeInsets.only(top: 6, bottom: 8),
            child: Text(
              'By submitting, you accept the 1-Year Stewardship Tenure.',
              style: TextStyle(fontSize: 12.5, fontStyle: FontStyle.italic),
            ),
          ),
        ];
      default:
        return [
          _title('References (2 Required)'),
          _tf(_ref1NameCtrl, 'Reference 1 Name *'),
          _tf(_ref1RelCtrl, 'Reference 1 Relationship *'),
          _tf(_ref1MobCtrl, 'Reference 1 Mobile *', kb: TextInputType.phone),
          _tf(
            _ref1YearsCtrl,
            'Reference 1 Years Known *',
            kb: TextInputType.number,
          ),
          const Divider(height: 24),
          _tf(_ref2NameCtrl, 'Reference 2 Name *'),
          _tf(_ref2RelCtrl, 'Reference 2 Relationship *'),
          _tf(_ref2MobCtrl, 'Reference 2 Mobile *', kb: TextInputType.phone),
          _tf(
            _ref2YearsCtrl,
            'Reference 2 Years Known *',
            kb: TextInputType.number,
          ),
        ];
    }
  }

  Widget _title(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 10, top: 6),
    child: Text(
      t,
      style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
    ),
  );

  Widget _tf(
    TextEditingController c,
    String label, {
    int lines = 1,
    TextInputType? kb,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextField(
      controller: c,
      maxLines: lines,
      keyboardType: kb,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
  );
}
