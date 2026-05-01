import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/home/presentation/bloc/home_event.dart';
import 'package:unity/features/home/presentation/screens/home_screen.dart';
import 'package:unity/features/home/presentation/bloc/home_bloc.dart';
import 'package:unity/features/home/presentation/bloc/home_state.dart';
import 'package:unity/bloc/post_feed/post_feed_bloc.dart';
import 'package:unity/bloc/post_feed/post_feed_event.dart';
import 'package:unity/screen/my_connections_screen.dart';
import 'package:unity/screen/feed_screen.dart';
import 'package:unity/screen/latest_updates_screen.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
import 'package:unity/widgets/activities_bottom_sheet.dart';
import 'package:unity/widgets/home_drawer.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';

import 'package:unity/services/event_bus_service.dart';
import 'package:unity/services/notification_navigation_service.dart';
import 'package:unity/shared_widgets/app_top_notification.dart';
import 'dart:async';

class MainLayoutScreen extends StatefulWidget {
  final int initialIndex;

  const MainLayoutScreen({super.key, this.initialIndex = 0});

  @override
  State<MainLayoutScreen> createState() => MainLayoutScreenState();
}

class MainLayoutScreenState extends State<MainLayoutScreen>
    with WidgetsBindingObserver {
  late int _currentIndex;
  int? _connectionsTabIndex;
  bool? _connectionsShowOnly;
  StreamSubscription<AppEvent>? _eventSubscription;

  List<Widget> get _screens => [
    HomeScreen(isNestedTab: true),
    MyConnectionsScreen(
      showOnlyConnections: _connectionsShowOnly ?? true,
      isNestedTab: true,
      initialTabIndex: _connectionsTabIndex,
    ),
    const SizedBox.shrink(), // Index 2 is the exact placeholder for the Plus icon
    const FeedScreen(isNestedTab: true),
    const LatestUpdatesScreen(isNestedTab: true),
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    WidgetsBinding.instance.addObserver(this);
    
    // Start real-time updates for counts
    context.read<HomeBloc>().add(const StartAutoRefresh());

    // Listen for global events (like foreground notifications)
    _eventSubscription = EventBusService.instance.eventStream.listen((event) {
      // Logic for future events can go here
    });
  }

  @override
  void dispose() {
    _eventSubscription?.cancel();
    context.read<HomeBloc>().add(const StopAutoRefresh());
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Resume real-time updates and trigger immediate refresh
      context.read<HomeBloc>().add(const StartAutoRefresh());
      context.read<PostFeedBloc>().add(const RefreshPostsEvent());
      context.read<HomeBloc>().add(const FetchHomeStats(silent: true));
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      // Stop updates when app is in background to save battery/data
      context.read<HomeBloc>().add(const StopAutoRefresh());
    }
  }

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  void openDrawer() {
    _scaffoldKey.currentState?.openDrawer();
  }

  void _onTabTapped(int index) {
    if (index == 2) {
      showActivitiesBottomSheet(context);
      return;
    }
    setState(() {
      _currentIndex = index;
    });
  }

  void changeTab(int index, {int? connectionsTab, bool? connectionsShowOnly}) {
    setState(() {
      _currentIndex = index;
      if (connectionsTab != null) _connectionsTabIndex = connectionsTab;
      if (connectionsShowOnly != null)
        _connectionsShowOnly = connectionsShowOnly;
    });
  }

  DateTime? _lastBackPressTime;

  Future<bool> _onWillPop() async {
    final now = DateTime.now();

    if (_currentIndex != 0) {
      setState(() {
        _currentIndex = 0;
      });
      return false;
    }

    if (_lastBackPressTime == null ||
        now.difference(_lastBackPressTime!) > const Duration(seconds: 2)) {
      _lastBackPressTime = now;
      if (mounted) {
        AppSnackBar.show(
          context,
          message: 'Press Back Again To Exit',
        );
      }
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldPop = await _onWillPop();
        if (shouldPop && mounted) {
          SystemNavigator.pop();
        }
      },
      child: BlocBuilder<HomeBloc, HomeState>(
        builder: (context, homeState) {
          return Scaffold(
            key: _scaffoldKey,
            extendBody: true,
            drawer: const HomeDrawer(),
            body: IndexedStack(
              index: _currentIndex == 2 ? 0 : _currentIndex,
              children: _screens,
            ),
            bottomNavigationBar: BottomNavBar(
              currentIndex: _currentIndex,
              onTap: _onTabTapped,
              requestsCount: homeState.connectionRequestsCount,
              meetingRequestsCount: homeState.meetingRequestsCount,
            ),
          );
        },
      ),
    );
  }
}
