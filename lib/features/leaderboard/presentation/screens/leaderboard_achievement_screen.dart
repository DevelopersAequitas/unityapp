import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/leaderboard/data/repositories_impl/achievement_repository_impl.dart';
import 'package:unity/features/leaderboard/domain/entities/leaderboard_member.dart';
import 'package:unity/features/leaderboard/domain/usecases/share_achievement_usecase.dart';
import 'package:unity/features/leaderboard/presentation/bloc/achievement_bloc.dart';
import 'package:unity/features/leaderboard/presentation/widgets/achievement_header.dart';
import 'package:unity/features/leaderboard/presentation/widgets/achievement_avatar.dart';
import 'package:unity/features/leaderboard/presentation/widgets/achievement_rank_pill.dart';
import 'package:unity/features/leaderboard/presentation/widgets/achievement_coin_badge.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:iconsax/iconsax.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:unity/widgets/custom_button.dart';

class LeaderboardAchievementScreen extends StatelessWidget {
  final LeaderboardMember member;
  final GlobalKey _shareKey = GlobalKey();

  LeaderboardAchievementScreen({super.key, required this.member});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => AchievementBloc(
        shareUseCase: ShareAchievementUseCase(AchievementRepositoryImpl()),
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: _AchievementBody(member: member, shareKey: _shareKey),
      ),
    );
  }
}

class _AchievementBody extends StatelessWidget {
  final LeaderboardMember member;
  final GlobalKey shareKey;

  const _AchievementBody({required this.member, required this.shareKey});

  @override
  Widget build(BuildContext context) {
    final rank = member.rank;
    final rankColor = rank == 1 
        ? const Color(0xFFFFD700) 
        : (rank == 2 ? const Color(0xFFC0C0C0) : const Color(0xFFCD7F32));

    return Stack(
      children: [
        // Background Rays (Sunburst) - App Standard Soft Blue
        Positioned.fill(
          child: CustomPaint(
            painter: _SunburstPainter(
              color: AppColor.primary.withOpacity(0.03),
            ),
          ),
        ),

        RepaintBoundary(
          key: shareKey,
          child: Container(
            color: Colors.white,
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _SunburstPainter(
                      color: AppColor.primary.withOpacity(0.03),
                    ),
                  ),
                ),
                
                SafeArea(
                  child: Column(
                    children: [
                      const SizedBox(height: 40),
                      const AchievementHeader(),
                      const SizedBox(height: 20),
                      AchievementAvatar(
                        profilePhotoUrl: member.profilePhotoUrl,
                        displayName: member.displayName,
                        rank: rank,
                        rankColor: rankColor,
                      ),
                      
                      const SizedBox(height: 10),
                      
                      Expanded(
                        child: Stack(
                          alignment: Alignment.topCenter,
                          children: [
                            // 2. Angled Header Painter - Brand Blue
                            CustomPaint(
                              size: const Size(double.infinity, double.infinity),
                              painter: _AngledBackgroundPainter(
                                color: AppColor.primary,
                              ),
                            ),
                            
                            SingleChildScrollView(
                              child: Column(
                                children: [
                                  const SizedBox(height: 30),
                                  AchievementRankPill(rank: rank, rankColor: rankColor),
                                  
                                  const SizedBox(height: 30),
                                  Text(
                                    member.displayName,
                                    textAlign: TextAlign.center,
                                    style: AppTypography.headingLarge.bold.withColor(Colors.white),
                                  ).animate().fade(delay: 800.ms),
                                  
                                  const SizedBox(height: 15),
                                  // Diamond styled coins
                                  AchievementCoinBadge(coins: member.coinsBalance),
                                  
                                  const SizedBox(height: 50),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 40),
                                    child: _buildButtons(context),
                                  ),
                                  const SizedBox(height: 40),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        
        // Floating Close Button
        Positioned(
          top: 50,
          left: 20,
          child: IconButton(
            icon: const Icon(Iconsax.close_circle, color: AppColor.textSecondary, size: 30),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ).animate().fadeIn(delay: 1.5.seconds),
      ],
    );
  }

  Widget _buildButtons(BuildContext context) {
    return Column(
      children: [
        CustomButton(
          text: 'HOME',
          onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
          backgroundColor: Colors.white,
          textColor: AppColor.primary,
        ).animate().slideY(begin: 0.5, end: 0, delay: 1.2.seconds).fadeIn(),
        const SizedBox(height: 16),
        BlocConsumer<AchievementBloc, AchievementState>(
          listener: (context, state) {
            if (state is AchievementShareError) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(state.message)),
              );
            }
          },
          builder: (context, state) {
            return CustomButton(
              text: 'SHARE',
              onPressed: () {
                final boundary = shareKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
                if (boundary != null) {
                  context.read<AchievementBloc>().add(
                    ShareAchievementEvent(
                      boundary: boundary,
                      text: 'I just reached Rank ${member.rank} on the Unity Leaderboard!',
                    ),
                  );
                }
              },
              backgroundColor: AppColor.secondary,
              isLoading: state is AchievementSharing,
            );
          },
        ).animate().slideY(begin: 0.5, end: 0, delay: 1.4.seconds).fadeIn(),
      ],
    );
  }
}

class _SunburstPainter extends CustomPainter {
  final Color color;
  _SunburstPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    
    final center = Offset(size.width / 2, size.height * 0.25);
    final radius = size.height * 1.5;
    
    for (var i = 0; i < 24; i++) {
      if (i % 2 == 0) continue;
      final path = Path();
      final angle1 = (i * 15) * math.pi / 180;
      final angle2 = ((i + 1) * 15) * math.pi / 180;
      
      path.moveTo(center.dx, center.dy);
      path.lineTo(center.dx + radius * math.cos(angle1), center.dy + radius * math.sin(angle1));
      path.lineTo(center.dx + radius * math.cos(angle2), center.dy + radius * math.sin(angle2));
      path.close();
      canvas.drawPath(path, paint);
    }
  }
  @override bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _AngledBackgroundPainter extends CustomPainter {
  final Color color;
  _AngledBackgroundPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final path = Path();
    
    path.moveTo(0, 40);
    path.lineTo(size.width / 2, 0);
    path.lineTo(size.width, 40);
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    
    canvas.drawPath(path, paint);
    
    // Gold line on top
    final linePaint = Paint()
      ..color = Colors.white.withOpacity(0.3)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
      
    final linePath = Path();
    linePath.moveTo(0, 40);
    linePath.lineTo(size.width / 2, 0);
    linePath.lineTo(size.width, 40);
    canvas.drawPath(linePath, linePaint);
  }
  @override bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
