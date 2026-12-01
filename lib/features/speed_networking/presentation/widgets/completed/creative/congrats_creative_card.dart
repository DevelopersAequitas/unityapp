import 'package:flutter/material.dart';
import '../../../../../../core/theme/app_color.dart';
import '../../../../../../core/widgets/app_avatar.dart';
import '../../../../../profile/domain/entities/profile_entity.dart';
import 'congrats_identity_block.dart';
import 'congrats_text.dart';

/// Peers Global "Successful Peer Meetings" creative: the designed template
/// image with the user's photo, name, company, category and meetings count
/// placed into its blank areas.
///
/// Laid out on a fixed canvas matching the template (1199 x 1312 px, shown
/// 400 wide) so the captured image is identical on every device. All
/// positions below are template pixels scaled by [_k].
class CongratsCreativeCard extends StatelessWidget {
  final ProfileEntity? profile;
  final int meetingsCount;

  const CongratsCreativeCard({
    super.key,
    required this.profile,
    required this.meetingsCount,
  });

  static const String templateAsset =
      'assets/images/speed_collab_success_template.png';
  static const double _k = 400 / 1199;
  static const Size canvas = Size(400, 1312 * _k);

  // Photo circle: centre (595, 415), 130 px radius; photo runs 3 px under ring.
  static const double _photoSize = (130 + 3) * 2 * _k;
  static const Offset _photoCentre = Offset(595 * _k, 415 * _k);

  String? get _category {
    final p = profile;
    if (p == null) return null;
    final first = p.categories.isNotEmpty ? p.categories.first : null;
    final value = (p.isOtherCategory ? p.otherCategoryName : null) ??
        p.businessSubCategory ??
        p.businessCategory ??
        p.mainBusinessCategory ??
        p.otherCategoryName ??
        first?.level4 ??
        first?.level3 ??
        first?.level2 ??
        first?.level1;
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final name = p?.displayName.trim() ?? '';
    return SizedBox.fromSize(
      size: canvas,
      // A fixed-size image: ignore system text scaling so layout never shifts.
      child: MediaQuery.withNoTextScaling(
        child: Stack(
          children: [
            Positioned(
              left: _photoCentre.dx - _photoSize / 2,
              top: _photoCentre.dy - _photoSize / 2,
              child: AppAvatar(
                imageUrl: p?.profilePhotoUrl,
                name: name.isEmpty ? 'Peers Global' : name,
                size: _photoSize,
              ),
            ),
            Positioned.fill(
              child: Image.asset(templateAsset, fit: BoxFit.fill),
            ),
            Positioned(
              left: 300 * _k,
              right: 300 * _k,
              top: 570 * _k,
              height: 178 * _k,
              child: Center(
                child: CongratsIdentityBlock(
                  name: name.isEmpty ? 'Peers Global Member' : name,
                  company: p?.companyName?.trim(),
                  category: _category,
                ),
              ),
            ),
            Positioned(
              left: 372 * _k,
              top: 798 * _k,
              width: 140 * _k,
              height: 90 * _k,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: ShaderMask(
                    blendMode: BlendMode.srcIn,
                    shaderCallback:
                        AppColor.creativeHeadlineGradient.createShader,
                    child: Text('$meetingsCount', style: CongratsText.statNumber),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
