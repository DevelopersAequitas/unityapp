import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import '../../domain/entities/referral.dart';
import '../../domain/entities/referral_status_option.dart';

class ReferralStatusBottomSheet extends StatelessWidget {
  final Referral referral;
  final List<ReferralStatusOption> statusOptions;
  final bool isLoading;
  final ValueChanged<ReferralStatusOption> onSelectStatus;

  const ReferralStatusBottomSheet({
    super.key,
    required this.referral,
    required this.statusOptions,
    required this.isLoading,
    required this.onSelectStatus,
  });

  Color _getStatusColor(int? statusId) {
    switch (statusId) {
      case 1:
        return Colors.grey.shade600;
      case 2:
        return Colors.amber.shade700;
      case 3:
        return Colors.blue.shade600;
      case 4:
        return Colors.green.shade600;
      case 5:
        return Colors.teal.shade600;
      case 6:
        return Colors.red.shade600;
      case 7:
        return Colors.orange.shade700;
      case 8:
        return Colors.blueGrey.shade800;
      default:
        return AppColor.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back_ios, size: 20.0, color: Colors.black87),
                  onPressed: () => Navigator.pop(context),
                ),
                const Spacer(),
                Text(
                  'UPDATE STATUS',
                  style: AppTypography.title.copyWith(
                    color: Colors.black87,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
                const Spacer(),
                const SizedBox(width: 48.0),
              ],
            ),
          ),
          const Divider(height: 1),
          if (isLoading)
            const SizedBox(
              height: 250,
              child: Center(child: CircularProgressIndicator()),
            )
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                physics: const ClampingScrollPhysics(),
                itemCount: statusOptions.length,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final status = statusOptions[index];
                  final isSelected = referral.statusId == status.id;
                  final color = _getStatusColor(status.id);

                  return InkWell(
                    onTap: () => onSelectStatus(status),
                    child: Row(
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 14.0),
                            child: Text(
                              status.name,
                              style: AppTypography.body.copyWith(
                                color: Colors.black87,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
                          ),
                        ),
                        Container(
                          width: 50.0,
                          height: 50.0,
                          color: color,
                          child: isSelected
                              ? const Icon(Icons.check, color: Colors.white, size: 22.0)
                              : null,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
