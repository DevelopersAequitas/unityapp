import 'dart:io';
import 'package:flutter/material.dart';
import 'package:unity/theme/typography/app_typography.dart';

class ChatInputBar extends StatelessWidget {
  final TextEditingController messageController;
  final FocusNode focusNode;
  final List<File> selectedFiles;
  final bool isRecordingVoice;
  final bool isEmojiPickerVisible;
  final VoidCallback onToggleEmoji;
  final VoidCallback onShowAttachments;
  final VoidCallback onTakePhoto;
  final VoidCallback onSend;
  final VoidCallback onToggleVoice;
  final Function(int index) onRemoveFile;
  final int recordingDuration;
  final Offset recordingSwipeOffset;
  final Function(DragUpdateDetails) onRecordingDragUpdate;
  final Function(DragEndDetails) onRecordingDragEnd;
  final bool isBlockedByMe;
  final bool hasBlockedMe;
  final VoidCallback onUnblock;
  final ValueChanged<String>? onTextChanged;

  const ChatInputBar({
    super.key,
    required this.messageController,
    required this.focusNode,
    required this.selectedFiles,
    required this.isRecordingVoice,
    required this.isEmojiPickerVisible,
    required this.onToggleEmoji,
    required this.onShowAttachments,
    required this.onTakePhoto,
    required this.onSend,
    required this.onToggleVoice,
    required this.onRemoveFile,
    required this.recordingDuration,
    required this.recordingSwipeOffset,
    required this.onRecordingDragUpdate,
    required this.onRecordingDragEnd,
    this.isBlockedByMe = false,
    this.hasBlockedMe = false,
    required this.onUnblock,
    this.onTextChanged,
  });

  static const _inputBarBg = Colors.transparent;
  static const _sendGreen = Color(0xFF25D366);
  static const _textMuted = Color(0xFF94A3B8);
  static const _textPrimary = Color(0xFF0F172A);

  @override
  Widget build(BuildContext context) {
    if (isBlockedByMe) {
      return _buildBlockedBar(
        context,
        'You blocked this contact. Unblock to send message.',
        onUnblock,
      );
    }

    if (hasBlockedMe) {
      return _buildBlockedBar(context, 'You cannot message this user.', null);
    }

    if (isRecordingVoice) {
      return _buildRecordingInputBar(context);
    }

    final hasText = messageController.text.trim().isNotEmpty;
    final hasFiles = selectedFiles.isNotEmpty;
    final canSend = hasText || hasFiles;

    return Container(
      padding: EdgeInsets.only(
        left: 12,
        right: 12,
        top: 4,
        bottom: MediaQuery.of(context).padding.bottom + 12,
      ),
      color: _inputBarBg,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasFiles) _buildSelectedFilesPreview(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: onToggleEmoji,
                        child: const Center(
                          child: Icon(
                            Icons.emoji_emotions_outlined,
                            color: _textMuted,
                            size: 24,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minHeight: 28,
                            maxHeight: 140,
                          ),
                          child: TextField(
                            controller: messageController,
                            focusNode: focusNode,
                            minLines: 1,
                            maxLines: 6,
                            textInputAction: TextInputAction.newline,
                            style: AppTypography.input
                                .withColor(_textPrimary)
                                .copyWith(fontSize: 16),
                            decoration: InputDecoration(
                              hintText: hasFiles
                                  ? 'Add a caption...'
                                  : 'Message',
                              hintStyle: AppTypography.inputHint
                                  .withColor(_textMuted)
                                  .copyWith(fontSize: 16),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 10,
                              ),
                            ),
                            onChanged: onTextChanged,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.attach_file,
                          color: _textMuted,
                          size: 22,
                        ),
                        onPressed: onShowAttachments,
                        constraints: const BoxConstraints(
                          minWidth: 36,
                          minHeight: 36,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.camera_alt_outlined,
                          color: _textMuted,
                          size: 22,
                        ),
                        onPressed: onTakePhoto,
                        constraints: const BoxConstraints(
                          minWidth: 36,
                          minHeight: 36,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _sendGreen,
                  boxShadow: [
                    BoxShadow(
                      color: _sendGreen.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: canSend ? onSend : onToggleVoice,
                    borderRadius: BorderRadius.circular(24),
                    child: Center(
                      child: Icon(
                        canSend ? Icons.send_rounded : Icons.mic_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBlockedBar(
    BuildContext context,
    String message,
    VoidCallback? onTap,
  ) {
    return Container(
      padding: EdgeInsets.only(
        left: 12,
        right: 12,
        top: 12,
        bottom: MediaQuery.of(context).padding.bottom + 12,
      ),
      child: Center(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: AppTypography.bodySmall.copyWith(
                color: Colors.grey.shade700,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSelectedFilesPreview() {
    return Container(
      height: 90,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: selectedFiles.length,
        itemBuilder: (context, index) {
          final file = selectedFiles[index];
          final isVideo = _isVideoFile(file.path);
          final isVoice = _isVoiceFile(file.path);

          return Container(
            margin: const EdgeInsets.only(right: 8),
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: isVideo
                      ? Container(
                          width: 90,
                          height: 90,
                          color: Colors.black87,
                          child: const Center(
                            child: Icon(
                              Icons.play_circle_outline,
                              color: Colors.white,
                              size: 40,
                            ),
                          ),
                        )
                      : isVoice
                      ? Container(
                          width: 90,
                          height: 90,
                          color: Color(0xFFDBEAFE),
                          child: const Icon(
                            Icons.mic,
                            color: Color(0xFF2563EB),
                            size: 40,
                          ),
                        )
                      : Image.file(
                          file,
                          width: 90,
                          height: 90,
                          fit: BoxFit.cover,
                        ),
                ),
                Positioned(
                  top: 2,
                  right: 2,
                  child: GestureDetector(
                    onTap: () => onRemoveFile(index),
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildRecordingInputBar(BuildContext context) {
    String recordingTime =
        '${(recordingDuration ~/ 60).toString().padLeft(1, '0')}:${(recordingDuration % 60).toString().padLeft(2, '0')}';
    bool isCancelled = recordingSwipeOffset.dx > 80;

    return Container(
      padding: EdgeInsets.only(
        left: 12,
        right: 12,
        top: 8,
        bottom: MediaQuery.of(context).padding.bottom + 12,
      ),
      color: Colors.transparent,
      child: GestureDetector(
        onHorizontalDragUpdate: onRecordingDragUpdate,
        onHorizontalDragEnd: onRecordingDragEnd,
        child: Container(
          height: 60,
          decoration: BoxDecoration(
            color: isCancelled ? Colors.red.shade50 : Colors.white,
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: isCancelled
                    ? Colors.red.withValues(alpha: 0.1)
                    : Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 16),
                child: _buildPulsingDot(),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isCancelled ? 'Release to cancel' : 'Slide to cancel →',
                      style: AppTypography.captionSmall.copyWith(
                        color: isCancelled
                            ? Colors.red.shade700
                            : Colors.grey.shade600,
                      ),
                    ),
                    Text(
                      recordingTime,
                      style: AppTypography.bodySmall.semiBold.withColor(
                        _textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: InkWell(
                  onTap: onToggleVoice,
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: _sendGreen,
                    ),
                    child: Center(
                      child: Icon(
                        Icons.stop_circle_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPulsingDot() {
    return Container(
      width: 12,
      height: 12,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.red,
      ),
    );
  }

  bool _isVideoFile(String path) {
    final ext = path.split('.').last.toLowerCase();
    return ['mp4', 'mov', 'avi', 'webm', 'mkv', '3gp'].contains(ext);
  }

  bool _isVoiceFile(String path) {
    final ext = path.split('.').last.toLowerCase();
    return ['m4a', 'mp3', 'wav', 'aac', 'opus'].contains(ext);
  }
}
