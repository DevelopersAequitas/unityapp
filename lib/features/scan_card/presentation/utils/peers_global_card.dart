import '../../../../core/utils/invite_share_helper.dart';
import '../../../profile/domain/entities/profile_entity.dart';
import '../../domain/entities/business_card_entity.dart';
import '../../domain/entities/card_details.dart';

/// The member's Peers Global card: made from the member's own details in their
/// Peers profile, and nothing else, always the first of their cards. Its QR code is their Peers invite link, so whoever
/// scans it lands on Peers with the member as the one who invited them.
class PeersGlobalCard {
  const PeersGlobalCard._();

  static const String id = 'peers-global';

  static bool isPeers(BusinessCardEntity card) => card.id == id;

  static String _clean(String? v) {
    final t = v?.trim() ?? '';
    return t.toLowerCase() == 'null' ? '' : t;
  }

  /// The invite code inside the card's link.
  static String codeOf(BusinessCardEntity card) =>
      Uri.tryParse(card.shareUrl)?.queryParameters['ref'] ?? '';

  static String code(ProfileEntity? profile) =>
      InviteShareHelper.resolveReferralCode(profile: profile);

  static BusinessCardEntity from(ProfileEntity? profile) {
    final name = _clean(profile?.displayName);
    return BusinessCardEntity(
      id: id,
      slug: id,
      source: CardSource.mine,
      shareUrl: InviteShareHelper.getReferralUrl(
        code(profile),
        fallbackId: profile?.id,
      ),
      details: CardDetails(
        name: name.isEmpty ? 'Peers member' : name,
        jobTitle: _clean(profile?.designation),
        company: _clean(profile?.companyName),
        phone: _clean(profile?.phone),
        email: _clean(profile?.email),
      ),
    );
  }
}
