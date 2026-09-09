import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class HowToEarnImpactDialog extends StatelessWidget {
  const HowToEarnImpactDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final impacts = [
      ('Closed a business deal through Peers Global', '+5 Lives', 'Business & Growth'),
      ('Gave a qualified business referral', '+1 Life', 'Business & Growth'),
      ('Created a collaboration opportunity', '+1 Life', 'Business & Growth'),
      ('Connected two members for collaboration', '+1 Life', 'Business & Growth'),
      ('Received a testimonial or review from a peer', '+5 Lives', 'Trust & Visibility'),
      ('Guided someone with a clear solution to their problem', '+1 Life', 'Guidance & Mentorship'),
      ('Helped someone gain clarity on a challenge', '+1 Life', 'Guidance & Mentorship'),
      ('Mentored a struggling entrepreneur', '+1 Life', 'Guidance & Mentorship'),
      ('Supported someone through an important decision', '+1 Life', 'Guidance & Mentorship'),
      ('Motivated someone through a difficult period', '+1 Life', 'Guidance & Mentorship'),
      ('Helped someone overcome fear or self-doubt', '+1 Life', 'Guidance & Mentorship'),
      ('Brought a quality visitor to a circle meeting', '+1 Life', 'Network & Community'),
      ('Referred a new member who joins Peers Global', '+5 Lives', 'Network & Community'),
      ('Actively helped onboard a new member', '+1 Life', 'Network & Community'),
      ('Actively contributed to circle growth', '+1 Life', 'Network & Community'),
      ('Hosted or actively supported a meeting or event', '+1 Life', 'Network & Community'),
      ('Helped someone get a vendor or service they needed', '+1 Life', 'Opportunity Creation'),
      ('Helped someone hire or get hired', '+1 Life', 'Opportunity Creation'),
      ('Helped someone access funding', '+1 Life', 'Opportunity Creation'),
      ('Helped someone scale faster through your introduction', '+1 Life', 'Opportunity Creation'),
      ('Supported a social or community initiative', '+1 Life', 'Social & Purpose'),
      ('Helped create a job or business opportunity', '+1 Life', 'Social & Purpose'),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            height: 4,
            width: 40,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: AppColor.primary),
                const SizedBox(width: 12),
                Text(
                  'How Impact Works',
                  style: AppTypography.title.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          const Divider(),
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.6,
              ),
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                itemCount: impacts.length,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final impact = impacts[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                impact.$1,
                                style: AppTypography.body.copyWith(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                impact.$3,
                                style: AppTypography.caption.copyWith(
                                  color: Colors.grey[600],
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColor.primary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            impact.$2,
                            style: TextStyle(
                              color: AppColor.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
