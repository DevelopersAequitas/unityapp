import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class HowToEarnCoinsDialog extends StatelessWidget {
  const HowToEarnCoinsDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final impactRewards = [
      ('Mentorship', 2500),
      ('Knowledge Sharing', 2500),
      ('Vendor Connect', 2500),
      ('Visibility & PR', 2500),
      ('Execution Support', 2500),
      ('Joint Venture', 2500),
      ('Problem Solving', 2500),
      ('Funding Access', 2500),
      ('Emotional Support', 2500),
    ];

    final communityRewards = [
      ('Business deal', 10000),
      ('Testimonial', 5000),
      ('New peer addition', 5000),
      ('Referral', 3000),
      ('Requirement', 3000),
      ('p2p meeting', 3000),
      ('Renew membership', 2500),
      ('Vyapaar jagat story', 2000),
      ('Host peer spotlight', 1500),
      ('Bring speaker', 1500),
      ('Referral signup', 1000),
      ('Recommend peer', 1000),
      ('Register visitor', 1000),
      ('Attend circle meeting', 1000),
      ('Join circle', 1000),
      ('Invite visitor', 1000),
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
                  'How to Earn Coins',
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
                maxHeight: MediaQuery.of(context).size.height * 0.7,
              ),
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                children: [
                  // Nine Impact Activities Header
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 8),
                    child: Row(
                      children: [
                        const Icon(Icons.star_rounded, color: Color(0xFFEA580C), size: 18),
                        const SizedBox(width: 6),
                        Text(
                          'Nine Impact Activities',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: AppColor.textHeading,
                          ),
                        ),
                      ],
                    ),
                  ),

                  ...impactRewards.map((reward) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        children: [
                          const Text('★ ', style: TextStyle(color: Color(0xFFEA580C), fontSize: 13)),
                          Expanded(
                            child: Text(
                              reward.$1,
                              style: AppTypography.body.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            NumberFormat.decimalPattern().format(reward.$2),
                            style: TextStyle(
                              color: AppColor.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Image.asset('assets/coin.png', width: 16, height: 16),
                        ],
                      ),
                    );
                  }),

                  // Note banner
                  Container(
                    margin: const EdgeInsets.symmetric(vertical: 10),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7ED),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFFEDD5)),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('★', style: TextStyle(color: Color(0xFFEA580C), fontSize: 13)),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Recorded under Add Impact in the Unity App. Approval required.',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFC2410C),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Divider(height: 24),

                  // Community Activities Header
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Icon(Icons.people_alt_rounded, color: AppColor.primary, size: 18),
                        const SizedBox(width: 6),
                        Text(
                          'Community Activities',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: AppColor.textHeading,
                          ),
                        ),
                      ],
                    ),
                  ),

                  ...communityRewards.map((reward) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              reward.$1,
                              style: AppTypography.body.copyWith(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            NumberFormat.decimalPattern().format(reward.$2),
                            style: TextStyle(
                              color: AppColor.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Image.asset('assets/coin.png', width: 16, height: 16),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
