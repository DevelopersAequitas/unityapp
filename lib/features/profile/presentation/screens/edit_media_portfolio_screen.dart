import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../../core/widgets/default_cover.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/screens/media_preview_screen.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/utils/app_image_picker_helper.dart';
import '../../../../core/widgets/video_source_picker_sheet.dart';
import '../../../home/domain/entities/timeline_media_entity.dart';
import '../../domain/entities/profile_entity.dart';
import '../bloc/profile_bloc.dart';
import '../bloc/profile_edit_bloc.dart';
import '../bloc/profile_edit_event.dart';
import '../bloc/profile_edit_state.dart';
import '../bloc/profile_event.dart';
import '../widgets/intro_video_player_dialog.dart';
import '../widgets/profile_cover_picker.dart';

class EditMediaPortfolioScreen extends StatefulWidget {
  final ProfileEntity profile;
  final bool openUploadShortOnLoad;

  const EditMediaPortfolioScreen({
    super.key,
    required this.profile,
    this.openUploadShortOnLoad = false,
  });

  @override
  State<EditMediaPortfolioScreen> createState() => _EditMediaPortfolioScreenState();
}

class _EditMediaPortfolioScreenState extends State<EditMediaPortfolioScreen> {
  late ProfileEntity _currentProfile;
  late final ProfileEditBloc _profileEditBloc;

  @override
  void initState() {
    super.initState();
    _currentProfile = widget.profile;
    _profileEditBloc = context.read<ProfileEditBloc>();
    if (widget.openUploadShortOnLoad) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _pickAndUploadVideo();
      });
    }
  }

  @override
  void dispose() {
    _profileEditBloc.add(const ProfileEditResetRequested());
    super.dispose();
  }

  Future<void> _pickAndUploadPhoto({required bool isCover}) async {
    try {
      final File? croppedFile;
      if (isCover) {
        croppedFile = await pickProfileCover(context);
      } else {
        final picked = await AppImagePickerHelper.pickProfilePhoto(context);
        croppedFile = picked == null ? null : File(picked.path);
      }

      if (croppedFile != null && mounted) {
        context.read<ProfileEditBloc>().add(
              ProfileUploadPhotoRequested(
                file: croppedFile,
                isCover: isCover,
              ),
            );
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, 'Failed to process image: $e');
      }
    }
  }

  Future<void> _pickAndUploadVideo() async {
    try {
      final pickedFile = await VideoSourcePickerSheet.show(
        context,
        maxDurationSeconds: 60,
      );
      if (pickedFile != null && mounted) {
        context.read<ProfileEditBloc>().add(
              ProfileUploadVideoRequested(file: File(pickedFile.path)),
            );
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, 'Failed to process video: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.lightScaffoldBg,
      appBar: AppBar(
        title: Text(
          'Media & Portfolio',
          style: AppTypography.titleMedium.copyWith(fontWeight: FontWeight.w500, color: AppColor.lightTextPrimary),
        ),
        centerTitle: false,
        backgroundColor: AppColor.lightSurface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: AppColor.lightTextPrimary),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: BlocConsumer<ProfileEditBloc, ProfileEditState>(
        listenWhen: (previous, current) =>
            previous.status != current.status &&
            (current.status == ProfileEditStatus.uploaded ||
                current.status == ProfileEditStatus.failure),
        listener: (context, state) {
          if (state.status == ProfileEditStatus.uploaded) {
            if (state.updatedProfile != null) {
              setState(() {
                _currentProfile = state.updatedProfile!;
              });
            }
            AppSnackBar.showSuccess(
              context,
              state.successMessage ?? 'Media updated successfully!',
            );
            // Trigger refresh in ProfileBloc so all profile listeners update immediately
            context.read<ProfileBloc>().add(const ProfileFetchRequested(forceRefresh: true));
          } else if (state.status == ProfileEditStatus.failure && state.errorMessage != null) {
            AppSnackBar.showWarning(
              context,
              state.errorMessage!,
              duration: const Duration(seconds: 5),
            );
          }
        },
        builder: (context, state) {
          final isUploading = state.status == ProfileEditStatus.uploading;
          final currentProfile = state.updatedProfile ?? _currentProfile;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isUploading) ...[
                  _buildUploadProgress(state),
                  const SizedBox(height: 12),
                ],
                _buildMediaSection(
                  title: 'Profile Photo',
                  subtitle: 'Recommended size: 400x400px (1:1 Square)',
                  imageUrl: currentProfile.profilePhotoUrl,
                  isAvatar: true,
                  onUpload: () => _pickAndUploadPhoto(isCover: false),
                ),
                const SizedBox(height: 12),
                _buildMediaSection(
                  title: 'Cover Banner Photo',
                  subtitle: 'Recommended size: 1200x400px (3:1 banner)',
                  imageUrl: currentProfile.coverPhotoUrl,
                  isAvatar: false,
                  onUpload: () => _pickAndUploadPhoto(isCover: true),
                ),
                const SizedBox(height: 12),
                _buildVideoSection(
                  title: 'Upload Your Short',
                  subtitle: 'Record or upload your short video (Max 60 seconds)',
                  videoUrl: currentProfile.profileVideoUrl,
                  onUpload: _pickAndUploadVideo,
                ),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildUploadProgress(ProfileEditState state) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColor.lightSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColor.primaryBlue.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColor.primaryBlue),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  (state.uploadType ?? 'Processing media...').endsWith('...')
                      ? '${state.uploadType ?? "Processing media..."} Please wait'
                      : '${state.uploadType ?? "Processing media"}... Please wait',
                  style: AppTypography.bodySmall.copyWith(
                    fontWeight: FontWeight.w500,
                    color: AppColor.lightTextPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: state.uploadProgress > 0 ? state.uploadProgress : null,
              backgroundColor: AppColor.lightSurfaceSubtle,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColor.primaryBlue),
              minHeight: 4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMediaSection({
    required String title,
    required String subtitle,
    required String? imageUrl,
    required bool isAvatar,
    required VoidCallback onUpload,
  }) {
    final hasImage = imageUrl != null && imageUrl.trim().isNotEmpty;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColor.lightSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColor.lightBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTypography.titleMedium.copyWith(fontWeight: FontWeight.w500, fontSize: 13, color: AppColor.lightTextPrimary)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: AppTypography.bodySmall.copyWith(fontSize: 10.5, color: AppColor.lightTextTertiary)),
                  ],
                ),
              ),
              GestureDetector(
                onTap: onUpload,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    gradient: AppColor.brandGradient,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: AppColor.primaryPink.withValues(alpha: 0.25),
                        blurRadius: 4,
                        offset: const Offset(0, 1.5),
                      ),
                    ],
                  ),
                  child: Text(
                    hasImage ? 'Change' : 'Upload',
                    style: AppTypography.labelSmall.copyWith(fontSize: 11, fontWeight: FontWeight.w500, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (hasImage)
            GestureDetector(
              onTap: () {
                MediaPreviewScreen.show(
                  context,
                  media: TimelineMediaEntity(
                    url: imageUrl,
                  ),
                );
              },
              child: isAvatar
                  ? Center(
                      child: Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          CircleAvatar(
                            radius: 38,
                            backgroundColor: AppColor.lightSurfaceSubtle,
                            child: CircleAvatar(
                              radius: 36,
                              key: ValueKey(imageUrl),
                              backgroundImage: CachedNetworkImageProvider(imageUrl),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: AppColor.primaryBlue,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.fullscreen_rounded, size: 14, color: Colors.white),
                          ),
                        ],
                      ),
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          SizedBox(
                            height: 110,
                            width: double.infinity,
                            child: CachedNetworkImage(
                              key: ValueKey(imageUrl),
                              imageUrl: imageUrl,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Container(
                            margin: const EdgeInsets.all(6),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.fullscreen_rounded, size: 13, color: Colors.white),
                                SizedBox(width: 4),
                                Text(
                                  'Preview',
                                  style: TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
            )
          else
            Container(
              height: isAvatar ? 72 : 90,
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColor.lightSurfaceSubtle,
                borderRadius: BorderRadius.circular(8),
              ),
              clipBehavior: Clip.antiAlias,
              child: isAvatar
                  ? const Center(child: Icon(Icons.account_circle_outlined,
                      size: 28, color: AppColor.lightTextTertiary))
                  : const DefaultCover(
                      CoverCategory.profile,
                      fallback: Center(child: Icon(Icons.image_outlined,
                          size: 28, color: AppColor.lightTextTertiary)),
                    ),
            ),
        ],
      ),
    );
  }

  Widget _buildVideoSection({
    required String title,
    required String subtitle,
    required String? videoUrl,
    required VoidCallback onUpload,
  }) {
    final hasVideo = videoUrl != null && videoUrl.isNotEmpty;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColor.lightSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColor.lightBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTypography.titleMedium.copyWith(fontWeight: FontWeight.w500, fontSize: 13, color: AppColor.lightTextPrimary)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: AppTypography.bodySmall.copyWith(fontSize: 10.5, color: AppColor.lightTextTertiary)),
                  ],
                ),
              ),
              GestureDetector(
                onTap: onUpload,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    gradient: AppColor.brandGradient,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: AppColor.primaryPink.withValues(alpha: 0.25),
                        blurRadius: 4,
                        offset: const Offset(0, 1.5),
                      ),
                    ],
                  ),
                  child: Text(
                    hasVideo ? 'Change' : 'Upload',
                    style: AppTypography.labelSmall.copyWith(fontSize: 11, fontWeight: FontWeight.w500, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: hasVideo
                ? () {
                    IntroVideoPlayerDialog.show(
                      context,
                      videoUrl: videoUrl,
                      title: 'Profile Short',
                    );
                  }
                : null,
            child: Container(
              height: 90,
              width: double.infinity,
              decoration: BoxDecoration(
                color: hasVideo ? const Color(0xFF0F172A) : AppColor.lightSurfaceSubtle,
                borderRadius: BorderRadius.circular(8),
                border: hasVideo ? Border.all(color: AppColor.primaryBlue.withValues(alpha: 0.3)) : null,
              ),
              child: Center(
                child: hasVideo
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: const BoxDecoration(
                                  gradient: AppColor.brandGradient,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 20),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Short Video Attached',
                                style: AppTypography.bodySmall.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tap to play preview',
                            style: AppTypography.bodySmall.copyWith(
                              fontSize: 10.5,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.videocam_outlined, size: 24, color: AppColor.lightTextTertiary),
                          const SizedBox(height: 2),
                          Text(
                            'No short video attached',
                            style: AppTypography.bodySmall.copyWith(
                              fontSize: 11,
                              color: AppColor.lightTextTertiary,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
