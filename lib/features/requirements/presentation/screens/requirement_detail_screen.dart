import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:intl/intl.dart';
import 'package:unity/services/requirement_share_service.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/requirement_share_card.dart';

import '../../domain/entities/requirement.dart';
import '../bloc/requirement_bloc.dart';
import '../bloc/requirement_event.dart';
import '../bloc/requirement_state.dart';
import '../widgets/requirement_attachments.dart';
import '../widgets/requirement_info_chip.dart';
import '../widgets/requirement_user_section.dart';

class RequirementDetailScreen extends StatefulWidget {
  final Requirement? requirement;
  final String? requirementId;
  final bool isOwner;

  const RequirementDetailScreen({
    super.key,
    this.requirement,
    this.requirementId,
    this.isOwner = false,
  });

  @override
  State<RequirementDetailScreen> createState() => _RequirementDetailScreenState();
}

class _RequirementDetailScreenState extends State<RequirementDetailScreen> {
  final GlobalKey _shareKey = GlobalKey();
  bool _isProcessing = false;
  Requirement? _localRequirement;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _localRequirement = widget.requirement;
    if (_localRequirement == null && widget.requirementId != null) {
      _fetchRequirement();
    }
  }

  void _fetchRequirement() {
    context.read<RequirementBloc>().add(FetchRequirementByIdEvent(widget.requirementId!));
  }

  Future<void> _handleShare() async {
    if (_isProcessing || _localRequirement == null) return;
    setState(() => _isProcessing = true);
    try {
      await RequirementShareService.instance.shareRequirement(
        key: _shareKey,
        requirement: _localRequirement!,
        shareText: 'Check out this requirement: ${_localRequirement!.subject} on Peers Global Unity!',
      );
    } catch (e) {
      if (mounted) AppSnackBar.show(context, message: 'Error sharing: $e', type: SnackBarType.error);
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _handleSave() async {
    if (_isProcessing || _localRequirement == null) return;
    setState(() => _isProcessing = true);
    try {
      await RequirementShareService.instance.saveRequirementImage(
        key: _shareKey,
        requirement: _localRequirement!,
      );
      if (mounted) AppSnackBar.show(context, message: 'Image saved successfully!', type: SnackBarType.success);
    } catch (e) {
      if (mounted) AppSnackBar.show(context, message: 'Error saving image: $e', type: SnackBarType.error);
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _showShareOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Share Requirement', style: AppTypography.title.bold),
            const SizedBox(height: 24),
            ListTile(
              leading: _buildIconContainer(Iconsax.share, AppColor.primary),
              title: const Text('Share as Image Card'),
              onTap: () { Navigator.pop(context); _handleShare(); },
            ),
            ListTile(
              leading: _buildIconContainer(Iconsax.document_download, AppColor.info),
              title: const Text('Save Image Card to Device'),
              onTap: () { Navigator.pop(context); _handleSave(); },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIconContainer(IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
      child: Icon(icon, color: color),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RequirementBloc, RequirementState>(
      listener: (context, state) {
        if (state is RequirementSuccess) {
          AppSnackBar.show(context, message: state.message, type: SnackBarType.success);
          if (state.message.contains('completed')) Navigator.pop(context);
        } else if (state is RequirementError) {
          if (_localRequirement == null) {
            setState(() => _errorMessage = state.message);
          } else {
            AppSnackBar.show(context, message: state.message, type: SnackBarType.error);
          }
        } else if (state is RequirementDetailLoaded) {
          setState(() {
            _localRequirement = state.requirement;
            _errorMessage = null;
          });
        }
      },
      builder: (context, state) {
        if (_errorMessage != null) {
          return _buildErrorState();
        }

        if (_localRequirement == null) {
          return _buildLoadingState();
        }

        return _buildMainContent(_localRequirement!);
      },
    );
  }

  Widget _buildLoadingState() {
    return Scaffold(
      appBar: SharedAppBar(titleText: 'Loading...'),
      body: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: AppColor.primary),
            SizedBox(height: 16),
            Text('Fetching requirement details...', style: TextStyle(color: AppColor.textSecondary)),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Scaffold(
      appBar: SharedAppBar(titleText: 'Requirement Not Found'),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Iconsax.danger, size: 64, color: AppColor.error),
              const SizedBox(height: 16),
              Text('Oops! Something went wrong', style: AppTypography.title.bold),
              const SizedBox(height: 8),
              Text(_errorMessage!, textAlign: TextAlign.center, style: AppTypography.body),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Go Back'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMainContent(Requirement requirement) {
    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: SharedAppBar(
        titleText: 'Requirement Details',
        actions: [
          IconButton(icon: const Icon(Iconsax.share), onPressed: _showShareOptions),
        ],
      ),
      body: Stack(
        children: [
          // Hidden share card for Image generation
          if (_isProcessing)
            Positioned(
              left: -9999,
              child: RepaintBoundary(
                key: _shareKey,
                child: Padding(
                  padding: const EdgeInsets.all(40.0),
                  child: RequirementShareCard(requirement: requirement),
                ),
              ),
            ),

          SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (requirement.user != null) ...[
                  RequirementUserSection(user: requirement.user!, isOwner: widget.isOwner),
                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 24),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(child: Text(requirement.subject, style: AppTypography.title.bold)),
                    _buildStatusBadge(requirement),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Submitted on ${DateFormat('MMM dd, yyyy').format(DateTime.parse(requirement.submittedAt))}',
                  style: AppTypography.caption,
                ),
                const SizedBox(height: 24),
                _buildInfoChips(requirement),
                const SizedBox(height: 24),
                Text('Description', style: AppTypography.titleSmall.bold),
                const SizedBox(height: 8),
                Text(requirement.description, style: AppTypography.body),
                RequirementAttachments(media: requirement.media),
                const SizedBox(height: 48),
                if (widget.isOwner && requirement.isOpen) _buildCompleteButton(requirement),
              ],
            ),
          ),
          if (_isProcessing)
            Container(
              color: Colors.black.withValues(alpha: 0.3),
              child: const Center(child: CircularProgressIndicator(color: AppColor.primary)),
            ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(Requirement requirement) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: requirement.isOpen ? AppColor.successLight : AppColor.textTertiary.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        requirement.status.toUpperCase(),
        style: AppTypography.labelSmall.semiBold.withColor(requirement.isOpen ? AppColor.success : AppColor.textSecondary),
      ),
    );
  }

  Widget _buildInfoChips(Requirement requirement) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (requirement.category != null)
          RequirementInfoChip(icon: Icons.category, label: requirement.category!, color: AppColor.primary),
        if (requirement.cityName != null)
          RequirementInfoChip(
            icon: Icons.location_on,
            label: '${requirement.cityName}${requirement.regionLabel != null ? ', ${requirement.regionLabel}' : ''}',
            color: AppColor.info,
          ),
      ],
    );
  }

  Widget _buildCompleteButton(Requirement requirement) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: () { context.read<RequirementBloc>().add(CompleteRequirementEvent(requirement.id)); },
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColor.success,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: Text('Mark as Completed', style: AppTypography.button),
      ),
    );
  }
}
