import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:unity/screen/home_screen.dart';
import 'package:unity/screen/my_connections_screen.dart';
import 'package:unity/screen/feed_screen.dart';
import 'package:unity/screen/latest_updates_screen.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
import 'package:unity/widgets/activities_bottom_sheet.dart';
import 'package:unity/services/connection_service.dart';
import 'package:unity/widgets/home_drawer.dart';

class MainLayoutScreen extends StatefulWidget {
  final int initialIndex;

  const MainLayoutScreen({super.key, this.initialIndex = 0});

  @override
  State<MainLayoutScreen> createState() => MainLayoutScreenState();
}

class MainLayoutScreenState extends State<MainLayoutScreen> {
  late int _currentIndex;
  int? _connectionsTabIndex;
  bool? _connectionsShowOnly;

  int _connectionRequestsCount = 0;
  final ConnectionService _connectionService = ConnectionService();

  List<Widget> get _screens => [
    const HomeScreen(isNestedTab: true),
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
    _loadConnectionRequestsCount();
  }

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  void openDrawer() {
    _scaffoldKey.currentState?.openDrawer();
  }

  Future<void> _loadConnectionRequestsCount() async {
    try {
      final requests = await _connectionService.getConnectionRequests();
      if (mounted) {
        setState(() {
          _connectionRequestsCount = requests.length;
        });
      }
    } catch (e) {
      debugPrint('Error loading connection requests count in main layout: \$e');
    }
  }

  void refreshRequestsCount() {
    _loadConnectionRequestsCount();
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

  Future<bool> _onWillPop() async {
    if (_currentIndex != 0) {
      setState(() {
        _currentIndex = 0;
      });
      return false; // Prevent popping, we just switched to tab 0
    }
    return true; // Allow quitting the app
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _onWillPop();
      },
      child: Scaffold(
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
          requestsCount: _connectionRequestsCount,
        ),
      ),
    );
  }
}
