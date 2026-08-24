import '../../domain/entities/referral_status_option.dart';

class ReferralStatusOptionModel extends ReferralStatusOption {
  const ReferralStatusOptionModel({
    required super.id,
    required super.name,
  });

  factory ReferralStatusOptionModel.fromJson(Map<String, dynamic> json) {
    return ReferralStatusOptionModel(
      id: json['id'] is int ? json['id'] as int : int.tryParse(json['id']?.toString() ?? '') ?? 0,
      name: json['name']?.toString() ?? '',
    );
  }
}
