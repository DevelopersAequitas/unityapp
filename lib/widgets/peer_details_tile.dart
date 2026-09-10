import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/utils/media_url_utils.dart';
import 'package:unity/widgets/schedule_meeting_dialog.dart';
import 'package:unity/screen/chat_screen.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/models/chat_models.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/services/app_config_service.dart';

class PeerDetailsTile extends StatefulWidget {
  final dynamic member;
  final Widget? action;
  final bool showActionOnRight;
  final VoidCallback? onTap;
  final VoidCallback? onConnectTap;
  final VoidCallback? onViewProfileTap;
  final VoidCallback? onFollowTap;
  final VoidCallback? onMessageTap;
  final String? connectButtonText;
  final String? followButtonText;
  final bool isFollowing;
  final bool isConnected;

  const PeerDetailsTile({
    super.key,
    required this.member,
    this.action,
    this.showActionOnRight = false,
    this.onTap,
    this.onConnectTap,
    this.onViewProfileTap,
    this.onFollowTap,
    this.onMessageTap,
    this.connectButtonText,
    this.followButtonText,
    this.isFollowing = false,
    this.isConnected = false,
  });

  @override
  State<PeerDetailsTile> createState() => _PeerDetailsTileState();
}

class _PeerDetailsTileState extends State<PeerDetailsTile> {
  late bool _isConnected;
  late bool _isPending;

  @override
  void initState() {
    super.initState();
    _initLocalState();
  }

  @override
  void didUpdateWidget(covariant PeerDetailsTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isFollowing != oldWidget.isFollowing ||
        widget.isConnected != oldWidget.isConnected ||
        widget.connectButtonText != oldWidget.connectButtonText) {
      _initLocalState();
    }
  }

  void _initLocalState() {
    final isPending =
        widget.connectButtonText?.toLowerCase() == 'pending' ||
        widget.connectButtonText?.toLowerCase() == 'requested';
    _isConnected = widget.isConnected;
    _isPending = isPending;
  }

  Color _initialsColor(String name) {
    if (name.isEmpty) return AppColor.primary;
    final hash = name.codeUnits.fold(0, (p, e) => p + e);
    final palette = [
      AppColor.primary,
      AppColor.primaryDark,
      const Color(0xFF8B5CF6),
      const Color(0xFFEC4899),
      const Color(0xFFF59E0B),
      const Color(0xFF10B981),
      const Color(0xFF3B82F6),
      const Color(0xFF14B8A6),
    ];
    return palette[hash.abs() % palette.length];
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.member;
    final String name =
        _getProp(m, 'displayName') ??
        _getProp(m, 'userName') ??
        _getProp(m, 'name') ??
        _getProp(m, 'fullName') ??
        AppConfigService.instance.translate('peer', 'Peer Member');
    final String avatar = _getProp(m, 'profilePhotoUrl') ?? '';
    final String? designation = _getProp(m, 'designation');
    final String? company = _getProp(m, 'companyName');
    final String? category = _getProp(m, 'category');
    final String? city = _getProp(m, 'cityName') ?? _getProp(m, 'city');
    final String? country = _getProp(m, 'country');
    final bool isVerified = _getProp(m, 'isVerified') == true;
    final int lifeImpacted =
        int.tryParse((_getProp(m, 'lifeImpactedCount') ?? '0').toString()) ?? 0;

    // category chip
    String? chipLabel;
    if (category != null && category.trim().isNotEmpty) {
      chipLabel = category.trim();
    }

    String? cityLabel;
    if (city != null && city.trim().isNotEmpty && city.trim() != 'null') {
      final cleanCity = city.trim();
      if (country != null &&
          country.trim().isNotEmpty &&
          country.trim() != 'null' &&
          !cleanCity.toLowerCase().contains(country.trim().toLowerCase())) {
        cityLabel = '$cleanCity, ${country.trim()}';
      } else {
        cityLabel = cleanCity;
      }
    } else if (country != null &&
        country.trim().isNotEmpty &&
        country.trim() != 'null') {
      cityLabel = country.trim();
    }

    return InkWell(
      onTap: widget.onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _buildAvatar(avatar, name),
            const SizedBox(width: 12),

            // Info column
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Peer name + coin count / impact score
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          name.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF0F172A),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isVerified) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColor.primary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(100),
                            border: Border.all(
                              color: AppColor.primary.withValues(alpha: 0.25),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.verified,
                                size: 10,
                                color: AppColor.primary,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                'VERIFIED',
                                style: TextStyle(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColor.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (AppConfigService.instance.isFeatureEnabled(
                        'impact_score',
                      )) ...[
                        const SizedBox(width: 6),
                        Icon(Icons.person, size: 13, color: AppColor.primary),
                        const SizedBox(width: 3),
                        Text(
                          '$lifeImpacted',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColor.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
                  ),

                  // 2. City name with country code
                  if (cityLabel != null) ...[
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(
                          Iconsax.location,
                          size: 11,
                          color: Color(0xFF0F172A),
                        ),
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            cityLabel,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF0F172A),
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],

                  // 3. Designation
                  if (designation != null && designation.trim().isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      designation.trim(),
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF0F172A),
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],

                  // 4. Business name
                  if (company != null && company.trim().isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      company.trim(),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColor.primary,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],

                  // 5. Category one
                  if (chipLabel != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      chipLabel,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF0F172A),
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(width: 10),
            widget.action ?? _buildActionButtons(context),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatar(String url, String name) {
    final resolved = MediaUrlUtils.resolveMediaUrl(url);
    final hasImage =
        resolved.isNotEmpty &&
        !resolved.contains('peersuser.png') &&
        (resolved.startsWith('http') || resolved.startsWith('assets/'));

    String initials = '?';
    if (name.isNotEmpty) {
      final parts = name.trim().split(RegExp(r'\s+'));
      initials = parts.length > 1
          ? (parts[0][0] + parts[parts.length - 1][0]).toUpperCase()
          : parts[0][0].toUpperCase();
    }

    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: hasImage ? const Color(0xFFF1F5F9) : _initialsColor(name),
        shape: BoxShape.circle,
        image: hasImage
            ? DecorationImage(
                image: resolved.startsWith('http')
                    ? NetworkImage(resolved)
                    : AssetImage(resolved) as ImageProvider,
                fit: BoxFit.cover,
              )
            : null,
      ),
      child: !hasImage
          ? Center(
              child: Text(
                initials,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    final showChat = AppConfigService.instance.isFeatureEnabled(
      'chat_messaging',
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildConnectBtn(context),
            if (showChat) ...[const SizedBox(width: 8), _buildMsgBtn(context)],
          ],
        ),
        if (widget.onFollowTap != null) ...[
          const SizedBox(height: 6),
          _buildFollowBtn(context),
        ],
      ],
    );
  }

  Widget _buildFollowBtn(BuildContext context) {
    final isFollowing = widget.isFollowing;
    final color = AppColor.primary;

    return GestureDetector(
      onTap: widget.onFollowTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isFollowing
              ? color.withValues(alpha: 0.10)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isFollowing ? color : color, width: 1.4),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isFollowing)
              Padding(
                padding: const EdgeInsets.only(right: 3),
                child: Icon(Icons.add, size: 13, color: color),
              )
            else
              Padding(
                padding: const EdgeInsets.only(right: 3),
                child: Icon(Icons.check, size: 13, color: color),
              ),
            Text(
              isFollowing ? 'Following' : 'Follow',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConnectBtn(BuildContext context) {
    if (_isPending) {
      return _pillBtn(
        label: 'Requested',
        icon: Iconsax.timer,
        onTap: null,
        color: Colors.grey.shade500,
      );
    }
    if (_isConnected) {
      if (!AppConfigService.instance.isFeatureEnabled('p2p_meetings')) {
        return const SizedBox.shrink();
      }
      final m = widget.member;
      final String name = _getProp(m, 'displayName') ?? 'Unity Member';
      final String peerId = _getProp(m, 'id') ?? '';
      return _pillBtn(
        label: AppConfigService.instance.translate(
          'p2p_meeting',
          'P2P Meeting',
        ),
        icon: Icons.calendar_month_outlined,
        onTap: () {
          showDialog(
            context: context,
            builder: (innerContext) => ScheduleMeetingDialog(
              peerId: peerId,
              peerName: name,
              onMeetingScheduled: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Meeting scheduled successfully!'),
                  ),
                );
              },
            ),
          );
        },
        color: AppColor.primary,
      );
    }
    return _pillBtn(
      label: 'Connect',
      icon: Iconsax.user_add,
      onTap: () {
        setState(() => _isPending = true);
        widget.onConnectTap?.call();
      },
      color: AppColor.primary,
    );
  }

  Widget _buildMsgBtn(BuildContext context) {
    final m = widget.member;
    final String peerId = _getProp(m, 'id') ?? '';
    return _pillBtn(
      label: 'Message',
      icon: Iconsax.message,
      onTap:
          widget.onMessageTap ??
          () async {
            try {
              await AccessControlService.refreshFromServerIfPossible();
              if (AccessControlService.isFreePeer &&
                  AppConfigService.instance.isFeatureEnabled('subscriptions')) {
                if (context.mounted) {
                  await showSubscriptionBottomSheet(context);
                }
                return;
              }
              var chat = await ChatService().createOrGetChatWithUser(peerId);
              final peerName = _getProp(m, 'displayName') ?? '';
              final peerAvatarUrl = _getProp(m, 'profilePhotoUrl');
              if (chat.otherUser != null &&
                  (chat.otherUser!.profilePhotoUrl == null ||
                      chat.otherUser!.profilePhotoUrl!.isEmpty) &&
                  (peerAvatarUrl != null && peerAvatarUrl.isNotEmpty)) {
                chat = chat.copyWith(
                  otherUser: chat.otherUser!.copyWith(
                    profilePhotoUrl: peerAvatarUrl,
                    displayName: peerName,
                  ),
                );
              } else if (chat.otherUser == null) {
                chat = chat.copyWith(
                  otherUser: ChatUser(
                    id: peerId,
                    displayName: peerName,
                    profilePhotoUrl: peerAvatarUrl,
                  ),
                );
              }
              if (context.mounted) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ChatScreen(chat: chat),
                  ),
                );
              }
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error opening chat: $e')),
                );
              }
            }
          },
      color: AppColor.primary,
      outlined: true,
    );
  }

  Widget _pillBtn({
    required String label,
    required IconData icon,
    required VoidCallback? onTap,
    required Color color,
    bool outlined = false,
  }) {
    final disabled = onTap == null;
    final effectiveColor = disabled ? const Color(0xFFCBD5E1) : color;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: outlined
              ? Colors.transparent
              : effectiveColor.withValues(alpha: disabled ? 0.07 : 0.10),
          shape: BoxShape.circle,
          border: Border.all(
            color: effectiveColor.withValues(alpha: outlined ? 0.35 : 0.25),
            width: 1,
          ),
        ),
        child: Icon(icon, size: 16, color: effectiveColor),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Property Extractor Utility
// ─────────────────────────────────────────────────────────────────────────────
dynamic _getProp(dynamic obj, String propName) {
  try {
    if (obj == null) return null;
    if (obj is Map) {
      final Map root = (obj.containsKey('data') && obj['data'] is Map)
          ? obj['data'] as Map
          : obj;
      final user = (root['user'] is Map)
          ? root['user'] as Map<dynamic, dynamic>
          : null;
      if (propName == 'displayName' ||
          propName == 'name' ||
          propName == 'userName' ||
          propName == 'fullName') {
        final val =
            root['displayName'] ??
            root['display_name'] ??
            root['userName'] ??
            root['user_name'] ??
            root['fullName'] ??
            root['full_name'] ??
            root['memberName'] ??
            root['member_name'] ??
            root['name'] ??
            user?['displayName'] ??
            user?['display_name'] ??
            user?['userName'] ??
            user?['user_name'] ??
            user?['fullName'] ??
            user?['full_name'] ??
            user?['memberName'] ??
            user?['member_name'] ??
            user?['name'];
        if (val != null &&
            val.toString().trim().isNotEmpty &&
            val.toString().trim() != 'null') {
          return val.toString().trim();
        }
        return null;
      }
      if (propName == 'profilePhotoUrl' ||
          propName == 'avatar' ||
          propName == 'profilePhoto') {
        final val =
            root['profilePhotoUrl'] ??
            root['profile_photo_url'] ??
            root['profilePhotoImage'] ??
            root['profile_photo_image'] ??
            root['profilePhoto'] ??
            root['profile_photo'] ??
            root['avatar'] ??
            root['image'] ??
            user?['profilePhotoUrl'] ??
            user?['profile_photo_url'] ??
            user?['profilePhotoImage'] ??
            user?['profile_photo_image'] ??
            user?['profilePhoto'] ??
            user?['profile_photo'] ??
            user?['avatar'] ??
            user?['image'];
        if (val != null &&
            val.toString().trim().isNotEmpty &&
            val.toString().trim() != 'null') {
          return val.toString().trim();
        }
        return null;
      }
      if (propName == 'companyName' ||
          propName == 'company' ||
          propName == 'businessName' ||
          propName == 'business') {
        final val =
            root['companyName'] ??
            root['company_name'] ??
            root['businessName'] ??
            root['business_name'] ??
            root['company'] ??
            root['business'] ??
            user?['companyName'] ??
            user?['company_name'] ??
            user?['businessName'] ??
            user?['business_name'] ??
            user?['company'] ??
            user?['business'];
        if (val != null &&
            val.toString().trim().isNotEmpty &&
            val.toString().trim() != 'null') {
          return val.toString().trim();
        }
        return null;
      }
      if (propName == 'designation' || propName == 'position') {
        final val =
            root['designation'] ??
            root['position'] ??
            root['role'] ??
            root['job_title'] ??
            root['jobTitle'] ??
            root['title'] ??
            user?['designation'] ??
            user?['position'] ??
            user?['role'] ??
            user?['job_title'] ??
            user?['jobTitle'] ??
            user?['title'];
        if (val != null &&
            val.toString().trim().isNotEmpty &&
            val.toString().trim() != 'null') {
          return val.toString().trim();
        }
        return null;
      }
      if (propName == 'cityName' || propName == 'city') {
        final rawCity =
            root['cityName'] ??
            root['city'] ??
            root['city_name'] ??
            root['city_of_residence'] ??
            root['businessCity'] ??
            root['business_city'] ??
            root['description'] ??
            user?['cityName'] ??
            user?['city_name'] ??
            user?['city'] ??
            user?['city_of_residence'] ??
            user?['businessCity'] ??
            user?['business_city'] ??
            user?['description'];
        if (rawCity is Map) {
          return rawCity['name']?.toString() ??
              rawCity['city_name']?.toString();
        }
        if (rawCity != null &&
            rawCity.toString().trim().isNotEmpty &&
            rawCity.toString().trim() != 'null') {
          return rawCity.toString().trim();
        }
        return null;
      }
      if (propName == 'country' ||
          propName == 'countryName' ||
          propName == 'countryCode') {
        final country =
            root['countryName'] ??
            root['country_name'] ??
            root['country'] ??
            root['countryCode'] ??
            root['country_code'] ??
            root['businessCountry'] ??
            root['business_country'] ??
            user?['countryName'] ??
            user?['country_name'] ??
            user?['country'] ??
            user?['countryCode'] ??
            user?['country_code'] ??
            user?['businessCountry'] ??
            user?['business_country'];
        if (country is Map) {
          return country['name']?.toString() ??
              country['code']?.toString() ??
              country['iso_code']?.toString();
        }
        if (country != null &&
            country.toString().trim().isNotEmpty &&
            country.toString().trim() != 'null') {
          return country.toString().trim();
        }
        return null;
      }
      if (propName == 'category') {
        final l4 =
            root['other_category_name'] ??
            root['custom_category_name'] ??
            root['business_sub_category'] ??
            root['subcategory_level4'] ??
            root['level4_category'] ??
            root['level_4_category'] ??
            root['level4Category'] ??
            root['level4'] ??
            root['category'] ??
            root['business_type'] ??
            root['industry'] ??
            user?['other_category_name'] ??
            user?['custom_category_name'] ??
            user?['business_sub_category'] ??
            user?['subcategory_level4'] ??
            user?['level4_category'] ??
            user?['level_4_category'] ??
            user?['level4Category'] ??
            user?['level4'] ??
            user?['category'] ??
            user?['business_type'] ??
            user?['industry'];
        if (l4 != null &&
            l4.toString().trim().isNotEmpty &&
            l4.toString().trim() != 'null') {
          if (l4 is Map) {
            final name =
                l4['name']?.toString() ?? l4['category_name']?.toString();
            if (name != null &&
                name.trim().isNotEmpty &&
                name.trim() != 'null') {
              return name.trim();
            }
          }
          final str = l4.toString().trim();
          if (str.contains('>')) {
            final parts = str
                .split('>')
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .toList();
            if (parts.length >= 4) return parts[3];
            if (parts.isNotEmpty) return parts.last;
          }
          return str;
        }
        final cats = root['categories'] ?? user?['categories'];
        if (cats is List && cats.isNotEmpty) {
          final cat = cats.first;
          if (cat is Map) {
            final l4 = cat['level4_category'] ?? cat['level4'] ?? cat['subcategory_level4'];
            if (l4 is Map && l4['name'] != null) {
              return l4['name'].toString().trim();
            } else if (l4 != null && l4.toString().trim().isNotEmpty) {
              return l4.toString().trim();
            }
            final l3 = cat['level3_category'];
            if (l3 is Map && l3['name'] != null) {
              return l3['name'].toString().trim();
            }
            final l2 = cat['level2_category'];
            if (l2 is Map && l2['name'] != null) {
              return l2['name'].toString().trim();
            }
            final l1 = cat['level1_category'];
            if (l1 is Map && l1['name'] != null) {
              return l1['name'].toString().trim();
            }
          }
        }

        // 3. String formatted as Level 1 > Level 2 > Level 3 > Level 4
        final rawCat =
            root['category'] ??
            root['business_type'] ??
            user?['category'] ??
            user?['business_type'];
        if (rawCat != null && rawCat.toString().trim().isNotEmpty) {
          final str = rawCat.toString().trim();
          if (str.contains('>')) {
            final parts = str
                .split('>')
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .toList();
            if (parts.length >= 4) {
              return parts[3]; // Level 4
            } else if (parts.isNotEmpty) {
              return parts.last;
            }
          }
          return str;
        }
        return null;
      }
      if (propName == 'profileMatch') {
        return root['profileMatch'] ?? user?['profileMatch'];
      }
      if (propName == 'isVerified') {
        return root['is_verified'] == true ||
            root['is_verified_peer'] == true ||
            user?['is_verified'] == true ||
            user?['is_verified_peer'] == true;
      }
      if (propName == 'lifeImpactedCount') {
        return root['life_impacted_count'] ??
            root['total_life_impact'] ??
            root['lifeImpactedCount'] ??
            root['impact_score'] ??
            root['lives_impacted'] ??
            root['lives_impacted_count'] ??
            root['impact_coin'] ??
            root['impact_coins'] ??
            root['coins_balance'] ??
            root['coins'] ??
            user?['life_impacted_count'] ??
            user?['total_life_impact'] ??
            user?['lifeImpactedCount'] ??
            user?['impact_score'] ??
            user?['lives_impacted'] ??
            user?['lives_impacted_count'] ??
            user?['impact_coin'] ??
            user?['impact_coins'] ??
            user?['coins_balance'] ??
            user?['coins'];
      }
      return root[propName] ?? user?[propName];
    }

    if (propName == 'id') {
      try {
        try {
          return obj.memberId;
        } catch (_) {
          return obj.id;
        }
      } catch (_) {
        return null;
      }
    }

    if (propName == 'displayName' ||
        propName == 'name' ||
        propName == 'userName' ||
        propName == 'fullName') {
      try {
        final d = obj.displayName;
        if (d != null && d.toString().trim().isNotEmpty) {
          return d.toString().trim();
        }
      } catch (_) {}
      try {
        final d = obj.userName;
        if (d != null && d.toString().trim().isNotEmpty) {
          return d.toString().trim();
        }
      } catch (_) {}
      try {
        final d = obj.name;
        if (d != null && d.toString().trim().isNotEmpty) {
          return d.toString().trim();
        }
      } catch (_) {}
      try {
        final d = obj.fullName;
        if (d != null && d.toString().trim().isNotEmpty) {
          return d.toString().trim();
        }
      } catch (_) {}
      try {
        final d =
            (obj as dynamic).user?.displayName ??
            (obj as dynamic).user?.userName ??
            (obj as dynamic).user?.name ??
            (obj as dynamic).user?.fullName;
        if (d != null && d.toString().trim().isNotEmpty) {
          return d.toString().trim();
        }
      } catch (_) {}
      return null;
    }
    if (propName == 'profilePhotoUrl') {
      try {
        return obj.profilePhotoUrl;
      } catch (_) {
        try {
          return obj.profilePhotoImage;
        } catch (_) {
          try {
            return obj.avatar;
          } catch (_) {
            return null;
          }
        }
      }
    }
    if (propName == 'companyName') {
      try {
        return obj.businessName;
      } catch (_) {
        try {
          return obj.companyName;
        } catch (_) {
          try {
            return obj.company;
          } catch (_) {
            try {
              return obj.business;
            } catch (_) {
              return null;
            }
          }
        }
      }
    }
    if (propName == 'cityName') {
      try {
        final rawCity = obj.cityName;
        if (rawCity != null) return rawCity;
      } catch (_) {}
      try {
        final rawCity = obj.city;
        if (rawCity is Map) {
          return rawCity['name']?.toString() ??
              rawCity['city_name']?.toString();
        }
        if (rawCity != null) {
          try {
            return (rawCity as dynamic).name?.toString();
          } catch (_) {
            return rawCity.toString();
          }
        }
      } catch (_) {}
      try {
        return obj.description;
      } catch (_) {}
      return null;
    }
    if (propName == 'country' ||
        propName == 'countryName' ||
        propName == 'countryCode') {
      try {
        final c = obj.countryName ?? obj.country ?? obj.countryCode;
        if (c is Map) {
          return c['name']?.toString() ??
              c['code']?.toString() ??
              c['iso_code']?.toString();
        }
        if (c != null &&
            c.toString().trim().isNotEmpty &&
            c.toString().trim() != 'null') {
          return c.toString().trim();
        }
      } catch (_) {}
      return null;
    }
    if (propName == 'designation') {
      try {
        return obj.designation;
      } catch (_) {
        try {
          return obj.position;
        } catch (_) {
          return null;
        }
      }
    }
    if (propName == 'category') {
      try {
        final cat = obj.level4Category;
        if (cat != null &&
            cat.toString().trim().isNotEmpty &&
            cat.toString().trim() != 'null') {
          return cat.toString().trim();
        }
      } catch (_) {}
      try {
        final cat = obj.category;
        if (cat != null &&
            cat.toString().trim().isNotEmpty &&
            cat.toString().trim() != 'null') {
          final str = cat.toString().trim();
          if (str.contains('>')) {
            final parts = str
                .split('>')
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .toList();
            if (parts.length >= 4) return parts[3];
            if (parts.isNotEmpty) return parts.last;
          }
          return str;
        }
      } catch (_) {}
      try {
        final cat = obj.businessSubCategory;
        if (cat != null &&
            cat.toString().trim().isNotEmpty &&
            cat.toString().trim() != 'null') {
          return cat.toString().trim();
        }
      } catch (_) {}
      try {
        final cat = obj.businessType;
        if (cat != null &&
            cat.toString().trim().isNotEmpty &&
            cat.toString().trim() != 'null') {
          return cat.toString().trim();
        }
      } catch (_) {}
      try {
        final cat = (obj as dynamic).user?.category;
        if (cat != null &&
            cat.toString().trim().isNotEmpty &&
            cat.toString().trim() != 'null') {
          return cat.toString().trim();
        }
      } catch (_) {}
      return null;
    }
    if (propName == 'isVerified') {
      try {
        return obj.isVerified == true || obj.isVerifiedPeer == true;
      } catch (_) {
        return false;
      }
    }
    if (propName == 'profileMatch') {
      try {
        return obj.profileMatch;
      } catch (_) {
        return null;
      }
    }
    if (propName == 'lifeImpactedCount') {
      try {
        return obj.lifeImpactedCount;
      } catch (_) {
        try {
          return obj.totalLifeImpact;
        } catch (_) {
          try {
            return obj.impactScore;
          } catch (_) {
            return null;
          }
        }
      }
    }

    return null;
  } catch (e) {
    return null;
  }
}
