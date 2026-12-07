import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../widgets/intro_onboarding/intro_nav_bar.dart';
import '../widgets/intro_onboarding/intro_page_item.dart';

class IntroOnboardingScreen extends StatefulWidget {
  const IntroOnboardingScreen({super.key});

  @override
  State<IntroOnboardingScreen> createState() => _IntroOnboardingScreenState();
}

class _IntroOnboardingScreenState extends State<IntroOnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const List<({String image, String title, String description})>
  _pages = [
    (
      image: 'assets/onboarding/Speed Networking_ Vishal Parmar Call.png',
      title: 'Meet Decision-Makers, Live',
      description:
          'Curated 1-on-1 video networking rounds—real conversations, zero cold DMs.',
    ),
    (
      image: 'assets/onboarding/Polished Matches and Nearby Peers App UI.jpg',
      title: 'Swipe to Match, Discover Nearby',
      description:
          'Swipe to match with verified peers or spot founders around you to meet.',
    ),
    (
      image: 'assets/onboarding/Impact Leaderboard App Showcase.png',
      title: 'Build Proof, Earn Recognition',
      description:
          'Earn verified testimonials, climb the leaderboard, and collect Peers Coins.',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onNext() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
      );
    } else {
      _navigateToAuthOptions();
    }
  }

  void _navigateToAuthOptions() {
    Navigator.of(context).pushReplacementNamed(AppRoutes.authOptions);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColor.lightBackground,
        body: Stack(
          children: [
            Positioned.fill(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _pages.length,
                onPageChanged: (idx) => setState(() => _currentPage = idx),
                itemBuilder: (context, index) {
                  final item = _pages[index];
                  return IntroPageItem(
                    imageAsset: item.image,
                    title: item.title,
                    description: item.description,
                  );
                },
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: ResponsiveContainer(
                  child: IntroNavBar(
                    currentPage: _currentPage,
                    totalPages: _pages.length,
                    onNext: _onNext,
                    onSkip: _navigateToAuthOptions,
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
