import 'package:flutter/material.dart';
import 'package:unity/theme/typography/app_typography.dart';

class ChatSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  const ChatSearchBar({
    super.key,
    required this.controller,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    const textPrimary = Color(0xFF0F172A);
    const textMuted = Color(0xFF94A3B8);

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: AppTypography.body.withColor(textPrimary),
        decoration: InputDecoration(
          hintText: 'Search',
          hintStyle: AppTypography.body.withColor(textMuted),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: textMuted,
            size: 22,
          ),
          filled: true,
          fillColor: const Color(0xFFF1F5F9),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
    );
  }
}
