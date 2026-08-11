import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/impact/data/models/last_month_activity_model.dart';
import 'package:unity/features/impact/presentation/bloc/last_month_activity_bloc.dart';
import 'package:unity/features/impact/presentation/bloc/last_month_activity_event.dart';
import 'package:unity/features/impact/presentation/bloc/last_month_activity_state.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/constants/app_assets.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/features/requirements/presentation/screens/requirement_detail_screen.dart';
import 'package:unity/widgets/peer_details_tile.dart';
import 'package:unity/services/members_cache_service.dart';
import 'package:unity/features/p2p_meetings/presentation/screens/p2p_meetings_screen.dart';
import 'package:unity/screen/business_deals_screen.dart';
import 'package:unity/screen/referrals_screen.dart';
import 'package:unity/features/testimonials/presentation/screens/testimonials_screen.dart';
import 'package:unity/screen/register_visitor_history_screen.dart';
import 'package:unity/screen/recommend_peer_history_screen.dart';
import 'package:unity/features/requirements/presentation/screens/my_requirements_screen.dart';
import 'package:unity/screen/life_impact_history_screen.dart';

class LastMonthActivityScreen extends StatefulWidget {
  const LastMonthActivityScreen({super.key});

  @override
  State<LastMonthActivityScreen> createState() => _LastMonthActivityScreenState();
}

class _LastMonthActivityScreenState extends State<LastMonthActivityScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isGeneratingPdf = false;
  bool _isGeneratingCard = false;
  final GlobalKey _cardKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    context.read<LastMonthActivityBloc>().add(FetchLastMonthActivity());
    _loadMembersCache();
  }

  Future<void> _loadMembersCache() async {
    try {
      await MembersCacheService.instance.getMembers();
      if (mounted) {
        setState(() {});
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String _compileScriptText(LastMonthActivityData data) {
    final buffer = StringBuffer();
    buffer.writeln("Hello Peers,");
    buffer.writeln("Through Peers Global platform last month I have connected to:");

    // 1. P2P Meetings
    final p2p = data.activities['p2p_meetings'];
    if (p2p != null && p2p.count > 0) {
      buffer.writeln("- Peer to Peer Meetings with: ${p2p.displayText}");
    } else {
      buffer.writeln("- No new Peer to Peer Meetings.");
    }

    // 2. Business Deals Received
    final deals = data.activities['business_deals_received'];
    if (deals != null && deals.count > 0) {
      buffer.writeln("- Got business deals from: ${deals.displayText}");
    }

    // 3. Referrals Given
    final referrals = data.activities['referrals_given'];
    if (referrals != null && referrals.count > 0) {
      buffer.writeln("- Helped connecting people and resources to: ${referrals.displayText}");
    }

    // 4. Testimonials Given
    final testimonials = data.activities['testimonials_given'];
    if (testimonials != null && testimonials.count > 0) {
      buffer.writeln("- Testimonials given to: ${testimonials.displayText}");
    }

    // 5. Registered Visitors
    final visitors = data.activities['registered_visitors'];
    if (visitors != null && visitors.count > 0) {
      buffer.writeln("- Registered visitors: ${visitors.displayText}");
    }

    // 6. Recommended Peers
    final recommended = data.activities['recommended_peers'];
    if (recommended != null && recommended.count > 0) {
      buffer.writeln("- Invited friends to join Peers Global: ${recommended.displayText}");
    }

    // 7. Listed Requirements
    final reqs = data.activities['listed_requirements'];
    if (reqs != null && reqs.count > 0) {
      buffer.writeln("- And I am looking to: ${reqs.displayText}");
    }

    // 8. Success Story
    final story = data.activities['success_story'];
    if (story != null && (story.displayText.isNotEmpty || story.items.isNotEmpty)) {
      final storyText = story.displayText.isNotEmpty
          ? story.displayText
          : (story.items.first.description ?? story.items.first.title ?? '');
      buffer.writeln("\nI have a collaboration/Success Story to share:\n\"$storyText\"");
    }

    return buffer.toString().trim();
  }

  Future<void> _copyToClipboard(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      AppSnackBar.show(
        context,
        message: 'Script copied to clipboard!',
        type: SnackBarType.success,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: SharedAppBar(
        titleText: 'Last Month Activity',
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColor.primary,
          unselectedLabelColor: AppColor.textSecondary,
          indicatorColor: AppColor.primary,
          indicatorWeight: 3.0,
          labelStyle: AppTypography.bodyMedium.bold,
          unselectedLabelStyle: AppTypography.bodyMedium,
          tabs: const [
            Tab(text: 'My Monthly Script'),
            Tab(text: 'Detailed Breakdown'),
          ],
        ),
      ),
      body: BlocConsumer<LastMonthActivityBloc, LastMonthActivityState>(
        listener: (context, state) {
          if (state is LastMonthActivityError) {
            AppSnackBar.showError(context, state.message);
          }
        },
        builder: (context, state) {
          if (state is LastMonthActivityLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is LastMonthActivityLoaded) {
            final data = state.activityModel.data;
            final compiledScript = _compileScriptText(data);

            return TabBarView(
              controller: _tabController,
              children: [
                // TAB 1: Script visual card with actions
                RefreshIndicator(
                  onRefresh: () async {
                    context.read<LastMonthActivityBloc>().add(FetchLastMonthActivity());
                  },
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        RepaintBoundary(
                          key: _cardKey,
                          child: _buildScriptCard(data),
                        ),
                        const SizedBox(height: 24),
                        if (_isGeneratingPdf || _isGeneratingCard)
                          const CircularProgressIndicator()
                        else
                          _buildActionButtons(data, compiledScript),
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),

                // TAB 2: List breakdown of exact names and details
                RefreshIndicator(
                  onRefresh: () async {
                    context.read<LastMonthActivityBloc>().add(FetchLastMonthActivity());
                  },
                  child: _buildDetailedBreakdownTab(data),
                ),
              ],
            );
          }

          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Failed to load activity summary.'),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    context.read<LastMonthActivityBloc>().add(FetchLastMonthActivity());
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildScriptCard(LastMonthActivityData data) {
    final dateStr = _formatPeriodDate(data.period);

    final p2p = data.activities['p2p_meetings'];
    final deals = data.activities['business_deals_received'];
    final referrals = data.activities['referrals_given'];
    final testimonials = data.activities['testimonials_given'];
    final visitors = data.activities['registered_visitors'];
    final recommended = data.activities['recommended_peers'];
    final reqs = data.activities['listed_requirements'];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(color: AppColor.borderLight, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'MONTHLY PEER PERFORMANCE',
                  style: AppTypography.bodySmall.bold.copyWith(
                    color: AppColor.primary,
                    letterSpacing: 1.0,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                dateStr,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColor.textTertiary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'Hello Peers,',
            style: AppTypography.h3.bold.withColor(AppColor.textHeading),
          ),
          
          _buildScriptSection(
            intro: 'Through Peers Global platform last month I have connected to',
            value: p2p?.displayText,
          ),
          _buildScriptSection(
            intro: 'I have got business deals from',
            value: deals?.displayText,
          ),
          _buildScriptSection(
            intro: 'I have helped connecting people and resources to',
            value: referrals?.displayText,
          ),
          _buildScriptSection(
            intro: 'I want to thank',
            value: testimonials?.displayText,
          ),
          _buildScriptSection(
            intro: 'I have registered total visitors',
            value: visitors?.displayText,
          ),
          _buildScriptSection(
            intro: 'I have invited friends to join Peers Global',
            value: recommended?.displayText,
          ),
          _buildScriptSection(
            intro: 'And I am looking to',
            value: reqs?.displayText,
          ),
          
          finalStoryWidget(data),
          
          const SizedBox(height: 32),
          Align(
            alignment: Alignment.bottomRight,
            child: Text(
              '- Peers Global Network',
              style: AppTypography.bodyMedium.italic.copyWith(
                color: AppColor.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget finalStoryWidget(LastMonthActivityData data) {
    final story = data.activities['success_story'];
    if (story == null) return const SizedBox.shrink();

    String storyText = '';
    if (story.displayText.isNotEmpty) {
      storyText = story.displayText;
    } else if (story.items.isNotEmpty) {
      final item = story.items.first;
      storyText = "${item.title ?? ''}: ${item.description ?? ''}";
    }

    if (storyText.isEmpty) return const SizedBox.shrink();

    return _buildScriptSection(
      intro: 'I have a collaboration or Success Story',
      value: storyText,
    );
  }

  Widget _buildScriptSection({
    required String intro,
    required String? value,
  }) {
    if (value == null || value.trim().isEmpty) return const SizedBox.shrink();
    final cleanValue = value.trim().endsWith('.') ? value.trim() : '${value.trim()}.';
    return Padding(
      padding: const EdgeInsets.only(top: 16.0),
      child: Text(
        '${intro.trim()} $cleanValue',
        style: AppTypography.bodyLarge.copyWith(
          color: AppColor.textPrimary,
          height: 1.8,
        ),
      ),
    );
  }

  Widget _buildActionButtons(LastMonthActivityData data, String compiledScript) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _generateAndSharePdf(data),
                icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                label: const Text(
                  'Share PDF',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _generateAndShareCard,
                icon: const Icon(Icons.image_outlined, size: 18),
                label: const Text(
                  'Share Image',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColor.primary,
                  side: BorderSide(color: AppColor.primary),
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: TextButton.icon(
            onPressed: () => _copyToClipboard(compiledScript),
            icon: const Icon(Icons.copy),
            label: const Text('Copy Script Text'),
            style: TextButton.styleFrom(
              foregroundColor: AppColor.textSecondary,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),
      ],
    );
  }

  Map<String, dynamic> _getCombinedPeer(ActivityItem item) {
    final Map<String, dynamic> peer = MembersCacheService.instance.cachedMembers.firstWhere(
      (m) {
        final memberId = m['id']?.toString() ?? '';
        final userId = m['user_id']?.toString() ?? '';
        final nestedId = (m['user'] is Map) ? m['user']['id']?.toString() ?? '' : '';
        return (item.peerId != null && item.peerId!.isNotEmpty) &&
            (memberId == item.peerId || userId == item.peerId || nestedId == item.peerId);
      },
      orElse: () => <String, dynamic>{},
    );

    final combined = Map<String, dynamic>.from(peer);
    if (combined['id'] == null && item.peerId != null) {
      combined['id'] = item.peerId;
    }
    if ((combined['display_name'] == null || combined['display_name'].toString().isEmpty) && item.displayName != 'N/A') {
      combined['display_name'] = item.displayName;
    }
    if ((combined['company_name'] == null || combined['company_name'].toString().isEmpty) && item.companyName != null) {
      combined['company_name'] = item.companyName;
    }
    return combined;
  }

  Widget _buildPeerItem(
    ActivityItem item, {
    required Widget action,
    Widget? bottomContent,
    required VoidCallback onTap,
  }) {
    if (item.peerId == null || item.peerId!.isEmpty) {
      return ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(item.displayName, style: AppTypography.bodyMedium.bold, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (item.companyName != null && item.companyName!.isNotEmpty) ...[
              Text(item.companyName!, style: AppTypography.bodySmall.copyWith(color: AppColor.textSecondary)),
              const SizedBox(height: 2),
            ],
            if (bottomContent != null) bottomContent,
          ],
        ),
        trailing: action,
        onTap: onTap,
      );
    }

    final combined = _getCombinedPeer(item);

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColor.borderLight.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PeerDetailsTile(
            member: combined,
            showActionOnRight: true,
            action: action,
            onTap: onTap,
          ),
          if (bottomContent != null)
            Padding(
              padding: const EdgeInsets.only(left: 16, right: 16, bottom: 12),
              child: bottomContent,
            ),
        ],
      ),
    );
  }

  Widget _buildDetailedBreakdownTab(LastMonthActivityData data) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16.0),
      children: [
        _buildBreakdownCard(
          title: 'Peer-to-Peer Meetings',
          icon: Iconsax.calendar_2,
          category: data.activities['p2p_meetings'],
          itemBuilder: (item) => _buildPeerItem(
            item,
            action: Icon(Iconsax.arrow_right, size: 16, color: AppColor.primary),
            bottomContent: Text('Meeting Date: ${item.date ?? "N/A"}', style: AppTypography.caption),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const P2PMeetingsScreen(),
                ),
              );
            },
          ),
        ),
        _buildBreakdownCard(
          title: 'Business Deals Received',
          icon: Iconsax.card_receive,
          category: data.activities['business_deals_received'],
          itemBuilder: (item) => _buildPeerItem(
            item,
            action: Text(
              item.amount != null
                  ? NumberFormat.currency(symbol: '₹', decimalDigits: 0).format(item.amount)
                  : 'N/A',
              style: AppTypography.bodyMedium.bold.withColor(AppColor.primary),
            ),
            bottomContent: Text('Received Date: ${item.date ?? "N/A"}', style: AppTypography.caption),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const BusinessDealsScreen(),
                ),
              );
            },
          ),
        ),
        _buildBreakdownCard(
          title: 'Referrals Given',
          icon: Iconsax.people,
          category: data.activities['referrals_given'],
          itemBuilder: (item) => _buildPeerItem(
            item,
            action: Text(item.date ?? '', style: AppTypography.caption),
            bottomContent: Text('Connected with: ${item.details ?? "N/A"}', style: AppTypography.bodySmall),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ReferralsScreen(),
                ),
              );
            },
          ),
        ),
        _buildBreakdownCard(
          title: 'Testimonials Given',
          icon: Iconsax.like_1,
          category: data.activities['testimonials_given'],
          itemBuilder: (item) => _buildPeerItem(
            item,
            action: const Icon(Iconsax.tick_circle5, color: Colors.green, size: 20),
            bottomContent: Text(item.description ?? 'Testimonial posted successfully', style: AppTypography.bodySmall),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const TestimonialsScreen(),
                ),
              );
            },
          ),
        ),
        _buildBreakdownCard(
          title: 'Registered Visitors',
          icon: Iconsax.profile_2user,
          category: data.activities['registered_visitors'],
          itemBuilder: (item) => _buildPeerItem(
            item,
            action: Text(item.date ?? '', style: AppTypography.caption),
            bottomContent: Text('Company: ${item.companyName ?? "Visitor"}', style: AppTypography.bodySmall),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const RegisterVisitorHistoryScreen(),
                ),
              );
            },
          ),
        ),
        _buildBreakdownCard(
          title: 'Recommended Peers',
          icon: Iconsax.user_add,
          category: data.activities['recommended_peers'],
          itemBuilder: (item) {
            final isJoined = item.status?.toLowerCase() == 'joined';
            final statusColor = isJoined ? Colors.green : Colors.orange;
            return _buildPeerItem(
              item,
              action: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  item.status ?? 'Sent',
                  style: AppTypography.bodySmall.bold.copyWith(color: statusColor),
                ),
              ),
              bottomContent: Text(item.email ?? 'Invitation link shared', style: AppTypography.bodySmall),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const RecommendPeerHistoryScreen(),
                  ),
                );
              },
            );
          },
        ),
        _buildBreakdownCard(
          title: 'My Requirements',
          icon: Iconsax.document_text,
          category: data.activities['listed_requirements'],
          itemBuilder: (item) => ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(item.displayName, style: AppTypography.bodyMedium.bold, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text('Listed on: ${item.date ?? "N/A"}', maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: Icon(Iconsax.arrow_right_3, size: 16, color: AppColor.primary),
            onTap: () {
              if (item.requirementId != null && item.requirementId!.isNotEmpty) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => RequirementDetailScreen(requirementId: item.requirementId!),
                  ),
                );
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const MyRequirementsScreen(),
                  ),
                );
              }
            },
          ),
        ),
        _buildBreakdownCard(
          title: 'Collaboration & Success Story',
          icon: Iconsax.ranking,
          category: data.activities['success_story'],
          itemBuilder: (item) => _buildPeerItem(
            item,
            action: Icon(Iconsax.arrow_right, size: 16, color: AppColor.primary),
            bottomContent: Text(item.description ?? '', style: AppTypography.bodySmall),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const LifeImpactHistoryScreen(),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildBreakdownCard({
    required String title,
    required IconData icon,
    required ActivityCategory? category,
    required Widget Function(ActivityItem) itemBuilder,
  }) {
    if (category == null || category.count == 0) {
      return const SizedBox.shrink();
    }

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColor.borderLight),
      ),
      child: ExpansionTile(
        leading: Icon(icon, color: AppColor.primary),
        title: Text(
          '$title (${category.count})',
          style: AppTypography.bodyLarge.bold,
        ),
        childrenPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: category.items.map(itemBuilder).toList(),
      ),
    );
  }

  String _formatPeriodDate(ActivityPeriod period) {
    final now = DateTime.now();
    final lastMonthDate = DateTime(now.year, now.month - 1);

    int year = period.year > 0 ? period.year : lastMonthDate.year;
    int monthNum = _monthNumberFromName(period.month);
    if (monthNum <= 0) {
      monthNum = lastMonthDate.month;
    }

    return DateFormat('MMMM yyyy').format(DateTime(year, monthNum));
  }

  int _monthNumberFromName(String name) {
    switch (name.toLowerCase()) {
      case 'january': return 1;
      case 'february': return 2;
      case 'march': return 3;
      case 'april': return 4;
      case 'may': return 5;
      case 'june': return 6;
      case 'july': return 7;
      case 'august': return 8;
      case 'september': return 9;
      case 'october': return 10;
      case 'november': return 11;
      case 'december': return 12;
      default: return DateTime.now().month;
    }
  }

  Future<void> _generateAndSharePdf(LastMonthActivityData data) async {
    setState(() => _isGeneratingPdf = true);
    try {
      final pdf = pw.Document();
      final user = data.user;
      final dateStr = _formatPeriodDate(data.period);

      final regularFont = pw.Font.ttf(
        await rootBundle.load("assets/fonts/Libre_Franklin/static/LibreFranklin-Regular.ttf"),
      );
      final boldFont = pw.Font.ttf(
        await rootBundle.load("assets/fonts/Libre_Franklin/static/LibreFranklin-Bold.ttf"),
      );
      final italicFont = pw.Font.ttf(
        await rootBundle
            .load("assets/fonts/Libre_Franklin/static/LibreFranklin-Italic.ttf")
            .catchError(
              (_) => rootBundle.load(
                "assets/fonts/Libre_Franklin/static/LibreFranklin-Regular.ttf",
              ),
            ),
      );

      final logoData = await rootBundle.load(AppAssets.peersGlobalLogo);
      final logoImage = pw.MemoryImage(logoData.buffer.asUint8List());

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          theme: pw.ThemeData.withFont(base: regularFont, bold: boldFont, italic: italicFont),
          build: (pw.Context context) {
            return pw.Padding(
              padding: const pw.EdgeInsets.symmetric(horizontal: 48, vertical: 60),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Image(logoImage, height: 45),
                      pw.Text(
                        dateStr,
                        style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 40),
                  pw.Text(
                    'Last Month Activity Script',
                    style: pw.TextStyle(
                      fontSize: 22,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.indigo900,
                    ),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Text(
                    'Hello Peers,',
                    style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 16),
                  pw.Text(
                    'Through Peers Global platform last month, ${user.displayName} (${user.businessName ?? "my business"}) connected to:',
                    style: const pw.TextStyle(fontSize: 12, height: 1.5),
                  ),
                  pw.SizedBox(height: 16),

                  // Content list in PDF
                  if (data.activities['p2p_meetings'] != null && data.activities['p2p_meetings']!.count > 0)
                    _pdfBullet('Peer-to-Peer Meetings with: ${data.activities['p2p_meetings']!.displayText}'),
                  if (data.activities['business_deals_received'] != null && data.activities['business_deals_received']!.count > 0)
                    _pdfBullet('Got business deals from: ${data.activities['business_deals_received']!.displayText}'),
                  if (data.activities['referrals_given'] != null && data.activities['referrals_given']!.count > 0)
                    _pdfBullet('Helped connecting people and resources to: ${data.activities['referrals_given']!.displayText}'),
                  if (data.activities['testimonials_given'] != null && data.activities['testimonials_given']!.count > 0)
                    _pdfBullet('Testimonials given to: ${data.activities['testimonials_given']!.displayText}'),
                  if (data.activities['registered_visitors'] != null && data.activities['registered_visitors']!.count > 0)
                    _pdfBullet('Registered visitors: ${data.activities['registered_visitors']!.displayText}'),
                  if (data.activities['recommended_peers'] != null && data.activities['recommended_peers']!.count > 0)
                    _pdfBullet('Invited friends to join Peers Global: ${data.activities['recommended_peers']!.displayText}'),
                  if (data.activities['listed_requirements'] != null && data.activities['listed_requirements']!.count > 0)
                    _pdfBullet('And looking to: ${data.activities['listed_requirements']!.displayText}'),

                  if (data.activities['success_story'] != null && data.activities['success_story']!.displayText.isNotEmpty) ...[
                    pw.SizedBox(height: 24),
                    pw.Text('Monthly Success Story:', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      '"${data.activities['success_story']!.displayText}"',
                      style: pw.TextStyle(fontSize: 11, font: italicFont),
                    ),
                  ],

                  pw.SizedBox(height: 48),
                  pw.Divider(color: PdfColors.grey300, thickness: 0.5),
                  pw.SizedBox(height: 16),
                  pw.Align(
                    alignment: pw.Alignment.bottomRight,
                    child: pw.Text(
                      '- ${user.displayName}${user.businessName != null && user.businessName!.isNotEmpty ? ", ${user.businessName}" : ""}',
                      style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo900),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );

      final output = await getTemporaryDirectory();
      final file = File(
        "${output.path}/Last_Month_Activity_${user.displayName.replaceAll(' ', '_')}.pdf",
      );
      await file.writeAsBytes(await pdf.save());

      await SharePlus.instance.share(
        ShareParams(
          text: 'My Peers Global Monthly Activity Report',
          files: [XFile(file.path)],
        ),
      );
    } catch (e) {
      if (mounted) AppSnackBar.showError(context, 'Error generating PDF: $e');
    } finally {
      if (mounted) setState(() => _isGeneratingPdf = false);
    }
  }

  pw.Widget _pdfBullet(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 8.0),
      child: pw.Bullet(
        text: text,
        style: const pw.TextStyle(fontSize: 11, height: 1.4),
      ),
    );
  }

  Future<void> _generateAndShareCard() async {
    setState(() => _isGeneratingCard = true);
    try {
      final boundary = _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;

      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final pngBytes = byteData?.buffer.asUint8List();

      if (pngBytes != null) {
        final output = await getTemporaryDirectory();
        final file = File(
          "${output.path}/Last_Month_Activity_${DateTime.now().millisecondsSinceEpoch}.png",
        );
        await file.writeAsBytes(pngBytes);
        await SharePlus.instance.share(
          ShareParams(
            text: 'My Peers Global Last Month Activity Report',
            files: [XFile(file.path)],
          ),
        );
      }
    } catch (e) {
      if (mounted) AppSnackBar.showError(context, 'Error sharing image: $e');
    } finally {
      if (mounted) setState(() => _isGeneratingCard = false);
    }
  }
}
