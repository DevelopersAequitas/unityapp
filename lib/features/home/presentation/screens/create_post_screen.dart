import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/services/activity_limits_service.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/paywall_gate_helper.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/offline_prompt_dialog.dart';
import '../../../peers/domain/entities/peer_entity.dart';
import '../../../peers/domain/usecases/get_all_peers_usecase.dart';
import '../../../profile/presentation/bloc/profile_bloc.dart';
import '../../../profile/presentation/bloc/profile_posts_bloc.dart';
import '../../../profile/presentation/bloc/profile_posts_event.dart';
import '../../../share_target/domain/entities/shared_item_entity.dart';
import '../../domain/entities/timeline_item_entity.dart';
import '../../domain/usecases/create_post_usecase.dart';
import '../bloc/home_bloc.dart';
import '../bloc/home_event.dart';
import '../widgets/create_post/create_post_bottom_bar.dart';
import '../widgets/create_post/create_post_media_preview.dart';
import '../widgets/create_post/create_post_options_sheet.dart';
import '../widgets/create_post/create_post_user_header.dart';

class CreatePostScreen extends StatefulWidget {
  /// When non-null, the screen opens in edit mode.
  final TimelineItemEntity? editPost;

  /// Shared from another app, to start the post with.
  final SharedItemEntity? shared;

  const CreatePostScreen({super.key, this.editPost, this.shared});

  static int _tempFileSequence = 0;

  /// Bakes any EXIF orientation into the pixel buffer, applies [quarterTurns]
  /// clockwise 90° rotation, caps the longest edge at 1920px, strips EXIF
  /// metadata, and writes a compressed JPEG ready for upload.
  @visibleForTesting
  static Future<File> prepareImageForUpload(
    File file,
    int quarterTurns, {
    Directory? outputDirectory,
  }) async {
    final turns = ((quarterTurns % 4) + 4) % 4;
    final bytes = await file.readAsBytes();
    Uint8List? jpgBytes;

    try {
      jpgBytes = await _renderOrientedJpegViaImagePackage(bytes, turns);
    } catch (e) {
      debugPrint(
        'Image package orientation/rotation failed, using UI fallback: $e',
      );
    }

    if (jpgBytes == null) {
      try {
        jpgBytes = await _renderOrientedJpegViaUi(bytes, turns);
      } catch (e) {
        debugPrint('UI image orientation/rotation fallback failed: $e');
      }
    }

    if (jpgBytes == null) {
      if (turns == 0) return file;
      throw StateError('Failed to process rotated image for upload.');
    }

    final tempDir = outputDirectory ?? await getTemporaryDirectory();
    final outFile = File(
      '${tempDir.path}${Platform.pathSeparator}post_image_${DateTime.now().microsecondsSinceEpoch}_${_tempFileSequence++}.jpg',
    );
    await outFile.writeAsBytes(jpgBytes, flush: true);
    return outFile;
  }

  static Future<Uint8List> _renderOrientedJpegViaUi(
    Uint8List bytes,
    int turns,
  ) async {
    ui.Codec? codec;
    ui.Image? image;
    ui.Picture? picture;
    ui.Image? renderedImage;

    try {
      codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      image = frame.image;

      if (image.width <= 0 || image.height <= 0) {
        throw StateError(
          'Invalid image dimensions: ${image.width}x${image.height}',
        );
      }

      final isSwapped = turns == 1 || turns == 3;
      final rotatedWidth = isSwapped ? image.height : image.width;
      final rotatedHeight = isSwapped ? image.width : image.height;

      const maxDimension = 1920;
      final largestDim = rotatedWidth > rotatedHeight
          ? rotatedWidth
          : rotatedHeight;
      final double scale = largestDim > maxDimension
          ? maxDimension / largestDim
          : 1.0;
      final targetWidth = (rotatedWidth * scale).round().clamp(1, maxDimension);
      final targetHeight = (rotatedHeight * scale).round().clamp(
        1,
        maxDimension,
      );

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);

      canvas.translate(targetWidth / 2.0, targetHeight / 2.0);
      if (turns != 0) {
        canvas.rotate((turns * 90) * 3.141592653589793 / 180.0);
      }
      if (scale != 1.0) {
        canvas.scale(scale, scale);
      }
      canvas.drawImage(
        image,
        Offset(-image.width / 2.0, -image.height / 2.0),
        Paint()..filterQuality = FilterQuality.medium,
      );

      picture = recorder.endRecording();
      renderedImage = await picture.toImage(targetWidth, targetHeight);
      final byteData = await renderedImage.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      if (byteData == null) {
        throw StateError(
          'Failed to extract raw RGBA bytes from rendered image',
        );
      }

      final rawRgba = byteData.buffer.asUint8List(
        byteData.offsetInBytes,
        byteData.lengthInBytes,
      );

      return await Isolate.run(() {
        final imgImage = img.Image.fromBytes(
          width: targetWidth,
          height: targetHeight,
          bytes: rawRgba.buffer,
          bytesOffset: rawRgba.offsetInBytes,
          numChannels: 4,
          order: img.ChannelOrder.rgba,
        );
        return Uint8List.fromList(img.encodeJpg(imgImage, quality: 88));
      });
    } finally {
      renderedImage?.dispose();
      picture?.dispose();
      image?.dispose();
      codec?.dispose();
    }
  }

  static Future<Uint8List?> _renderOrientedJpegViaImagePackage(
    Uint8List bytes,
    int turns,
  ) {
    return Isolate.run(() {
      final decoded = img.decodeImage(bytes);
      if (decoded == null) return null;

      var processed = img.bakeOrientation(decoded);
      if (turns != 0) {
        processed = img.copyRotate(processed, angle: turns * 90);
      }

      const maxDimension = 1920;
      if (processed.width > maxDimension || processed.height > maxDimension) {
        if (processed.width >= processed.height) {
          processed = img.copyResize(
            processed,
            width: maxDimension,
            interpolation: img.Interpolation.average,
          );
        } else {
          processed = img.copyResize(
            processed,
            height: maxDimension,
            interpolation: img.Interpolation.average,
          );
        }
      }

      processed.exif.clear();
      return Uint8List.fromList(img.encodeJpg(processed, quality: 88));
    });
  }

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final TextEditingController _contentController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  File? _selectedMediaFile;
  String _selectedMediaType = 'image';
  int _imageRotationQuarterTurns = 0;
  VideoPlayerController? _videoPlayerController;
  Duration? _videoDuration;

  bool _isSubmitting = false;
  DateTime? _lastSubmitTime;
  double _uploadProgress = 0.0;
  String _statusText = '';

  // Mention Autocomplete State
  Timer? _debounceTimer;
  List<PeerEntity> _mentionSuggestions = [];
  bool _isSearchingMentions = false;
  int _mentionQueryStartIndex = -1;
  final Map<String, PeerEntity> _selectedMentions = {};

  @override
  void initState() {
    super.initState();
    // Pre-fill text when in edit mode
    if (widget.editPost != null) {
      _contentController.text = widget.editPost!.contentText;
    } else {
      ActivityLimitsService.instance.guardForm(this, 'post.create');
    }
    _contentController.addListener(_handleTextChanged);
    _useShared();
  }

  void _useShared() {
    final shared = widget.shared;
    if (shared == null) return;
    _contentController.text = shared.text;
    final path = shared.path;
    if (path == null) return;
    if (shared.kind == SharedItemKind.video) {
      _processSelectedVideo(
        File(path),
        maxAllowedSeconds: 120,
        isRecorded: false,
      );
    } else if (shared.kind == SharedItemKind.image) {
      _selectedMediaFile = File(path);
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _contentController.removeListener(_handleTextChanged);
    _contentController.dispose();
    _focusNode.dispose();
    _videoPlayerController?.dispose();
    super.dispose();
  }

  void _handleTextChanged() {
    final text = _contentController.text;
    final selection = _contentController.selection;
    if (selection.baseOffset <= 0) {
      _clearMentionSuggestions();
      return;
    }

    final textBeforeCursor = text.substring(0, selection.baseOffset);
    final lastAtIndex = textBeforeCursor.lastIndexOf('@');
    if (lastAtIndex == -1) {
      _clearMentionSuggestions();
      return;
    }

    final query = textBeforeCursor.substring(lastAtIndex + 1);
    // If there's a space or newline between @ and cursor, it's not an active mention query
    if (query.contains(' ') || query.contains('\n')) {
      _clearMentionSuggestions();
      return;
    }

    // Check if user has written at least 3 characters after @
    if (query.length >= 3) {
      _triggerMentionSearch(query, lastAtIndex);
    } else {
      _clearMentionSuggestions();
    }
  }

  void _clearMentionSuggestions() {
    if (_mentionSuggestions.isNotEmpty || _isSearchingMentions) {
      setState(() {
        _mentionSuggestions = [];
        _isSearchingMentions = false;
        _mentionQueryStartIndex = -1;
      });
    }
  }

  void _triggerMentionSearch(String query, int startIndex) {
    _debounceTimer?.cancel();
    _mentionQueryStartIndex = startIndex;
    setState(() => _isSearchingMentions = true);

    _debounceTimer = Timer(const Duration(milliseconds: 250), () async {
      try {
        final peers = await context.read<GetAllPeersUseCase>()(
          search: query,
          page: 1,
          limit: 8,
        );
        if (mounted) {
          setState(() {
            _mentionSuggestions = peers;
            _isSearchingMentions = false;
          });
        }
      } catch (_) {
        if (mounted) {
          setState(() {
            _mentionSuggestions = [];
            _isSearchingMentions = false;
          });
        }
      }
    });
  }

  void _selectMentionPeer(PeerEntity peer) {
    final text = _contentController.text;
    final selection = _contentController.selection;
    final startIndex = _mentionQueryStartIndex;
    if (startIndex < 0 || startIndex >= text.length) return;

    final cursor = selection.baseOffset > startIndex
        ? selection.baseOffset
        : text.length;
    final beforeMention = text.substring(0, startIndex);
    final afterMention = text.substring(cursor);

    // Clean user-friendly mention format in UI: DisplayName without @ sign
    final mentionText = '${peer.displayName} ';
    final newText = '$beforeMention$mentionText$afterMention';
    final newCursorPos = beforeMention.length + mentionText.length;

    _selectedMentions[peer.id] = peer;

    _contentController.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: newCursorPos),
    );

    setState(() {
      _mentionSuggestions = [];
      _isSearchingMentions = false;
      _mentionQueryStartIndex = -1;
    });
  }

  Future<void> _pickImage(ImageSource source) async {
    if (_isSubmitting) return;
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 2400,
        maxHeight: 2400,
      );
      if (picked == null) return;

      final pickedFile = File(picked.path);
      await FileImage(pickedFile).evict();

      if (mounted) {
        _cleanupVideoController();
        setState(() {
          _selectedMediaFile = pickedFile;
          _selectedMediaType = 'image';
          _imageRotationQuarterTurns = 0;
        });
      }
    } catch (e) {
      if (mounted) AppSnackBar.showError(context, 'Failed to select image: $e');
    }
  }

  void _rotateSelectedImage() {
    if (_selectedMediaFile == null || _selectedMediaType != 'image') return;
    setState(() {
      _imageRotationQuarterTurns = (_imageRotationQuarterTurns + 1) % 4;
    });
  }

  void _rotateSelectedImageLeft() {
    if (_selectedMediaFile == null || _selectedMediaType != 'image') return;
    setState(() {
      _imageRotationQuarterTurns = (_imageRotationQuarterTurns + 3) % 4;
    });
  }

  Future<File> _prepareImageForUpload(File file, int quarterTurns) {
    return CreatePostScreen.prepareImageForUpload(file, quarterTurns);
  }

  Future<void> _recordVideo() async {
    if (_isSubmitting) return;
    try {
      final picker = ImagePicker();
      final picked = await picker.pickVideo(
        source: ImageSource.camera,
        maxDuration: const Duration(minutes: 1),
      );
      if (picked == null) return;
      await _processSelectedVideo(
        File(picked.path),
        maxAllowedSeconds: 60,
        isRecorded: true,
      );
    } catch (e) {
      if (mounted) AppSnackBar.showError(context, 'Failed to record video: $e');
    }
  }

  Future<void> _pickVideoFromGallery() async {
    if (_isSubmitting) return;
    try {
      final picker = ImagePicker();
      final picked = await picker.pickVideo(source: ImageSource.gallery);
      if (picked == null) return;
      await _processSelectedVideo(
        File(picked.path),
        maxAllowedSeconds: 120,
        isRecorded: false,
      );
    } catch (e) {
      if (mounted) AppSnackBar.showError(context, 'Failed to select video: $e');
    }
  }

  Future<void> _processSelectedVideo(
    File videoFile, {
    required int maxAllowedSeconds,
    required bool isRecorded,
  }) async {
    Duration? duration;
    VideoPlayerController? tempController;
    try {
      tempController = VideoPlayerController.file(videoFile);
      await tempController.initialize();
      duration = tempController.value.duration;
    } catch (_) {}

    if (duration != null && duration.inSeconds > (maxAllowedSeconds + 1)) {
      await tempController?.dispose();
      if (mounted) {
        final limitStr = isRecorded ? '1-minute' : '2-minute';
        AppSnackBar.showInfo(
          context,
          'Video exceeds the $limitStr limit (${duration.inMinutes}m ${duration.inSeconds % 60}s). Please select a shorter video.',
        );
      }
      return;
    }

    _cleanupVideoController();
    if (tempController != null && tempController.value.isInitialized) {
      _videoPlayerController = tempController;
      _videoPlayerController!.setLooping(true);
    }

    if (mounted) {
      setState(() {
        _selectedMediaFile = videoFile;
        _selectedMediaType = 'video';
        _videoDuration = duration;
      });
    }
  }

  void _cleanupVideoController() {
    _videoPlayerController?.dispose();
    _videoPlayerController = null;
    _videoDuration = null;
  }

  void _removeSelectedMedia() {
    _cleanupVideoController();
    setState(() {
      _selectedMediaFile = null;
      _imageRotationQuarterTurns = 0;
    });
  }

  Future<void> _handleSubmit() async {
    if (_isSubmitting) return;
    final now = DateTime.now();
    if (_lastSubmitTime != null &&
        now.difference(_lastSubmitTime!) < const Duration(milliseconds: 1500)) {
      return;
    }
    _lastSubmitTime = now;

    final text = _contentController.text.trim();
    final hasMedia = _selectedMediaFile != null;

    // ── EDIT MODE ──────────────────────────────────────────────────────────
    if (widget.editPost != null) {
      if (text.isEmpty) {
        AppSnackBar.showInfo(context, 'Post text cannot be empty.');
        return;
      }
      if (!OfflineGuard.check(context, actionName: 'edit posts')) return;

      setState(() {
        _isSubmitting = true;
        _statusText = 'Updating post...';
      });

      try {
        final postId = widget.editPost!.id;
        try {
          context.read<HomeBloc>().add(
            HomePostEdited(postId: postId, contentText: text),
          );
        } catch (_) {}
        try {
          context.read<ProfilePostsBloc>().add(
            ProfilePostEdited(postId: postId, contentText: text),
          );
        } catch (_) {}

        if (mounted) {
          AppSnackBar.showSuccess(context, 'Post updated successfully!');
          Navigator.of(context).pop(true);
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isSubmitting = false);
          AppSnackBar.showError(context, 'Failed to update post: $e');
        }
      }
      return;
    }

    // ── CREATE MODE ────────────────────────────────────────────────────────
    if (text.isEmpty && !hasMedia) {
      AppSnackBar.showInfo(
        context,
        'Please write a description or attach media to post.',
      );
      return;
    }

    if (!PaywallGateHelper.checkPro(
      context,
      message: 'Upgrade to Pro to create and publish posts.',
    )) {
      return;
    }

    if (!OfflineGuard.check(context, actionName: 'publish posts')) {
      return;
    }

    setState(() {
      _isSubmitting = true;
      _uploadProgress = 0.0;
      _statusText = hasMedia ? 'Uploading media...' : 'Publishing post...';
    });

    // True once the post itself is on its way: after that a lost reply does not
    // mean the post was not saved.
    var publishRequestSent = false;

    try {
      final createPostUseCase = context.read<CreatePostUseCase>();
      final List<Map<String, String>> mediaList = [];

      if (hasMedia) {
        File fileToUpload = _selectedMediaFile!;
        if (_selectedMediaType == 'image') {
          if (mounted) setState(() => _statusText = 'Preparing image...');
          fileToUpload = await _prepareImageForUpload(
            fileToUpload,
            _imageRotationQuarterTurns,
          );
        }
        final fileId = await createPostUseCase.uploadFile(
          fileToUpload,
          onProgress: (progress) {
            if (mounted) {
              setState(() {
                _uploadProgress = progress;
                _statusText =
                    'Uploading media (${(progress * 100).toInt()}%)...';
              });
            }
          },
        );
        mediaList.add({'id': fileId, 'type': _selectedMediaType});
        if (mounted) setState(() => _statusText = 'Publishing post...');
      }

      String postText = text;
      final List<Map<String, dynamic>> mentionsPayload = [];
      for (final peer in _selectedMentions.values) {
        final mentionName = peer.displayName.trim();
        if (postText.toLowerCase().contains('@${mentionName.toLowerCase()}') ||
            postText.toLowerCase().contains(mentionName.toLowerCase())) {
          // Clean @ sign from description for mentioned names
          postText = postText.replaceAll('@$mentionName', mentionName);
          mentionsPayload.add({
            'id': peer.id,
            'name': mentionName,
            if (peer.profilePhotoUrl != null &&
                peer.profilePhotoUrl!.isNotEmpty)
              'profile_photo_url': peer.profilePhotoUrl,
          });
        }
      }

      publishRequestSent = true;
      await createPostUseCase(
        contentText: postText.isEmpty ? '\u200B' : postText,
        visibility: 'public',
        media: mediaList,
        mentions: mentionsPayload,
      );

      if (mounted) {
        AppSnackBar.showSuccess(context, 'Post published successfully!');
        _refreshFeeds();
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      // No reply or a server error after the post was sent: it may be saved.
      final status = e is ApiException ? e.statusCode : null;
      final outcomeUnknown =
          publishRequestSent &&
          e is ApiException &&
          (status == null || status >= 500);
      if (outcomeUnknown) {
        _refreshFeeds();
        AppSnackBar.showWarning(
          context,
          'Your post may already be published. Please check your feed before posting again.',
        );
      } else {
        AppSnackBar.showError(context, 'Failed to create post: $e');
      }
    }
  }

  void _refreshFeeds() {
    try {
      context.read<HomeBloc>().add(const HomeFeedRefreshRequested());
    } catch (_) {}
    try {
      context.read<ProfilePostsBloc>().add(
        const ProfilePostsRefreshRequested(),
      );
    } catch (_) {}
  }

  Widget _buildMentionSuggestionsList(
    bool isDark,
    Color surfaceColor,
    Color primaryTextColor,
  ) {
    if (_mentionSuggestions.isEmpty && !_isSearchingMentions) {
      return const SizedBox.shrink();
    }

    final borderColor = isDark ? AppColor.darkBorder : AppColor.lightBorder;
    final secondaryTextColor = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;

    return Container(
      constraints: const BoxConstraints(maxHeight: 220),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? AppColor.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
            child: Row(
              children: [
                const Icon(
                  Icons.alternate_email_rounded,
                  size: 14,
                  color: AppColor.primaryBlue,
                ),
                const SizedBox(width: 6),
                Text(
                  'Matching Peers',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: secondaryTextColor,
                    letterSpacing: 0.2,
                  ),
                ),
                const Spacer(),
                if (_isSearchingMentions)
                  const SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.8,
                      valueColor: AlwaysStoppedAnimation(AppColor.primaryBlue),
                    ),
                  ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 0.6, color: borderColor),
          if (_mentionSuggestions.isEmpty && _isSearchingMentions)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: Text(
                  'Searching peers...',
                  style: TextStyle(fontSize: 11.5, color: secondaryTextColor),
                ),
              ),
            )
          else if (_mentionSuggestions.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: Text(
                  'No matching peers found',
                  style: TextStyle(fontSize: 11.5, color: secondaryTextColor),
                ),
              ),
            )
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                itemCount: _mentionSuggestions.length,
                separatorBuilder: (context, index) => Divider(
                  height: 1,
                  thickness: 0.5,
                  color: borderColor.withValues(alpha: 0.5),
                ),
                itemBuilder: (context, index) {
                  final peer = _mentionSuggestions[index];
                  final subtitle = [
                    if (peer.designation?.isNotEmpty == true) peer.designation!,
                    if (peer.companyName?.isNotEmpty == true) peer.companyName!,
                  ].join(' • ');

                  return InkWell(
                    onTap: () => _selectMentionPeer(peer),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          AppAvatar(
                            imageUrl: peer.profilePhotoUrl,
                            name: peer.displayName,
                            size: 34,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        peer.displayName,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: primaryTextColor,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (peer.isVerified) ...[
                                      const SizedBox(width: 4),
                                      const Icon(
                                        Icons.verified_rounded,
                                        size: 13,
                                        color: AppColor.primaryBlue,
                                      ),
                                    ],
                                  ],
                                ),
                                if (subtitle.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    subtitle,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: secondaryTextColor,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.north_west_rounded,
                            size: 14,
                            color: AppColor.primaryBlue,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColor.darkBackground : AppColor.lightScaffoldBg;
    final surfaceColor = isDark ? AppColor.darkSurface : AppColor.lightSurface;
    final primaryTextColor = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;

    final profileState = context.watch<ProfileBloc>().state;

    return PopScope(
      // Leaving mid-upload hides the result, and people post the same thing again.
      canPop: !_isSubmitting,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        AppSnackBar.showInfo(
          context,
          'Your post is still uploading. Please wait.',
        );
      },
      child: Scaffold(
        backgroundColor: bgColor,
        appBar: AppBar(
          backgroundColor: surfaceColor,
          elevation: 0,
          centerTitle: false,
          leading: IconButton(
            icon: Icon(Icons.close_rounded, color: primaryTextColor, size: 22),
            onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          ),
          title: Text(
            widget.editPost != null ? 'Edit Post' : 'Create Post',
            style: AppTypography.titleMedium.copyWith(
              fontWeight: FontWeight.w500,
              color: primaryTextColor,
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12, top: 10, bottom: 10),
              child: SizedBox(
                height: 34,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _handleSubmit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.primaryBlue,
                    disabledBackgroundColor: AppColor.primaryBlue.withValues(
                      alpha: 0.5,
                    ),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    elevation: 0,
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : Text(
                          widget.editPost != null ? 'Update' : 'Post',
                          style: AppTypography.labelLarge.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
        body: Stack(
          children: [
            Column(
              children: [
                if (_isSubmitting)
                  LinearProgressIndicator(
                    value: _uploadProgress > 0 ? _uploadProgress : null,
                    backgroundColor: AppColor.primaryBlue.withValues(
                      alpha: 0.2,
                    ),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColor.primaryBlue,
                    ),
                    minHeight: 3,
                  ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CreatePostUserHeader(
                          profile: profileState.profile,
                          isDark: isDark,
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _contentController,
                          focusNode: _focusNode,
                          maxLines: null,
                          minLines: 4,
                          enabled: !_isSubmitting,
                          style: AppTypography.bodyMedium.copyWith(
                            color: primaryTextColor,
                          ),
                          decoration: InputDecoration(
                            hintText:
                                "What do you want to share with peers? (Use @ to mention)",
                            hintStyle: AppTypography.bodyMedium.copyWith(
                              color: isDark
                                  ? AppColor.darkTextSecondary
                                  : AppColor.lightTextDisabled,
                            ),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (_selectedMediaFile != null) ...[
                          CreatePostMediaPreview(
                            file: _selectedMediaFile!,
                            mediaType: _selectedMediaType,
                            videoPlayerController: _videoPlayerController,
                            videoDuration: _videoDuration,
                            isSubmitting: _isSubmitting,
                            isDark: isDark,
                            rotationQuarterTurns: _imageRotationQuarterTurns,
                            onRotate: _rotateSelectedImage,
                            onRotateLeft: _rotateSelectedImageLeft,
                            onRemove: _removeSelectedMedia,
                            onToggleVideoPlayback: () {
                              if (_videoPlayerController != null) {
                                setState(() {
                                  if (_videoPlayerController!.value.isPlaying) {
                                    _videoPlayerController!.pause();
                                  } else {
                                    _videoPlayerController!.play();
                                  }
                                });
                              }
                            },
                          ),
                          const SizedBox(height: 16),
                        ],
                      ],
                    ),
                  ),
                ),
                _buildMentionSuggestionsList(
                  isDark,
                  surfaceColor,
                  primaryTextColor,
                ),
                CreatePostBottomBar(
                  isSubmitting: _isSubmitting,
                  isDark: isDark,
                  onPickCameraPhoto: () => _pickImage(ImageSource.camera),
                  onPickGalleryPhoto: () => _pickImage(ImageSource.gallery),
                  onRecordVideo: _recordVideo,
                  onPickGalleryVideo: _pickVideoFromGallery,
                  onShowAllOptions: () => CreatePostOptionsSheet.show(
                    context,
                    isDark: isDark,
                    onPickCameraPhoto: () => _pickImage(ImageSource.camera),
                    onPickGalleryPhoto: () => _pickImage(ImageSource.gallery),
                    onRecordVideo: _recordVideo,
                    onPickGalleryVideo: _pickVideoFromGallery,
                  ),
                ),
              ],
            ),
            if (_isSubmitting)
              Container(
                color: Colors.black.withValues(alpha: 0.3),
                alignment: Alignment.center,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 20,
                  ),
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 36,
                        height: 36,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            AppColor.primaryBlue,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _statusText.isNotEmpty ? _statusText : 'Processing...',
                        style: AppTypography.bodySmall.copyWith(
                          fontWeight: FontWeight.w500,
                          color: primaryTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
