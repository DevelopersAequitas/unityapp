import 'package:flutter/material.dart';

class ChatEmojiPicker extends StatelessWidget {
  final Function(String emoji) onEmojiSelected;

  const ChatEmojiPicker({super.key, required this.onEmojiSelected});

  @override
  Widget build(BuildContext context) {
    const emojis = [
      '😀', '😁', '😂', '🤣', '😊', '😍', '😎', '😭', '😡', '👍', '🙏', '❤️', '🔥', '🎉', '✨',
    ];

    return Container(
      height: 260,
      color: Colors.transparent,
      child: GridView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 8,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
        ),
        itemCount: emojis.length,
        itemBuilder: (context, index) {
          final emoji = emojis[index];
          return GestureDetector(
            onTap: () => onEmojiSelected(emoji),
            child: Center(
              child: Text(emoji, style: const TextStyle(fontSize: 24)),
            ),
          );
        },
      ),
    );
  }
}
