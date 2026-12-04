import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../profile/presentation/bloc/profile_bloc.dart';
import '../../data/models/leadership_models.dart';
import '../../data/repositories/leadership_repository.dart';

class LeadershipVoteSheet extends StatefulWidget {
  final LeadershipNominationModel candidate;
  final LeadershipRepository repository;
  final VoidCallback onVoted;

  const LeadershipVoteSheet({
    super.key,
    required this.candidate,
    required this.repository,
    required this.onVoted,
  });

  static Future<void> show(
    BuildContext context, {
    required LeadershipNominationModel candidate,
    required LeadershipRepository repository,
    required VoidCallback onVoted,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LeadershipVoteSheet(
          candidate: candidate,
          repository: repository,
          onVoted: onVoted,
        ),
      ),
    );
  }

  @override
  State<LeadershipVoteSheet> createState() => _LeadershipVoteSheetState();
}

class _LeadershipVoteSheetState extends State<LeadershipVoteSheet> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _companyCtrl = TextEditingController();
  final _designationCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool _showScrollHint = true;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(() {
      if (_showScrollHint && _scrollCtrl.offset > 30) {
        setState(() => _showScrollHint = false);
      }
    });
    final profile = context.read<ProfileBloc>().state.profile;
    if (profile != null) {
      _nameCtrl.text = profile.displayName;
      _emailCtrl.text = profile.email ?? '';
      _companyCtrl.text = profile.companyName ?? '';
      _designationCtrl.text = profile.designation ?? '';
      _phoneCtrl.text = profile.phone ?? '';
      _cityCtrl.text = profile.city?.name ?? '';
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _companyCtrl.dispose();
    _designationCtrl.dispose();
    _phoneCtrl.dispose();
    _cityCtrl.dispose();
    _reasonCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitVote() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      final result = await widget.repository.castVote(
        nominationId: widget.candidate.id,
        campaignId: widget.candidate.campaignId,
        voterName: _nameCtrl.text.trim(),
        voterEmail: _emailCtrl.text.trim(),
        voterCompany: _companyCtrl.text.trim(),
        voterDesignation: _designationCtrl.text.trim(),
        voterPhone: _phoneCtrl.text.trim(),
        voterCity: _cityCtrl.text.trim(),
        supportReason: _reasonCtrl.text.trim().isEmpty
            ? 'Supporting leadership nomination'
            : _reasonCtrl.text.trim(),
      );
      if (!mounted) return;
      if (result.alreadyVoted) {
        Navigator.of(context).pop();
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Vote Already Cast'),
            content: Text(
              result.message.isNotEmpty
                  ? result.message
                  : '1 Member = 1 Vote per nominee policy applies. You have already voted for ${widget.candidate.fullName}.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
        );
        return;
      }
      if (result.success) {
        widget.onVoted();
        Navigator.of(context).pop();
        AppSnackBar.showSuccess(context, result.message);
      } else {
        AppSnackBar.showError(context, result.message);
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(
          context,
          'Unable to record vote. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColor.darkSurface : Colors.white;
    final titleColor = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;
    final bodyColor = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;
    final c = widget.candidate;

    return Scaffold(
      appBar: const AppCommonBar(title: 'Cast Your Vote', showBack: true),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          controller: _scrollCtrl,
          padding: EdgeInsets.fromLTRB(
            18,
            16,
            18,
            MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: (c.userId.isNotEmpty &&
                        c.userId !=
                            context.read<ProfileBloc>().state.profile?.userId &&
                        c.userId !=
                            context.read<ProfileBloc>().state.profile?.id)
                    ? () => Navigator.of(context).pushNamed(
                          AppRoutes.peerProfile,
                          arguments: c.userId,
                        )
                    : null,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark ? AppColor.darkSurface : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isDark ? AppColor.darkBorder : AppColor.lightBorder,
                    ),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundImage: c.photoUrl.isNotEmpty
                            ? NetworkImage(c.photoUrl)
                            : null,
                        child: c.photoUrl.isEmpty
                            ? Text(c.fullName.isNotEmpty ? c.fullName[0] : 'P')
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.fullName,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: titleColor,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${c.appliedRoleName}${c.scopeName.isNotEmpty ? ' • ${c.scopeName}' : ''}',
                              style: TextStyle(fontSize: 13, color: bodyColor),
                            ),
                            if (c.designation.isNotEmpty || c.company.isNotEmpty)
                              Text(
                                [
                                  c.designation,
                                  c.company,
                                ].where((s) => s.isNotEmpty).join(' • '),
                                style: TextStyle(fontSize: 12.5, color: bodyColor),
                              ),
                          ],
                        ),
                      ),
                      if (c.userId.isNotEmpty &&
                          c.userId !=
                              context.read<ProfileBloc>().state.profile?.userId &&
                          c.userId !=
                              context.read<ProfileBloc>().state.profile?.id)
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 16,
                          color: bodyColor,
                        ),
                    ],
                  ),
                ),
              ),
              if (c.bio.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(c.bio, style: TextStyle(fontSize: 13, color: bodyColor)),
              ],
              if (c.visionStatement.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'Vision: ${c.visionStatement}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontStyle: FontStyle.italic,
                    color: bodyColor,
                  ),
                ),
              ],
                if (c.creativeUrl.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      c.creativeUrl,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                ],
              const SizedBox(height: 14),
              _tf(_nameCtrl, 'Full Name *'),
              _tf(
                _emailCtrl,
                'Email Address *',
                kb: TextInputType.emailAddress,
              ),
              Row(
                children: [
                  Expanded(child: _tf(_companyCtrl, 'Business')),
                  const SizedBox(width: 10),
                  Expanded(child: _tf(_designationCtrl, 'Designation')),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: _tf(_phoneCtrl, 'Phone *', kb: TextInputType.phone),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: _tf(_cityCtrl, 'City *')),
                ],
              ),
              TextField(
                controller: _reasonCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Reason for vote (Optional)',
                  hintText: 'Share your reason...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: c.hasVoted || _submitting ? null : _submitVote,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.primaryBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _submitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(c.hasVoted ? 'Voted ✓' : 'Submit My Vote'),
                ),
              ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _tf(TextEditingController ctrl, String label, {TextInputType? kb}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: ctrl,
        keyboardType: kb,
        decoration: InputDecoration(
          labelText: label,
          isDense: true,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}
