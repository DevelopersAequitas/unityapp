import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/leaderboard/presentation/screens/leaderboard_screen.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';

import 'package:unity/utils/media_url_utils.dart';

/// AppBar for [MyPeersScreen].
///
/// When [isSearching] is false, shows:
///   - "My Peers" title (left-aligned)
///   - 🔍 search icon → triggers [onSearchOpen]
///   - 🏆 trophy icon → navigates to LeaderboardScreen
///   - user avatar  → navigates to ProfileScreen
///
/// When [isSearching] is true, the title area becomes a live search field.
class PeersAppBar extends StatelessWidget implements PreferredSizeWidget {
  final bool isSearching;
  final TextEditingController searchController;
  final VoidCallback onSearchOpen;
  final VoidCallback onSearchClose;
  final ValueChanged<String> onSearchChanged;

  const PeersAppBar({
    super.key,
    required this.isSearching,
    required this.searchController,
    required this.onSearchOpen,
    required this.onSearchClose,
    required this.onSearchChanged,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return SharedAppBar(
      useRoundedCorners: false,
      automaticallyImplyLeading: false,
      centerTitle: false,
      isTransparent: true,
      title: isSearching ? _buildSearchField() : _buildTitle(),
      actions: isSearching ? null : _buildActions(context),
    );
  }

  // ── Normal title
  Widget _buildTitle() {
    return const Padding(
      padding: EdgeInsets.only(left: 4),
      child: Text(
        'My Peers',
        style: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: Color(0xFF0F172A),
          letterSpacing: -0.4,
        ),
      ),
    );
  }

  // ── Inline search field (Highlights pattern)
  Widget _buildSearchField() {
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          const Icon(
            Iconsax.search_normal_1,
            color: Colors.grey,
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: searchController,
              autofocus: true,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF1E293B),
              ),
              decoration: const InputDecoration(
                hintText: 'Search peers by name, city or industry',
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 8),
              ),
              onChanged: onSearchChanged,
            ),
          ),
          GestureDetector(
            onTap: onSearchClose,
            child: const Icon(Icons.close, color: Colors.grey, size: 18),
          ),
        ],
      ),
    );
  }

  // ── Normal action buttons
  List<Widget> _buildActions(BuildContext context) {
    return [
      // 🔍 Search
      IconButton(
        icon: const Icon(
          Iconsax.search_normal_1,
          color: Color(0xFF64748B),
          size: 20,
        ),
        onPressed: onSearchOpen,
      ),
      // 🏆 Leaderboard
      IconButton(
        icon: const Icon(
          Iconsax.cup,
          color: Color(0xFFF97316),
          size: 20,
        ),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const LeaderboardScreen(),
            ),
          );
        },
      ),
      const SizedBox(width: 4),
      // 👤 User avatar
      _UserAvatarButton(),
      const SizedBox(width: 8),
    ];
  }
}

/// Small avatar button in the AppBar that navigates to own ProfileScreen.
class _UserAvatarButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProfileBloc, ProfileState>(
      builder: (context, state) {
        String avatarUrl = '';
        String name = 'U';
        if (state is ProfileSuccess) {
          avatarUrl = state.profile.avatar;
          name = state.profile.fullName;
        }

        final resolvedUrl = MediaUrlUtils.resolveMediaUrl(avatarUrl);
        final hasImage =
            resolvedUrl.isNotEmpty &&
            !resolvedUrl.contains('peersuser.png') &&
            (resolvedUrl.startsWith('http') ||
                resolvedUrl.startsWith('assets/'));

        String initials = '?';
        if (name.isNotEmpty) {
          final parts = name.trim().split(RegExp(r'\s+'));
          initials =
              parts.length > 1
                  ? (parts[0][0] + parts[parts.length - 1][0]).toUpperCase()
                  : parts[0][0].toUpperCase();
        }

        return GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const ProfileScreen(isOwnProfile: true),
              ),
            );
          },
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: const Color(0xFFEEF2FF),
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xFF6366F1).withValues(alpha: 0.3),
                width: 1.5,
              ),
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
                        color: Color(0xFF6366F1),
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  )
                : null,
          ),
        );
      },
    );
  }
}
