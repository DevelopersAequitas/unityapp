// import 'dart:io';
// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:image_picker/image_picker.dart';
// import 'package:unity/features/leadership_chat/presentation/bloc/leadership_chat_bloc.dart';
// import 'package:unity/features/leadership_chat/presentation/bloc/leadership_chat_event.dart';
// import 'package:unity/features/leadership_chat/presentation/bloc/leadership_chat_state.dart';
// import 'package:unity/screen/image_editor_screen.dart';
// import 'package:unity/theme/typography/app_typography.dart';
// import 'package:unity/widgets/chat_widgets/chat_emoji_picker.dart';
// import 'package:unity/widgets/circle_chat_widget/circle_chat_inputbar.dart';

// class LeadershipChatInput extends StatefulWidget {
//   final String circleId;
//   const LeadershipChatInput({super.key, required this.circleId});

//   @override
//   State<LeadershipChatInput> createState() => _LeadershipChatInputState();
// }

// class _LeadershipChatInputState extends State<LeadershipChatInput> {
//   final _controller = TextEditingController();
//   final _focusNode = FocusNode();
//   final _imagePicker = ImagePicker();
//   bool _isEmojiPickerVisible = false;
//   Offset _recordingSwipeOffset = Offset.zero;

//   @override
//   void initState() {
//     super.initState();
//     _controller.addListener(() {
//       if (mounted) setState(() {});
//     });
//   }

//   @override
//   void dispose() {
//     _controller.dispose();
//     _focusNode.dispose();
//     super.dispose();
//   }

//   void _onEmojiSelected(String emoji) {
//     final text = _controller.text;
//     final selection = _controller.selection;
//     if (selection.start >= 0) {
//       final newText = text.replaceRange(selection.start, selection.end, emoji);
//       _controller.text = newText;
//       _controller.selection = TextSelection.collapsed(
//         offset: selection.start + emoji.length,
//       );
//     } else {
//       _controller.text = text + emoji;
//     }
//   }

//   Future<void> _pickImageFromGallery() async {
//     final images = await _imagePicker.pickMultiImage(imageQuality: 80);
//     if (images.isNotEmpty) {
//       for (final image in images) {
//         if (!mounted) return;
//         final result = await Navigator.of(context).push<Map<String, dynamic>>(
//           MaterialPageRoute(
//             builder: (context) => ImageEditorScreen(
//               imageFile: File(image.path),
//               editType: ImageEditType.chatMedia,
//               title: 'Edit Leadership Media',
//             ),
//           ),
//         );
//         if (!mounted) return;
//         if (result != null && result['success'] == true) {
//           context.read<LeadershipChatBloc>().add(
//             LeadershipFilesPickedEvent([result['file'] as File]),
//           );
//         }
//       }
//     }
//   }

//   Future<void> _takePhoto() async {
//     final photo = await _imagePicker.pickImage(source: ImageSource.camera);
//     if (photo != null) {
//       if (!mounted) return;
//       final result = await Navigator.of(context).push<Map<String, dynamic>>(
//         MaterialPageRoute(
//           builder: (context) => ImageEditorScreen(
//             imageFile: File(photo.path),
//             editType: ImageEditType.chatMedia,
//             title: 'Edit Leadership Media',
//           ),
//         ),
//       );
//       if (!mounted) return;
//       if (result != null && result['success'] == true) {
//         context.read<LeadershipChatBloc>().add(
//           LeadershipFilesPickedEvent([result['file'] as File]),
//         );
//       }
//     }
//   }

//   Future<void> _pickVideoFromGallery() async {
//     final video = await _imagePicker.pickVideo(source: ImageSource.gallery);
//     if (video != null) {
//       if (!mounted) return;
//       context.read<LeadershipChatBloc>().add(
//         LeadershipFilesPickedEvent([File(video.path)]),
//       );
//     }
//   }

//   void _showAttachmentOptions() {
//     showModalBottomSheet(
//       context: context,
//       backgroundColor: Colors.transparent,
//       builder: (bCtx) => Container(
//         padding: const EdgeInsets.symmetric(vertical: 16),
//         decoration: const BoxDecoration(
//           color: Colors.white,
//           borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
//         ),
//         child: SafeArea(
//           child: Column(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               Text(
//                 'Share Content (Leaders)',
//                 style: AppTypography.title.semiBold,
//               ),
//               const SizedBox(height: 20),
//               Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//                 children: [
//                   _buildOption(
//                     Icons.photo_library,
//                     'Gallery',
//                     Colors.purple,
//                     () {
//                       Navigator.pop(bCtx);
//                       _pickImageFromGallery();
//                     },
//                   ),
//                   _buildOption(Icons.videocam, 'Video', Colors.orange, () {
//                     Navigator.pop(bCtx);
//                     _pickVideoFromGallery();
//                   }),
//                   _buildOption(Icons.camera_alt, 'Camera', Colors.pink, () {
//                     Navigator.pop(bCtx);
//                     _takePhoto();
//                   }),
//                 ],
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildOption(
//     IconData icon,
//     String label,
//     Color color,
//     VoidCallback onTap,
//   ) {
//     return GestureDetector(
//       onTap: onTap,
//       child: Column(
//         children: [
//           CircleAvatar(
//             backgroundColor: color.withValues(alpha: 0.1),
//             child: Icon(icon, color: color),
//           ),
//           const SizedBox(height: 8),
//           Text(label, style: AppTypography.captionSmall),
//         ],
//       ),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return BlocBuilder<LeadershipChatBloc, LeadershipChatState>(
//       builder: (context, state) {
//         if (state is! LeadershipChatLoaded) return const SizedBox.shrink();
//         return Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             CircleChatInputBar(
//               messageController: _controller,
//               focusNode: _focusNode,
//               selectedFiles: state.selectedFiles,
//               isRecordingVoice: state.isRecordingVoice,
//               isEmojiPickerVisible: _isEmojiPickerVisible,
//               onToggleEmoji: () {
//                 setState(() {
//                   _isEmojiPickerVisible = !_isEmojiPickerVisible;
//                   if (_isEmojiPickerVisible) {
//                     _focusNode.unfocus();
//                   } else {
//                     _focusNode.requestFocus();
//                   }
//                 });
//               },
//               onShowAttachments: _showAttachmentOptions,
//               onTakePhoto: _takePhoto,
//               onSend: () {
//                 final text = _controller.text.trim();
//                 context.read<LeadershipChatBloc>().add(
//                   SendLeadershipMessageEvent(
//                     circleId: widget.circleId,
//                     text: text,
//                     files: state.selectedFiles,
//                   ),
//                 );
//                 _controller.clear();
//                 setState(() => _isEmojiPickerVisible = false);
//               },
//               onToggleVoice: () {
//                 if (state.isRecordingVoice) {
//                   context.read<LeadershipChatBloc>().add(
//                     const LeadershipVoiceRecordingStoppedEvent(),
//                   );
//                 } else {
//                   context.read<LeadershipChatBloc>().add(
//                     const LeadershipVoiceRecordingStartedEvent(),
//                   );
//                 }
//               },
//               onRemoveFile: (index) => context.read<LeadershipChatBloc>().add(
//                 LeadershipFileRemovedEvent(index),
//               ),
//               recordingDuration: state.recordingDurationSeconds,
//               recordingSwipeOffset: _recordingSwipeOffset,
//               onRecordingDragUpdate: (details) => setState(
//                 () => _recordingSwipeOffset = Offset(
//                   (_recordingSwipeOffset.dx + details.delta.dx).clamp(
//                     0.0,
//                     200.0,
//                   ),
//                   0,
//                 ),
//               ),
//               onRecordingDragEnd: (details) {
//                 if (_recordingSwipeOffset.dx > 80) {
//                   context.read<LeadershipChatBloc>().add(
//                     const LeadershipVoiceRecordingCancelledEvent(),
//                   );
//                 }
//                 setState(() => _recordingSwipeOffset = Offset.zero);
//               },
//             ),
//             if (_isEmojiPickerVisible)
//               ChatEmojiPicker(onEmojiSelected: _onEmojiSelected),
//           ],
//         );
//       },
//     );
//   }
// }
