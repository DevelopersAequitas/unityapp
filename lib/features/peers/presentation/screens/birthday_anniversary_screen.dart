// cspell:ignore iconsax
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:intl/intl.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:unity/models/connection_model.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/screen/chat_screen.dart';
import 'package:unity/models/chat_models.dart';
import 'package:unity/services/connection_service.dart';

enum CelebrationFilter { today, upcoming }

class PeerCelebration {
  final ConnectionModel connection;
  final DateTime date;
  final bool isToday;
  final String? subLabel;

  PeerCelebration({
    required this.connection,
    required this.date,
    required this.isToday,
    this.subLabel,
  });
}

class BirthdayAnniversaryScreen extends StatefulWidget {
  const BirthdayAnniversaryScreen({super.key});

  @override
  State<BirthdayAnniversaryScreen> createState() => _BirthdayAnniversaryScreenState();
}

class _BirthdayAnniversaryScreenState extends State<BirthdayAnniversaryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  CelebrationFilter _selectedFilter = CelebrationFilter.today;
  final ConnectionService _connectionService = ConnectionService();

  bool _isLoading = true;
  String? _error;
  List<PeerCelebration> _birthdays = [];
  List<PeerCelebration> _anniversaries = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _fetchCelebrations();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchCelebrations() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        _connectionService.getPeerBirthdays(period: 30, perPage: 100),
        _connectionService.getPeerAnniversaries(period: 30, perPage: 100),
      ]);

      final birthdaysResponse = results[0];
      final anniversariesResponse = results[1];

      final List<PeerCelebration> bList = [];
      if (birthdaysResponse['success'] == true && birthdaysResponse['data'] != null) {
        final dataMap = birthdaysResponse['data'];
        
        // Parse today birthdays
        final todayList = dataMap['today_birthdays'] as List?;
        if (todayList != null) {
          for (final item in todayList) {
            bList.add(_parseBirthdayItem(item, isToday: true));
          }
        }

        // Parse upcoming birthdays
        final upcomingMap = dataMap['upcoming_birthdays'];
        if (upcomingMap is Map && upcomingMap['data'] is List) {
          final upcomingList = upcomingMap['data'] as List;
          for (final item in upcomingList) {
            bList.add(_parseBirthdayItem(item, isToday: false));
          }
        }
      }

      final List<PeerCelebration> aList = [];
      if (anniversariesResponse['success'] == true && anniversariesResponse['data'] != null) {
        final dataMap = anniversariesResponse['data'];
        
        // Parse today anniversaries
        final todayList = dataMap['today_anniversaries'] as List?;
        if (todayList != null) {
          for (final item in todayList) {
            aList.add(_parseAnniversaryItem(item, isToday: true));
          }
        }

        // Parse upcoming anniversaries
        final upcomingMap = dataMap['upcoming_anniversaries'];
        if (upcomingMap is Map && upcomingMap['data'] is List) {
          final upcomingList = upcomingMap['data'] as List;
          for (final item in upcomingList) {
            aList.add(_parseAnniversaryItem(item, isToday: false));
          }
        }
      }

      if (!mounted) return;
      setState(() {
        _birthdays = bList;
        _anniversaries = aList;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  PeerCelebration _parseBirthdayItem(dynamic item, {required bool isToday}) {
    final map = item as Map<String, dynamic>;
    final id = map['id']?.toString() ?? '';
    final name = map['name']?.toString() ?? '';
    final company = map['company_name']?.toString();
    final city = map['city']?.toString();
    final avatar = map['profile_photo_image']?.toString() ?? '';
    
    final dobStr = map['upcoming_date'] ?? map['dob'];
    final dob = dobStr != null ? DateTime.tryParse(dobStr.toString()) : DateTime.now();
    
    const String? subLabel = null;

    return PeerCelebration(
      connection: ConnectionModel(
        id: id,
        name: name,
        avatar: avatar,
        company: company,
        description: city,
        category: map['level4_category']?.toString() ?? map['category']?.toString(),
        isVerified: map['is_verified'] == true || map['is_verified_peer'] == true,
      ),
      date: dob ?? DateTime.now(),
      isToday: isToday,
      subLabel: subLabel,
    );
  }

  PeerCelebration _parseAnniversaryItem(dynamic item, {required bool isToday}) {
    final map = item as Map<String, dynamic>;
    final id = map['id']?.toString() ?? '';
    final name = map['name']?.toString() ?? '';
    final company = map['company_name']?.toString();
    final city = map['city']?.toString();
    final avatar = map['profile_photo_image']?.toString() ?? '';
    
    final anniversaryStr = map['upcoming_date'] ?? map['anniversary_date'];
    final anniversary = anniversaryStr != null ? DateTime.tryParse(anniversaryStr.toString()) : DateTime.now();
    
    final anniversaryType = map['anniversary_type']?.toString();

    return PeerCelebration(
      connection: ConnectionModel(
        id: id,
        name: name,
        avatar: avatar,
        company: company,
        description: city,
        category: map['level4_category']?.toString() ?? map['category']?.toString(),
        isVerified: map['is_verified'] == true || map['is_verified_peer'] == true,
      ),
      date: anniversary ?? DateTime.now(),
      isToday: isToday,
      subLabel: anniversaryType,
    );
  }

  Future<void> _wishViaChat(BuildContext context, ConnectionModel peer, bool isBirthday) async {
    final name = peer.name;
    final message = isBirthday
        ? 'Happy Birthday, $name! \u{1F389} Wishing you a year of immense growth, success, and happiness in your personal and business journey! \u{1F382}\u{1F381}'
        : 'Happy Wedding Anniversary, $name! \u{1F48D}\u{2764} Wishing you both a lifetime of love, happiness, and togetherness! \u{1F388}\u{1F942}';

    try {
      final chatService = ChatService();
      Chat chat;
      try {
        chat = await chatService.createOrGetChatWithUser(peer.id);
      } catch (_) {
        await Future.delayed(const Duration(milliseconds: 500));
        chat = await chatService.createOrGetChatWithUser(peer.id);
      }

      if (chat.otherUser != null) {
        chat = chat.copyWith(
          otherUser: chat.otherUser!.copyWith(
            profilePhotoUrl: peer.avatar.isNotEmpty ? peer.avatar : chat.otherUser!.profilePhotoUrl,
            displayName: peer.name.isNotEmpty ? peer.name : chat.otherUser!.displayName,
          ),
        );
      } else {
        chat = chat.copyWith(
          otherUser: ChatUser(
            id: peer.id,
            displayName: peer.name,
            profilePhotoUrl: peer.avatar,
          ),
        );
      }

      if (context.mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ChatScreen(
              chat: chat,
              initialMessage: message,
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open chat: $e')),
        );
      }
    }
  }

  Widget _buildFilterSelector() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          _buildFilterPill('Today', CelebrationFilter.today),
          const SizedBox(width: 12),
          _buildFilterPill('Upcoming', CelebrationFilter.upcoming),
        ],
      ),
    );
  }

  Widget _buildFilterPill(String label, CelebrationFilter filter) {
    final isSelected = _selectedFilter == filter;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedFilter = filter;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColor.primary : Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: isSelected ? AppColor.primary : Colors.grey.shade200,
            width: 1.5,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColor.primary.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: AppTypography.bodyMedium.bold.copyWith(
            color: isSelected ? Colors.white : Colors.grey.shade700,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: AppColor.screenGradient,
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: SharedAppBar(
          titleText: 'Celebrations',
          isTransparent: true,
          useRoundedCorners: false,
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(48),
            child: TabBar(
              controller: _tabController,
              indicatorColor: AppColor.primary,
              indicatorWeight: 3,
              labelColor: AppColor.primary,
              unselectedLabelColor: Colors.grey.shade600,
              labelStyle: AppTypography.bodyMedium.bold,
              unselectedLabelStyle: AppTypography.bodyMedium,
              tabs: const [
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Iconsax.cake, size: 18),
                      SizedBox(width: 8),
                      Text('Birthday'),
                    ],
                  ),
                ),
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Iconsax.gift, size: 18),
                      SizedBox(width: 8),
                      Text('Anniversary'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.error_outline, size: 48, color: Colors.red.shade400),
                          const SizedBox(height: 16),
                          Text(
                            'Failed to load celebrations',
                            style: AppTypography.bodyLarge.bold,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _error!,
                            style: AppTypography.bodySmall.withColor(Colors.grey.shade600),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColor.primary,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                            ),
                            onPressed: _fetchCelebrations,
                            child: Text(
                              'Retry',
                              style: AppTypography.bodyMedium.bold.withColor(Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : (_birthdays.isEmpty && _anniversaries.isEmpty)
                    ? _buildEmptyState()
                    : TabBarView(
                        controller: _tabController,
                        children: [
                          _buildCelebrationsTab(
                            context,
                            _birthdays,
                            isBirthdayTab: true,
                          ),
                          _buildCelebrationsTab(
                            context,
                            _anniversaries,
                            isBirthdayTab: false,
                          ),
                        ],
                      ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColor.primaryUltraLight,
                shape: BoxShape.circle,
              ),
              child: Icon(Iconsax.gift, size: 64, color: AppColor.primary),
            ),
            const SizedBox(height: 24),
            Text(
              'No Celebrations Yet',
              style: AppTypography.headingLarge.bold,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Connect with peers in your community to view and celebrate their special milestones.',
              style: AppTypography.body.withColor(Colors.grey.shade600),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    ).animate().fade(duration: 400.ms).scale(delay: 100.ms);
  }

  Widget _buildCelebrationsTab(
    BuildContext context,
    List<PeerCelebration> celebrations, {
    required bool isBirthdayTab,
  }) {
    final List<PeerCelebration> filteredList;
    if (_selectedFilter == CelebrationFilter.today) {
      filteredList = celebrations.where((c) => c.isToday).toList();
    } else {
      filteredList = celebrations.where((c) => !c.isToday).toList();
      filteredList.sort((a, b) => a.date.compareTo(b.date));
    }

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(16.0),
      children: [
        _buildFilterSelector(),
        if (filteredList.isEmpty) ...[
          const SizedBox(height: 48),
          Center(
            child: Text(
              _selectedFilter == CelebrationFilter.today
                  ? 'No celebrations today.'
                  : 'No upcoming celebrations.',
              style: AppTypography.body.withColor(Colors.grey.shade500),
            ),
          ),
        ] else ...[
          Text(
            _selectedFilter == CelebrationFilter.today
                ? 'TODAY\'S CELEBRATIONS'
                : 'UPCOMING CELEBRATIONS',
            style: AppTypography.titleSmall.bold.withColor(AppColor.primary),
          ),
          const SizedBox(height: 12),
          ...filteredList.map((c) {
            if (c.isToday) {
              return _buildTodayCard(context, c, isBirthdayTab);
            } else {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10.0),
                child: _buildUpcomingRow(context, c, isBirthdayTab),
              );
            }
          }),
        ],
      ],
    );
  }

  Widget _buildTodayCard(
    BuildContext context,
    PeerCelebration c,
    bool isBirthday,
  ) {
    final conn = c.connection;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColor.primary.withValues(alpha: 0.08),
            AppColor.primaryLight.withValues(alpha: 0.03),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColor.primary.withValues(alpha: 0.15), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppColor.primary.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Row(
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColor.primary, width: 2),
                      ),
                      child: ClipOval(
                        child: conn.avatar.isNotEmpty
                            ? Image.network(
                                conn.avatar,
                                fit: BoxFit.cover,
                                errorBuilder: (ctx, err, stackTrace) => _buildAvatarPlaceholder(conn.name),
                              )
                            : _buildAvatarPlaceholder(conn.name),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppColor.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        child: Icon(
                          isBirthday ? Iconsax.cake : Iconsax.gift,
                          size: 12,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        conn.name,
                        style: AppTypography.bodyLarge.bold.copyWith(color: AppColor.secondary),
                      ),
                      const SizedBox(height: 4),
                      if (conn.position != null || conn.company != null)
                        Text(
                          '${conn.position ?? ''}${conn.position != null && conn.company != null ? ' @ ' : ''}${conn.company ?? ''}',
                          style: AppTypography.bodySmall.withColor(Colors.grey.shade600),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColor.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          isBirthday
                              ? 'Celebrating Birthday Today! \u{1F382}'
                              : 'Celebrating Anniversary Today! \u{1F48D}${c.subLabel != null ? ' (${c.subLabel})' : ''}',
                          style: AppTypography.bodySmall.bold.withColor(AppColor.primary),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14.0),
              child: Divider(color: Colors.black12, height: 1),
            ),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.primary,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Iconsax.message, color: Colors.white, size: 18),
                label: Text(
                  'Wish in Chat',
                  style: AppTypography.bodyMedium.bold.withColor(Colors.white),
                ),
                onPressed: () => _wishViaChat(context, conn, isBirthday),
              ),
            ),
          ],
        ),
      ),
    ).animate().fade(duration: 400.ms).slideY(begin: 0.1, curve: Curves.easeOutQuad);
  }

  Widget _buildUpcomingRow(
    BuildContext context,
    PeerCelebration c,
    bool isBirthday,
  ) {
    final conn = c.connection;
    final targetDate = c.date;
    final dateStr = DateFormat('dd MMM').format(targetDate);

    final now = DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);
    final targetDay = DateTime(targetDate.year, targetDate.month, targetDate.day);

    String labelStr = '';
    if (targetDay.isBefore(todayDate)) {
      final daysAgo = todayDate.difference(targetDay).inDays;
      labelStr = daysAgo == 1 ? 'Yesterday' : '$daysAgo days ago';
    } else if (targetDay.isAfter(todayDate)) {
      final daysAhead = targetDay.difference(todayDate).inDays;
      if (daysAhead == 1) {
        labelStr = 'Tomorrow';
      } else {
        labelStr = 'In $daysAhead days';
      }
    } else {
      labelStr = 'Today';
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          radius: 24,
          backgroundColor: Colors.grey.shade100,
          child: ClipOval(
            child: conn.avatar.isNotEmpty
                ? Image.network(
                    conn.avatar,
                    fit: BoxFit.cover,
                    errorBuilder: (ctx, err, stackTrace) => _buildAvatarPlaceholder(conn.name),
                  )
                : _buildAvatarPlaceholder(conn.name),
          ),
        ),
        title: Text(
          conn.name,
          style: AppTypography.bodyMedium.bold,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (conn.company != null)
              Text(
                conn.company!,
                style: AppTypography.bodySmall.withColor(Colors.grey.shade500),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(isBirthday ? Iconsax.cake : Iconsax.gift, size: 14, color: AppColor.primary),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    '$dateStr \u{2022} $labelStr${c.subLabel != null ? ' \u{2022} ${c.subLabel}' : ''}',
                    style: AppTypography.bodySmall.bold.withColor(AppColor.primary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
        trailing: IconButton(
          icon: Icon(Iconsax.message, color: AppColor.primary, size: 22),
          onPressed: () => _wishViaChat(context, conn, isBirthday),
        ),
      ),
    ).animate().fade(duration: 300.ms);
  }

  Widget _buildAvatarPlaceholder(String name) {
    final initials = name.trim().split(RegExp(r'\s+')).map((s) => s.isEmpty ? '' : s[0]).join().toUpperCase();
    return Container(
      color: AppColor.primaryUltraLight,
      alignment: Alignment.center,
      child: Text(
        initials.length > 2 ? initials.substring(0, 2) : initials,
        style: AppTypography.bodyMedium.bold.withColor(AppColor.primary),
      ),
    );
  }
}
