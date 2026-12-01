import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:unity_app/features/home/presentation/widgets/feed_cards/theme/timeline_card_theme.dart';

/// Wave 2 - Widget 06: 1-Tap Quick Pulse Poll (`L7 Tap Choice`)
/// Interactive community poll widget that allows 1-tap voting with immediate
/// visual feedback, animated percentage progress bars, and circle sharing.
class QuickPulsePollFeedCard extends StatefulWidget {
  final String pollId;
  final String question;
  final List<String> options;
  final List<int>? initialVotes;
  final int totalVotes;
  final String deadlineText;
  final ValueChanged<int>? onVoted;

  const QuickPulsePollFeedCard({
    super.key,
    required this.pollId,
    required this.question,
    required this.options,
    this.initialVotes,
    this.totalVotes = 0,
    this.deadlineText = 'Active Community Poll',
    this.onVoted,
  });

  @override
  State<QuickPulsePollFeedCard> createState() => _QuickPulsePollFeedCardState();
}

class _QuickPulsePollFeedCardState extends State<QuickPulsePollFeedCard> {
  int? _selectedOptionIndex;
  bool _hasVoted = false;
  late List<int> _voteCounts;
  late int _totalVotes;

  @override
  void initState() {
    super.initState();
    if (widget.initialVotes != null &&
        widget.initialVotes!.length == widget.options.length) {
      _voteCounts = List<int>.from(widget.initialVotes!);
    } else {
      _voteCounts = List<int>.filled(widget.options.length, 0);
    }
    _totalVotes = _voteCounts.fold(0, (sum, count) => sum + count);
  }

  void _vote(int index) {
    if (_hasVoted) return;
    setState(() {
      _selectedOptionIndex = index;
      _hasVoted = true;
      _voteCounts[index] += 1;
      _totalVotes += 1;
    });
    if (widget.onVoted != null) {
      widget.onVoted!(index);
    }
  }

  void _sharePoll() {
    final text =
        'Quick Peer Pulse: "${widget.question}"\n'
        'Vote now on the PeersGlobal Unity App and see what peer business owners are prioritizing!';
    SharePlus.instance.share(ShareParams(text: text));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: TimelineCardTheme.cardMargin,
      decoration: TimelineCardTheme.standardCardDecoration,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: TimelineCardTheme.actionBlue.withOpacity(0.08),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.poll_rounded,
                    size: 18,
                    color: TimelineCardTheme.actionBlue,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'COMMUNITY PULSE',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          color: TimelineCardTheme.actionBlue,
                        ),
                      ),
                      Text(
                        '1-Tap Quick Poll · Instant Insights',
                        style: TimelineCardTheme.captionStyle.copyWith(
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _sharePoll,
                  icon: const Icon(
                    Icons.share_outlined,
                    size: 20,
                    color: TimelineCardTheme.textSecondary,
                  ),
                  tooltip: 'Share Poll',
                ),
              ],
            ),
          ),

          // Question Text
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Text(
              widget.question,
              style: TimelineCardTheme.titleLarge.copyWith(
                fontSize: 16,
                height: 1.35,
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Options List
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: List.generate(widget.options.length, (index) {
                final optionText = widget.options[index];
                final isSelected = _selectedOptionIndex == index;
                final voteCount = _voteCounts[index];
                final percentage = _totalVotes > 0
                    ? (voteCount / _totalVotes)
                    : 0.0;
                final percentageInt = (percentage * 100).round();

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    onTap: () => _vote(index),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? TimelineCardTheme.actionBlue.withOpacity(0.06)
                            : TimelineCardTheme.feedMist.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? TimelineCardTheme.actionBlue
                              : TimelineCardTheme.feedMist,
                          width: isSelected ? 1.5 : 1.0,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        children: [
                          // Percentage Progress Fill (Visible once voted)
                          if (_hasVoted)
                            AnimatedFractionallySizedBox(
                              duration: const Duration(milliseconds: 500),
                              curve: Curves.easeOutCubic,
                              widthFactor: percentage.clamp(0.0, 1.0),
                              child: Container(
                                color: isSelected
                                    ? TimelineCardTheme.actionBlue.withOpacity(
                                        0.18,
                                      )
                                    : TimelineCardTheme.feedMist.withOpacity(
                                        0.6,
                                      ),
                              ),
                            ),

                          // Option Text & Percent
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: Row(
                              children: [
                                if (isSelected)
                                  const Padding(
                                    padding: EdgeInsets.only(right: 8),
                                    child: Icon(
                                      Icons.check_circle_rounded,
                                      size: 18,
                                      color: TimelineCardTheme.actionBlue,
                                    ),
                                  ),
                                Expanded(
                                  child: Text(
                                    optionText,
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 13,
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: isSelected
                                          ? TimelineCardTheme.navy
                                          : TimelineCardTheme.textPrimary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (_hasVoted)
                                  Text(
                                    '$percentageInt%',
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: isSelected
                                          ? TimelineCardTheme.actionBlue
                                          : TimelineCardTheme.textSecondary,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),

          // Footer info
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Row(
              children: [
                const Icon(
                  Icons.people_outline_rounded,
                  size: 16,
                  color: TimelineCardTheme.textSecondary,
                ),
                const SizedBox(width: 6),
                Text(
                  '$_totalVotes Peers voted · ${widget.deadlineText}',
                  style: TimelineCardTheme.captionStyle,
                ),
                const Spacer(),
                if (_hasVoted)
                  const Text(
                    'Vote Recorded',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: TimelineCardTheme.actionBlue,
                    ),
                  )
                else
                  const Text(
                    'Tap to Vote',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: TimelineCardTheme.actionBlue,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
