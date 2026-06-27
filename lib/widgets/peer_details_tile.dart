import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/models/profile_match_model.dart';
import 'package:unity/utils/media_url_utils.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/screen/chat_screen.dart';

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
  late bool _isFollowing;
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
    // BUG FIX: isPending is ONLY for connect status — do NOT merge it into _isFollowing.
    // Follow state is driven exclusively by widget.isFollowing.
    _isFollowing = widget.isFollowing;
    _isConnected = widget.isConnected;
    _isPending = isPending;
  }

  String get _memberId {
    final item = widget.member;
    try {
      if (item == null) return '';
      if (item is Map) {
        final user = item['user'] ?? item['from_user'] ?? item['to_user'];
        if (user is Map) {
          return (user['id'] ?? user['userId'] ?? '').toString();
        }
        return (item['id'] ?? item['userId'] ?? item['memberId'] ?? '')
            .toString();
      }
      try {
        return (item.id ?? '').toString();
      } catch (_) {
        try {
          return (item.memberId ?? '').toString();
        } catch (_) {
          try {
            return (item.userId ?? '').toString();
          } catch (_) {
            return '';
          }
        }
      }
    } catch (_) {
      return '';
    }
  }

  Future<void> _openChat(BuildContext context, String memberId) async {
    try {
      final chatService = ChatService();
      final chat = await chatService.createOrGetChatWithUser(memberId);
      if (context.mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => ChatScreen(chat: chat)),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error opening chat: $e')));
      }
    }
  }

  Color _getInitialsColor(String name) {
    if (name.isEmpty) return const Color(0xFF3B82F6); // Blue default
    final int hash = name.codeUnits.fold(0, (prev, element) => prev + element);
    final List<Color> colors = [
      const Color(0xFF3B82F6), // Blue
      const Color(0xFF8B5CF6), // Purple
      const Color(0xFFEC4899), // Pink
      const Color(0xFFF59E0B), // Amber/Orange
      const Color(0xFF10B981), // Emerald/Green
      const Color(0xFF6366F1), // Indigo
    ];
    return colors[hash.abs() % colors.length];
  }

  Widget _buildCircularButton({
    required IconData icon,
    required Color color,
    required Color bgColor,
    required VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: Ink(
        width: 34,
        height: 34,
        decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Center(child: Icon(icon, color: color, size: 16)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayName =
        _getProp(widget.member, 'displayName') ?? 'Unity Member';
    final avatarUrl = _getProp(widget.member, 'profilePhotoUrl') ?? '';
    final companyName = _getProp(widget.member, 'companyName');
    final designation = _getProp(widget.member, 'designation');
    final category = _getProp(widget.member, 'category');
    final city =
        _getProp(widget.member, 'cityName') ?? _getProp(widget.member, 'city');
    final profileMatch =
        _getProp(widget.member, 'profileMatch') as ProfileMatchModel?;

    // final memberId = _getProp(widget.member, 'id') ?? '';

    // Resolve real lifeImpactedCount from database with realistic fallback
    final rawLifeImpacted = _getProp(widget.member, 'lifeImpactedCount');
    final lifeImpactedCount = rawLifeImpacted != null
        ? (int.tryParse(rawLifeImpacted.toString()) ?? 0)
        : 0;

    // Build the clean combined description paragraph
    String descText = '';
    if (designation != null && designation.toString().trim().isNotEmpty) {
      descText += designation.toString().trim();
    }
    if (companyName != null && companyName.toString().trim().isNotEmpty) {
      if (descText.isNotEmpty) descText += ' at ';
      descText += companyName.toString().trim();
    }
    if (category != null && category.toString().trim().isNotEmpty) {
      if (descText.isNotEmpty) descText += ', ';
      descText += category.toString().trim();
    }
    if (descText.isEmpty) {
      descText = 'Unity Member';
    }

    final cityText = city != null && city.toString().trim().isNotEmpty
        ? city.toString().trim()
        : '';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Avatar Section
                  _buildAvatar(avatarUrl, displayName),
                  const SizedBox(width: 12),

                  // Info Section
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        // Name and Star Score
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          mainAxisAlignment: MainAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                displayName.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: AppColor.textPrimary,
                                  // letterSpacing: 0.2,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.person,
                              color: AppColor.primary,
                              size: 18,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              '$lifeImpactedCount',
                              style: const TextStyle(
                                fontSize: 13,
                                // fontWeight: FontWeight.bold,
                                color: AppColor.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        // Location text (e.g. Mumbai, India)
                        if (cityText.isNotEmpty) ...[
                          Text(
                            cityText,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF64748B), // Slate-500
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                        ],

                        // Professional description/designation
                        Text(
                          descText,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF64748B),
                            // height: 1.35,
                          ),
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Action Buttons Section on the right
                  if (widget.action != null && widget.showActionOnRight)
                    widget.action!
                  else if (widget.action == null)
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Top Action Button (Connect / Message / Pending)
                        _buildCircularButton(
                          icon: _isConnected
                              ? Iconsax.message
                              : (_isPending
                                    ? Icons
                                          .access_time_rounded // Watch / loading icon
                                    : Iconsax.user_add),
                          color: const Color(0xFF3B82F6), // Always blue icon
                          bgColor: const Color(
                            0xFFEFF6FF,
                          ), // Always light blue background
                          onTap: _isConnected
                              ? (widget.onMessageTap ??
                                    () {
                                      final memberId = _memberId;
                                      if (memberId.isNotEmpty) {
                                        _openChat(context, memberId);
                                      }
                                    })
                              : (_isPending
                                    ? null
                                    : () {
                                        if (AccessControlService.isFreePeer) {
                                          widget.onConnectTap?.call();
                                          return;
                                        }
                                        setState(() {
                                          _isPending = true;
                                        });
                                        widget.onConnectTap?.call();
                                      }),
                        ),
                        const SizedBox(height: 8),
                        // Bottom Action Button (Follow / Like)
                        _buildCircularButton(
                          icon: _isFollowing ? Icons.thumb_up : Iconsax.like_1,
                          color: const Color(0xFF8B5CF6), // Follow purple
                          bgColor: const Color(
                            0xFFF5F3FF,
                          ), // Light purple background
                          onTap: _isFollowing
                              ? null
                              : () {
                                  setState(() {
                                    _isFollowing = true;
                                  });
                                  widget.onFollowTap?.call();
                                },
                        ),
                      ],
                    )
                  else
                  // Match Percentage or Indicator if action is null but match exists
                  if (profileMatch != null)
                    _buildMatchIndicator(profileMatch.percentage),
                ],
              ),

              // If a custom action is provided (like Incoming Request Accept/Decline), render it here!
              if (widget.action != null && !widget.showActionOnRight) ...[
                const SizedBox(height: 12),
                widget.action!,
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar(String url, String name) {
    final resolvedUrl = MediaUrlUtils.resolveMediaUrl(url);
    final hasImage =
        resolvedUrl.isNotEmpty &&
        !resolvedUrl.contains('peersuser.png') &&
        (resolvedUrl.startsWith('http') || resolvedUrl.startsWith('assets/'));

    String initials = '?';
    if (name.isNotEmpty) {
      final parts = name.trim().split(RegExp(r'\s+'));
      if (parts.length > 1) {
        initials = (parts[0][0] + parts[parts.length - 1][0]).toUpperCase();
      } else {
        initials = parts[0][0].toUpperCase();
      }
    }

    final avatarBgColor = _getInitialsColor(name);

    return Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(
        color: hasImage ? Colors.grey[200] : avatarBgColor,
        shape: BoxShape.circle,
        image: hasImage
            ? DecorationImage(
                image: resolvedUrl.startsWith('http')
                    ? NetworkImage(resolvedUrl)
                    : AssetImage(resolvedUrl) as ImageProvider,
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
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildMatchIndicator(int percentage) {
    return CustomPaint(
      painter: _MatchBorderPainter(
        percentage: percentage.toDouble(),
        color: AppColor.success,
        strokeWidth: 2,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$percentage%',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColor.textPrimary,
              ),
            ),
            const Text(
              'match',
              style: TextStyle(
                fontSize: 9,
                color: AppColor.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MatchBorderPainter extends CustomPainter {
  final double percentage;
  final Color color;
  final double strokeWidth;

  _MatchBorderPainter({
    required this.percentage,
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final r = 12.0; // Radius

    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(r));

    // Background light border
    final bgPaint = Paint()
      ..color = color.withValues(alpha: 0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawRRect(rrect, bgPaint);

    // Active percentage border
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    // Define path starting from top center
    final path = Path();
    path.moveTo(w / 2, 0);
    path.lineTo(w - r, 0);
    path.arcToPoint(Offset(w, r), radius: Radius.circular(r));
    path.lineTo(w, h - r);
    path.arcToPoint(Offset(w - r, h), radius: Radius.circular(r));
    path.lineTo(r, h);
    path.arcToPoint(Offset(0, h - r), radius: Radius.circular(r));
    path.lineTo(0, r);
    path.arcToPoint(Offset(r, 0), radius: Radius.circular(r));
    path.lineTo(w / 2, 0);

    final metrics = path.computeMetrics().first;
    final extractPath = metrics.extractPath(
      0,
      metrics.length * (percentage / 100),
    );

    canvas.drawPath(extractPath, paint);
  }

  @override
  bool shouldRepaint(covariant _MatchBorderPainter oldDelegate) {
    return oldDelegate.percentage != percentage || oldDelegate.color != color;
  }
}

dynamic _getProp(dynamic obj, String propName) {
  try {
    if (obj == null) return null;

    if (obj is Map<String, dynamic>) {
      final user = (obj['user'] is Map)
          ? obj['user'] as Map<String, dynamic>
          : null;
      if (propName == 'displayName') {
        return user?['name'] ??
            user?['display_name'] ??
            user?['full_name'] ??
            user?['fullName'] ??
            obj['name'] ??
            obj['display_name'] ??
            obj['full_name'] ??
            obj['fullName'];
      }
      if (propName == 'profilePhotoUrl') {
        return user?['profile_photo_url'] ??
            user?['profile_photo_image'] ??
            user?['avatar'] ??
            obj['profile_photo_url'] ??
            obj['profile_photo_image'] ??
            obj['avatar'];
      }
      if (propName == 'companyName') {
        return user?['company_name'] ??
            user?['company'] ??
            obj['company_name'] ??
            obj['company'];
      }
      if (propName == 'designation') {
        return user?['designation'] ??
            user?['position'] ??
            user?['business_name'] ??
            obj['designation'] ??
            obj['position'] ??
            obj['business_name'];
      }
      if (propName == 'cityName') {
        return user?['city_name'] ??
            user?['city'] ??
            user?['description'] ??
            obj['city_name'] ??
            obj['city'] ??
            obj['description'];
      }
      if (propName == 'category') {
        final cats = user?['categories'] ?? obj['categories'];
        if (cats is List && cats.isNotEmpty) {
          final List<String> segments = [];
          final cat = cats.first;
          if (cat is Map) {
            if (cat['level1_category']?['name'] != null) {
              segments.add(cat['level1_category']['name'].toString());
            }
            if (cat['level2_category']?['name'] != null) {
              segments.add(cat['level2_category']['name'].toString());
            }
          }
          if (segments.isNotEmpty) return segments.join(' > ');
        }
        return user?['category'] ?? obj['category'];
      }
      if (propName == 'profileMatch') {
        return user?['profileMatch'] ?? obj['profileMatch'];
      }
      if (propName == 'lifeImpactedCount') {
        return user?['life_impacted_count'] ??
            user?['lifeImpactedCount'] ??
            user?['total_life_impact'] ??
            obj['life_impacted_count'] ??
            obj['lifeImpactedCount'] ??
            obj['total_life_impact'];
      }
      return user?[propName] ?? obj[propName];
    }

    if (propName == 'displayName') {
      try {
        return obj.displayName;
      } catch (_) {
        try {
          return obj.name;
        } catch (_) {
          try {
            return obj.fullName;
          } catch (_) {
            return null;
          }
        }
      }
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
        return obj.companyName;
      } catch (_) {
        try {
          return obj.company;
        } catch (_) {
          return null;
        }
      }
    }
    if (propName == 'cityName') {
      try {
        return obj.cityName;
      } catch (_) {
        try {
          return obj.city;
        } catch (_) {
          try {
            return obj.description;
          } catch (_) {
            return null;
          }
        }
      }
    }
    if (propName == 'designation') {
      try {
        return obj.designation;
      } catch (_) {
        try {
          return obj.position;
        } catch (_) {
          try {
            return obj.businessName;
          } catch (_) {
            return null;
          }
        }
      }
    }
    if (propName == 'category') {
      try {
        return obj.category;
      } catch (_) {
        return null;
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
          return null;
        }
      }
    }

    return null;
  } catch (e) {
    return null;
  }
}
