import 'dart:convert';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

// Voice Input Features
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/voice_input/presentation/bloc/voice_input_bloc.dart';
import 'package:unity/features/voice_input/presentation/bloc/voice_input_state.dart';
import 'package:unity/features/voice_input/presentation/bloc/voice_input_event.dart';
import 'package:unity/features/voice_input/presentation/widgets/voice_text_field.dart';
import 'package:unity/features/voice_input/presentation/widgets/recording_overlay.dart';
import 'package:permission_handler/permission_handler.dart';
/// Vyapaar Jagat Story Submission Screen
///
/// Allows entrepreneurs to submit their business journey story
/// for editorial review and potential publication.
class VyapaarJagatStoryScreen extends StatefulWidget {
  const VyapaarJagatStoryScreen({super.key});

  @override
  State<VyapaarJagatStoryScreen> createState() =>
      _VyapaarJagatStoryScreenState();
}

class _VyapaarJagatStoryScreenState extends State<VyapaarJagatStoryScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isSubmitting = false;
  bool _submitted = false;
  String? _submittedMessage;

  // Controllers
  final _fullNameController = TextEditingController();
  final _designationController = TextEditingController();
  final _companyNameController = TextEditingController();
  final _websiteController = TextEditingController();
  final _entrepreneurialJourneyController = TextEditingController();
  final _businessDescriptionController = TextEditingController();
  final _biggestChallengeController = TextEditingController();
  final _biggestAchievementController = TextEditingController();
  final _businessImpactController = TextEditingController();
  final _futureGoalsController = TextEditingController();
  final _adviceController = TextEditingController();
  final _linkedinController = TextEditingController();
  final _facebookController = TextEditingController();
  final _instagramController = TextEditingController();
  final _twitterController = TextEditingController();

  bool _isLoadingStatus = true;
  String? _storyStatus;
  String? _storyLink;

  @override
  void initState() {
    super.initState();
    _fetchStoryStatus();
  }

  Future<void> _fetchStoryStatus() async {
    try {
      final apiService = ApiService();
      final response = await apiService.get(
        ApiEndpoints.storyStatus,
        requiresAuth: true,
      );

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        
        final status = (data['status'] ?? data['data']?['status'])?.toString().toLowerCase();
        final link = data['story_link'] ?? data['data']?['story_link'];

        if (data['success'] == true || status != null) {
          setState(() {
            _storyStatus = status;
            _storyLink = link?.toString();
            _isLoadingStatus = false;
          });
        } else {
          setState(() => _isLoadingStatus = false);
        }
      } else {
        setState(() => _isLoadingStatus = false);
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingStatus = false);
    }
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _designationController.dispose();
    _companyNameController.dispose();
    _websiteController.dispose();
    _entrepreneurialJourneyController.dispose();
    _businessDescriptionController.dispose();
    _biggestChallengeController.dispose();
    _biggestAchievementController.dispose();
    _businessImpactController.dispose();
    _futureGoalsController.dispose();
    _adviceController.dispose();
    _linkedinController.dispose();
    _facebookController.dispose();
    _instagramController.dispose();
    _twitterController.dispose();
    super.dispose();
  }

  // ─── Input Decoration ───────────────────────────────────────────────────────

  InputDecoration _fieldDecoration(String hint, {IconData? prefixIcon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: AppTypography.inputHint.copyWith(fontSize: 13.5),
      isDense: true,
      prefixIcon: prefixIcon != null
          ? Padding(
              padding: const EdgeInsets.only(left: 12, right: 8),
              child: Icon(prefixIcon, color: AppColor.primary, size: 18),
            )
          : null,
      prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
      filled: true,
      fillColor: const Color(0xFFF8FAFF),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE4E9F2)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE4E9F2)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: AppColor.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: AppColor.error, width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: AppColor.error, width: 1.5),
      ),
    );
  }

  // ─── Section Header (left-aligned with accent bar) ───────────────────────

  Widget _buildSectionHeader(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 3.5,
            height: 20,
            decoration: BoxDecoration(
              color: AppColor.primary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Icon(icon, color: AppColor.primary, size: 17),
          const SizedBox(width: 7),
          Text(
            title,
            style: AppTypography.titleSmall.copyWith(
              color: AppColor.secondary,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Section spacing (top padding only) ────────────────────────────────────

  Widget _buildSectionSpacing() {
    return const SizedBox(height: 20);
  }

  // ─── Form Field ──────────────────────────────────────────────────────────

  Widget _buildField(
    String label,
    TextEditingController controller, {
    String? hint,
    bool required = true,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    IconData? prefixIcon,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label, style: AppTypography.inputLabel),
            if (required)
              Text(
                ' *',
                style: AppTypography.inputLabel.copyWith(
                  color: AppColor.error,
                ),
              ),
          ],
        ),
        const SizedBox(height: 5),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          style: AppTypography.input.copyWith(fontSize: 14),
          decoration: _fieldDecoration(
            hint ?? label,
            prefixIcon: prefixIcon,
          ),
          validator: validator ??
              (required
                  ? (v) => v == null || v.trim().isEmpty
                      ? 'Required'
                      : null
                  : null),
        ),
      ],
    );
  }

  // ─── Grouped Card Section ─────────────────────────────────────────────────

  Widget _buildCard({required Widget child}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEEF1F8)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0047AB).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }

  // ─── Field inside card (with bottom spacing) ─────────────────────────────

  Widget _cardField(
    String label,
    TextEditingController controller, {
    String? hint,
    bool required = true,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    IconData? prefixIcon,
    bool isLast = false,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 6 : 12),
      child: _buildField(
        label,
        controller,
        hint: hint,
        required: required,
        maxLines: maxLines,
        keyboardType: keyboardType,
        prefixIcon: prefixIcon,
      ),
    );
  }

  // ─── Submit Logic ─────────────────────────────────────────────────────────

  Future<void> _onSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      final apiService = ApiService();
      final payload = <String, dynamic>{
        'full_name': _fullNameController.text.trim(),
        'designation': _designationController.text.trim(),
        'company_name': _companyNameController.text.trim(),
        'website': _websiteController.text.trim(),
        'entrepreneurial_journey':
            _entrepreneurialJourneyController.text.trim(),
        'business_description': _businessDescriptionController.text.trim(),
        'biggest_challenge': _biggestChallengeController.text.trim(),
        'biggest_achievement': _biggestAchievementController.text.trim(),
        'business_impact': _businessImpactController.text.trim(),
        'future_goals': _futureGoalsController.text.trim(),
        'advice_for_entrepreneurs': _adviceController.text.trim(),
        'linkedin_url': _linkedinController.text.trim(),
        'facebook_url': _facebookController.text.trim(),
        'instagram_url': _instagramController.text.trim(),
        'twitter_url': _twitterController.text.trim(),
        'consent': true,
      };

      final response = await apiService.post(
        ApiEndpoints.storySubmission,
        body: payload,
        requiresAuth: true,
      );

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final message = data['message']?.toString() ??
            'Your story has been submitted successfully. Our editorial team will review it before publishing.';
        setState(() {
          _submitted = true;
          _submittedMessage = message;
        });
      } else {
        AppSnackBar.showError(context, apiService.extractErrorMessage(response));
      }
    } catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(
        context,
        'Failed to submit. Please check your connection and try again.',
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showPermissionDialog(BuildContext context, bool isPermanentlyDenied) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Iconsax.microphone_slash, color: AppColor.error, size: 22),
            const SizedBox(width: 8),
            Text(
              'Microphone Needed',
              style: AppTypography.title.copyWith(color: AppColor.secondary),
            ),
          ],
        ),
        content: Text(
          isPermanentlyDenied
              ? 'Microphone and speech recognition permissions are required to use voice-to-text. Please enable them in your device settings to continue.'
              : 'Microphone and speech recognition permissions are required to use voice-to-text. Please grant them to start speaking.',
          style: AppTypography.bodyMedium.copyWith(color: AppColor.textBody),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.read<VoiceInputBloc>().add(CancelRecordingEvent());
            },
            child: Text(
              'Cancel',
              style: TextStyle(color: AppColor.textSecondary, fontWeight: FontWeight.w600),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              if (isPermanentlyDenied) {
                context.read<VoiceInputBloc>().add(CancelRecordingEvent());
                openAppSettings();
              } else {
                final state = context.read<VoiceInputBloc>().state;
                if (state.activeFieldId != null) {
                  context.read<VoiceInputBloc>().add(
                        StartRecordingEvent(
                          fieldId: state.activeFieldId!,
                          originalText: state.originalText,
                          mode: state.mode,
                        ),
                      );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColor.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: Text(
              isPermanentlyDenied ? 'Open Settings' : 'Grant Permission',
              style: AppTypography.button.copyWith(fontSize: 13, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Success View ─────────────────────────────────────────────────────────

  Widget _buildSuccessView() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: AppColor.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColor.primary.withValues(alpha: 0.18),
                    blurRadius: 28,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Icon(Iconsax.verify, color: AppColor.primary, size: 52),
            )
                .animate()
                .scale(duration: 600.ms, curve: Curves.elasticOut)
                .then()
                .shimmer(duration: 1200.ms),
            const SizedBox(height: 24),
            Text(
              'Story Submitted! 🎉',
              textAlign: TextAlign.center,
              style: AppTypography.headingLarge.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColor.secondary,
              ),
            )
                .animate()
                .fade(duration: 400.ms)
                .slideY(begin: 0.3, end: 0),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                color: AppColor.primaryUltraLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColor.primary.withValues(alpha: 0.18),
                ),
              ),
              child: Text(
                _submittedMessage ??
                    'Your story has been submitted successfully. Our editorial team will review it before publishing.',
                textAlign: TextAlign.center,
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColor.secondary,
                  height: 1.6,
                ),
              ),
            )
                .animate()
                .fade(delay: 200.ms, duration: 400.ms)
                .slideY(begin: 0.3, end: 0),
            const SizedBox(height: 8),
            Text(
              'Powered by Vyapaar Jagat',
              style: AppTypography.captionSmall.copyWith(
                color: AppColor.primary,
                fontWeight: FontWeight.w600,
              ),
            ).animate().fade(delay: 350.ms, duration: 400.ms),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back_rounded, size: 18),
                label: const Text('Go Back'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  textStyle: AppTypography.button,
                ),
              ),
            )
                .animate()
                .fade(delay: 500.ms, duration: 400.ms)
                .scale(begin: const Offset(0.95, 0.95)),
          ],
        ),
      ),
    );
  }

  Widget _buildStoriesList() {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      children: [
        _buildStoryCard(
          status: _storyStatus ?? 'pending',
          link: _storyLink,
        ).animate().fade(duration: 400.ms).slideY(begin: 0.1, end: 0),
      ],
    );
  }

  Widget _buildStoryCard({required String status, String? link}) {
    final isApproved = status.toLowerCase() == 'approved';
    
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEEF1F8)),
        boxShadow: [
          BoxShadow(
            color: AppColor.primary.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColor.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      isApproved ? Iconsax.verify5 : Iconsax.clock5,
                      color: AppColor.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Vyapaar Jagat Story',
                        style: AppTypography.titleSmall.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColor.secondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Submitted by you',
                        style: AppTypography.captionSmall.copyWith(
                          color: AppColor.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isApproved 
                      ? Colors.green.withValues(alpha: 0.1) 
                      : Colors.orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isApproved ? 'Published' : 'Under Review',
                  style: AppTypography.captionSmall.copyWith(
                    color: isApproved ? Colors.green[700] : Colors.orange[800],
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(color: Color(0xFFEEF1F8), height: 1),
          const SizedBox(height: 16),
          if (isApproved && link != null && link.isNotEmpty) ...[
            InkWell(
              onTap: () async {
                final uri = Uri.parse(link);
                if (await canLaunchUrl(uri)) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                } else {
                  if (mounted) {
                    AppSnackBar.showError(context, 'Could not launch link');
                  }
                }
              },
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                child: Row(
                  children: [
                    Icon(Iconsax.link_2, color: AppColor.primary, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'View Published Story',
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColor.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Icon(Icons.arrow_forward_ios_rounded, color: AppColor.primary, size: 14),
                  ],
                ),
              ),
            ),
          ] else ...[
            Text(
              'Your story is currently under review by our editorial team. We will notify you once it has been published.',
              style: AppTypography.bodySmall.copyWith(
                color: AppColor.textSecondary,
                height: 1.5,
              ),
            ),
          ]
        ],
      ),
    );
  }

  // ─── Main Build ───────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppColor.screenGradient),
      child: BlocListener<VoiceInputBloc, VoiceInputState>(
        listenWhen: (previous, current) => previous.status != current.status,
        listener: (context, state) {
          if (state.status == VoiceInputStatus.permissionDenied) {
            _showPermissionDialog(context, state.isPermanentlyDenied);
          } else if (state.status == VoiceInputStatus.failure) {
            AppSnackBar.showError(
              context,
              state.errorMessage ?? 'An error occurred during voice input.',
            );
          }
        },
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: SharedAppBar(
            titleText: 'Vyapaar Jagat Story',
            isTransparent: true,
            useRoundedCorners: false,
          ),
          body: Stack(
            children: [
              _isLoadingStatus
                  ? const Center(child: CircularProgressIndicator())
                  : _storyStatus == 'approved' || _storyStatus == 'pending'
                      ? _buildTabbedView()
                      : _submitted
                          ? _buildSuccessView()
                          : _buildFormBody(),
              const RecordingOverlay(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabbedView() {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: AppColor.primary.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TabBar(
              indicatorColor: AppColor.primary,
              indicatorSize: TabBarIndicatorSize.tab,
              indicatorWeight: 3,
              labelColor: AppColor.primary,
              unselectedLabelColor: AppColor.textSecondary,
              labelStyle: AppTypography.button.copyWith(fontWeight: FontWeight.w700, fontSize: 13.5),
              unselectedLabelStyle: AppTypography.button.copyWith(fontWeight: FontWeight.w500, fontSize: 13.5),
              dividerColor: Colors.transparent,
              tabs: const [
                Tab(text: 'My Story'),
                Tab(text: 'Submit Story'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                _buildStoriesList(),
                _submitted ? _buildSuccessView() : _buildFormBody(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormBody() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header Banner ─────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColor.primary, AppColor.primaryLight],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: AppColor.primary.withValues(alpha: 0.22),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Iconsax.book_1, color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Share Your Story',
                          style: AppTypography.title.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Inspire fellow entrepreneurs by sharing your business journey.',
                          style: AppTypography.bodySmall.copyWith(
                            color: Colors.white.withValues(alpha: 0.88),
                            height: 1.4,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ).animate().fade(duration: 350.ms).slideY(begin: 0.15, end: 0),

            // ── Section 1: Personal Information ───────────────────────────
            _buildSectionSpacing(),

            _buildSectionHeader('About You', Iconsax.user),

            _buildCard(
              child: Column(
                children: [
                  _cardField(
                    'Full Name',
                    _fullNameController,
                    hint: 'e.g. John Doe',
                    prefixIcon: Iconsax.user,
                  ),
                  _cardField(
                    'Designation',
                    _designationController,
                    hint: 'e.g. Founder & CEO',
                    prefixIcon: Iconsax.briefcase,
                  ),
                  _cardField(
                    'Company Name',
                    _companyNameController,
                    hint: 'e.g. Acme Inc',
                    prefixIcon: Iconsax.building,
                  ),
                  _cardField(
                    'Website',
                    _websiteController,
                    hint: 'https://yourcompany.com',
                    required: false,
                    keyboardType: TextInputType.url,
                    prefixIcon: Iconsax.global,
                    isLast: true,
                  ),
                ],
              ),
            ).animate().fade(delay: 60.ms, duration: 300.ms),

            // ── Section 2: Entrepreneurial Journey ────────────────────────
            _buildSectionSpacing(),

            _buildSectionHeader('Entrepreneurial Journey', Iconsax.routing),

            _buildCard(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: VoiceTextField(
                      label: 'Entrepreneurial Journey',
                      controller: _entrepreneurialJourneyController,
                      fieldId: 'entrepreneur',
                      hint: 'How did you start? What inspired you?',
                      maxLines: 4,
                      mode: VoiceInputMode.chatGPT,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: VoiceTextField(
                      label: 'Business Description',
                      controller: _businessDescriptionController,
                      fieldId: 'business_desc',
                      hint: 'What does your business do?',
                      maxLines: 3,
                      mode: VoiceInputMode.chatGPT,
                    ),
                  ),
                ],
              ),
            ).animate().fade(delay: 90.ms, duration: 300.ms),

            // ── Section 3: Challenges & Achievements ──────────────────────
            _buildSectionSpacing(),

            _buildSectionHeader('Challenges & Achievements', Iconsax.medal),

            _buildCard(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: VoiceTextField(
                      label: 'Biggest Challenge',
                      controller: _biggestChallengeController,
                      fieldId: 'challenge',
                      hint: 'What was the hardest obstacle you faced?',
                      maxLines: 3,
                      mode: VoiceInputMode.chatGPT,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: VoiceTextField(
                      label: 'Biggest Achievement',
                      controller: _biggestAchievementController,
                      fieldId: 'achievement',
                      hint: 'What are you most proud of?',
                      maxLines: 3,
                      mode: VoiceInputMode.chatGPT,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: VoiceTextField(
                      label: 'Business Impact',
                      controller: _businessImpactController,
                      fieldId: 'impact',
                      hint: 'How has your business changed lives or communities?',
                      maxLines: 3,
                      mode: VoiceInputMode.chatGPT,
                    ),
                  ),
                ],
              ),
            ).animate().fade(delay: 120.ms, duration: 300.ms),

            // ── Section 4: Vision & Advice ────────────────────────────────
            _buildSectionSpacing(),

            _buildSectionHeader('Vision & Advice', Iconsax.lamp_on),

            _buildCard(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: VoiceTextField(
                      label: 'Future Goals',
                      controller: _futureGoalsController,
                      fieldId: 'goals',
                      hint: 'Where do you see your business in 3–5 years?',
                      maxLines: 3,
                      mode: VoiceInputMode.chatGPT,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: VoiceTextField(
                      label: 'Advice for Entrepreneurs',
                      controller: _adviceController,
                      fieldId: 'advice',
                      hint: 'What wisdom would you share with aspiring entrepreneurs?',
                      maxLines: 3,
                      mode: VoiceInputMode.chatGPT,
                    ),
                  ),
                ],
              ),
            ).animate().fade(delay: 150.ms, duration: 300.ms),

            // ── Section 5: Social Links ───────────────────────────────────
            _buildSectionSpacing(),

            _buildSectionHeader('Social Media', Iconsax.share),

            _buildCard(
              child: Column(
                children: [
                  _cardField(
                    'LinkedIn',
                    _linkedinController,
                    hint: 'https://linkedin.com/in/yourprofile',
                    required: false,
                    keyboardType: TextInputType.url,
                    prefixIcon: Iconsax.link,
                  ),
                  _cardField(
                    'Facebook',
                    _facebookController,
                    hint: 'https://facebook.com/yourpage',
                    required: false,
                    keyboardType: TextInputType.url,
                    prefixIcon: Iconsax.link,
                  ),
                  _cardField(
                    'Instagram',
                    _instagramController,
                    hint: 'https://instagram.com/yourhandle',
                    required: false,
                    keyboardType: TextInputType.url,
                    prefixIcon: Iconsax.link,
                  ),
                  _cardField(
                    'Twitter / X',
                    _twitterController,
                    hint: 'https://x.com/yourhandle',
                    required: false,
                    keyboardType: TextInputType.url,
                    prefixIcon: Iconsax.link,
                    isLast: true,
                  ),
                ],
              ),
            ).animate().fade(delay: 180.ms, duration: 300.ms),

            // ── Consent ───────────────────────────────────────────────────
            const SizedBox(height: 14),

            RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                style: AppTypography.captionSmall.copyWith(
                  color: AppColor.textTertiary,
                  fontSize: 12,
                  height: 1.5,
                ),
                children: [
                  TextSpan(
                    text: 'By continuing, ',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColor.textSecondary,
                    ),
                  ),
                  TextSpan(
                    text:
                        'I consent to sharing this information with Vyapaar Jagat for publication. All details are accurate and I authorize the editorial team to publish my story.',
                  ),
                ],
              ),
            ).animate().fade(delay: 210.ms, duration: 300.ms),

            // ── Submit Button ─────────────────────────────────────────────
            const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _onSubmit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.primary,
                  disabledBackgroundColor:
                      AppColor.primary.withValues(alpha: 0.55),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: _isSubmitting ? 0 : 3,
                  shadowColor: AppColor.primary.withValues(alpha: 0.35),
                ),
                child: _isSubmitting
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text('Submitting...', style: AppTypography.button),
                        ],
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Iconsax.send_1, size: 17),
                          const SizedBox(width: 8),
                          Text('Submit My Story', style: AppTypography.button),
                        ],
                      ),
              ),
            ).animate().fade(delay: 240.ms, duration: 300.ms),

            const SizedBox(height: 10),
            Center(
              child: Text(
                'Stories are reviewed by the editorial team before publishing.',
                textAlign: TextAlign.center,
                style: AppTypography.captionSmall.copyWith(
                  color: AppColor.textTertiary,
                  fontSize: 11.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
