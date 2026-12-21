import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/core/models/referral_campaign_config.dart';

void main() {
  test('Home badge requires explicit permission from a valid campaign', () {
    expect(const ReferralCampaignConfig().showFloatingBadge, isFalse);
    for (final response in <Map<String, dynamic>>[
      {},
      {'is_active': true},
      {'show_floating_badge': 'invalid'},
      {'showFloatingBadge': false},
      {'show_floating_badge': true, 'is_active': false},
      {'success': false, 'data': {'showFloatingBadge': true}},
    ]) {
      expect(ReferralCampaignConfig.fromJson(response).showFloatingBadge,
          isFalse, reason: response.toString());
    }
    expect(
      ReferralCampaignConfig.fromJson({
        'data': {'show_floating_badge': 1, 'is_active': true},
      }).showFloatingBadge,
      isTrue,
    );
  });
}
