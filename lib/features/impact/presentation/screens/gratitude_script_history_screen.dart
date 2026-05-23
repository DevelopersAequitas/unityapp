import 'package:flutter/material.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:iconsax/iconsax.dart';

class GratitudeScriptHistoryScreen extends StatelessWidget {
  const GratitudeScriptHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Mock data for history since API is not provided yet
    final history = [
      {'month': 'April', 'year': '2026', 'impact': '120'},
      {'month': 'March', 'year': '2026', 'impact': '95'},
      {'month': 'February', 'year': '2026', 'impact': '110'},
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const SharedAppBar(
        titleText: 'Script History',
        centerTitle: true,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: history.length,
        itemBuilder: (context, index) {
          final item = history[index];
          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColor.borderLight),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.02),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColor.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Iconsax.document_text,
                    color: AppColor.primary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${item['month']} ${item['year']}',
                        style: AppTypography.bodyLarge.bold,
                      ),
                      Text(
                        '${item['impact']} Lives Impacted',
                        style: AppTypography.bodySmall.withColor(
                          AppColor.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () {
                    // Navigate to script detail or share
                  },
                  icon: const Icon(Iconsax.eye, color: AppColor.primary),
                ),
                IconButton(
                  onPressed: () {
                    // Share again
                  },
                  icon: const Icon(
                    Iconsax.share,
                    color: AppColor.textSecondary,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
