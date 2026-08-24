import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/features/maintenance/data/models/maintenance_model.dart';
import 'package:unity/features/maintenance/domain/entities/maintenance_entity.dart';
import 'package:unity/features/maintenance/presentation/screens/maintenance_screen.dart';
import 'package:unity/main.dart';
import 'package:unity/services/api_service.dart';

/// MaintenanceService - Manages app maintenance state, scheduled notices, and full-screen blocking.
class MaintenanceService with WidgetsBindingObserver {
  MaintenanceService._();
  static final MaintenanceService instance = MaintenanceService._();

  final ApiService _apiService = ApiService();
  static const String _maintenanceEndpoint = ApiEndpoints.maintenance;

  final ValueNotifier<MaintenanceModel> maintenanceNotifier =
      ValueNotifier<MaintenanceModel>(MaintenanceModel.empty);

  ValueNotifier<MaintenanceEntity> get maintenanceEntityNotifier =>
      maintenanceNotifier;

  Timer? _pollingTimer;
  Timer? _transitionTimer;
  bool _isScreenCurrentlyOpen = false;

  // ── Testing / Debug Configuration (Use while backend API is being built) ──
  /// Set to `true` to display the Scheduled Maintenance banner on the Home tab.
  static bool enableMockScheduled = false;

  /// Set to `true` to immediately trigger the Full-Screen Maintenance Mode screen.
  static bool enableMockActive = false;

  /// Override the scheduled start time for testing (e.g. DateTime.now().add(Duration(minutes: 5)))
  static DateTime? mockScheduledStartTime;

  /// Override the expected end time for testing (e.g. DateTime.now().add(Duration(hours: 2)))
  static DateTime? mockScheduledEndTime;

  /// Custom maintenance title for testing
  static String? mockCustomTitle;

  /// Custom maintenance message for testing
  static String? mockCustomMessage;

  /// Quick helper: Schedule maintenance to start in [startInMinutes] (default: 30 minutes from now)
  static void testScheduledIn({
    int startInMinutes = 30,
    int durationMinutes = 5,
    String? title,
    String? message,
  }) {
    final now = DateTime.now();
    enableMockScheduled = true;
    enableMockActive = false;
    mockScheduledStartTime = now.add(Duration(minutes: startInMinutes));
    mockScheduledEndTime = now.add(
      Duration(minutes: startInMinutes + durationMinutes),
    );
    mockCustomTitle = title;
    mockCustomMessage = message;
    instance.fetchMaintenanceStatus();
    debugPrint(
      '🧪 [MaintenanceService] Testing Scheduled Maintenance (Starts in $startInMinutes mins, duration $durationMinutes mins).',
    );
  }

  /// Quick helper: Activate Full-Screen Maintenance Mode immediately (ends in [durationMinutes] mins)
  static void testActiveNow({
    int durationMinutes = 5,
    String? title,
    String? message,
  }) {
    final now = DateTime.now();
    enableMockScheduled = false;
    enableMockActive = true;
    mockScheduledStartTime = now.subtract(const Duration(minutes: 1));
    mockScheduledEndTime = now.add(Duration(minutes: durationMinutes));
    mockCustomTitle = title;
    mockCustomMessage = message;
    instance.fetchMaintenanceStatus();
    debugPrint(
      '🧪 [MaintenanceService] Testing Active Maintenance (Ends in $durationMinutes mins).',
    );
  }

  /// Quick helper: Test custom schedule dates
  static void testScheduled({
    DateTime? startTime,
    DateTime? endTime,
    String? title,
    String? message,
  }) {
    enableMockScheduled = true;
    enableMockActive = false;
    final now = DateTime.now();
    mockScheduledStartTime = startTime ?? now.add(const Duration(minutes: 15));
    mockScheduledEndTime = endTime ?? now.add(const Duration(minutes: 20));
    mockCustomTitle = title;
    mockCustomMessage = message;
    instance.fetchMaintenanceStatus();
    debugPrint(
      '🧪 [MaintenanceService] Testing Scheduled Maintenance activated.',
    );
  }

  /// Quick helper: Test custom active dates
  static void testActive({DateTime? endTime, String? title, String? message}) {
    testActiveNow(durationMinutes: 5, title: title, message: message);
  }

  /// Reset all testing overrides to restore normal operation / query backend
  static void reset() {
    enableMockScheduled = false;
    enableMockActive = false;
    mockScheduledStartTime = null;
    mockScheduledEndTime = null;
    mockCustomTitle = null;
    mockCustomMessage = null;
    instance.maintenanceNotifier.value = MaintenanceModel.empty;
    instance._dismissMaintenanceScreenIfOpen();
    debugPrint('🧪 [MaintenanceService] Testing overrides reset.');
  }

  static bool get isMockActive =>
      enableMockScheduled ||
      enableMockActive ||
      mockScheduledStartTime != null ||
      mockScheduledEndTime != null;

  // ── Initialization & Polling ──────────────────────────────────────────────

  /// Start monitoring maintenance status
  void initialize() {
    WidgetsBinding.instance.addObserver(this);
    fetchMaintenanceStatus();
    startPolling();
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollingTimer?.cancel();
    _transitionTimer?.cancel();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      fetchMaintenanceStatus();
    }
  }

  /// Starts polling timer for maintenance checks
  void startPolling() {
    _pollingTimer?.cancel();
    // Poll every 2 minutes normally, or 30s if maintenance is scheduled soon
    _pollingTimer = Timer.periodic(const Duration(minutes: 2), (_) {
      fetchMaintenanceStatus();
    });
  }

  /// Stop polling
  void stopPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
  }

  /// Checks if maintenance is currently active and blocking
  Future<bool> isMaintenanceActive() async {
    // 1. Check Dev Mock Active
    if (enableMockActive) return true;

    // 2. Check Dev Mock Scheduled (becomes active once start time arrives)
    if (enableMockScheduled) {
      final startTime =
          mockScheduledStartTime ??
          DateTime.now().add(const Duration(minutes: 30));
      return DateTime.now().isAfter(startTime);
    }

    // 3. Check current in-memory model
    if (maintenanceNotifier.value.isActive) {
      return true;
    }

    // 4. Fresh fetch
    final model = await fetchMaintenanceStatus();
    return model.isActive;
  }

  MaintenanceModel getMockModel() {
    final now = DateTime.now();
    if (enableMockActive) {
      final startTime =
          mockScheduledStartTime ?? now.subtract(const Duration(minutes: 1));
      final endTime = mockScheduledEndTime ?? now.add(const Duration(minutes: 5));
      return MaintenanceModel(
        status: MaintenanceStatus.active,
        title: mockCustomTitle ?? "We’re under maintenance",
        message:
            mockCustomMessage ??
            "We’re making a few improvements to the platform. The app will be back shortly. Thanks for waiting with us ❤️",
        startTime: startTime,
        endTime: endTime,
        expectedDurationMinutes: endTime.difference(startTime).inMinutes > 0
            ? endTime.difference(startTime).inMinutes
            : 5,
        supportEmail: "support@peersunity.com",
      );
    }

    if (enableMockScheduled) {
      final startTime =
          mockScheduledStartTime ?? now.add(const Duration(minutes: 15));
      final endTime = mockScheduledEndTime ?? now.add(const Duration(minutes: 20));
      return MaintenanceModel(
        status: MaintenanceStatus.scheduled,
        title: mockCustomTitle ?? "We’re under maintenance",
        message:
            mockCustomMessage ??
            "We’re making a few improvements to the platform. The app will be back shortly. Thanks for waiting with us ❤️",
        startTime: startTime,
        endTime: endTime,
        expectedDurationMinutes: endTime.difference(startTime).inMinutes > 0
            ? endTime.difference(startTime).inMinutes
            : 5,
        supportEmail: "support@peersunity.com",
      );
    }
    return MaintenanceModel.empty;
  }

  /// Fetch latest maintenance state from backend API (or dev mock)
  Future<MaintenanceModel> fetchMaintenanceStatus() async {
    // Return mock data if testing flags are enabled
    if (isMockActive) {
      final mockModel = getMockModel();
      maintenanceNotifier.value = mockModel;
      if (mockModel.isActive) {
        _handleStateTransition(mockModel);
      } else if (mockModel.isScheduled) {
        _scheduleExactStartTimer(mockModel);
      }
      return mockModel;
    }

    try {
      final response = await _apiService.get(
        _maintenanceEndpoint,
        requiresAuth: false,
      );

      if (response.statusCode == 200) {
        final jsonResponse = jsonDecode(response.body);
        Map<String, dynamic>? data;

        if (jsonResponse is Map<String, dynamic>) {
          if (jsonResponse['data'] is Map<String, dynamic>) {
            data = jsonResponse['data'] as Map<String, dynamic>;
          } else if (jsonResponse['data'] == null ||
              jsonResponse['data'] == false ||
              (jsonResponse['data'] is List &&
                  (jsonResponse['data'] as List).isEmpty)) {
            data = null;
          } else if (jsonResponse.containsKey('start_time') ||
              jsonResponse.containsKey('startTime') ||
              jsonResponse['status'] == 'scheduled' ||
              jsonResponse['status'] == 'active') {
            data = jsonResponse;
          }
        }

        if (data != null) {
          final model = MaintenanceModel.fromJson(data);
          maintenanceNotifier.value = model;
          _scheduleExactStartTimer(model);
          _handleStateTransition(model);
          return model;
        } else {
          // Empty or non-maintenance state
          maintenanceNotifier.value = MaintenanceModel.empty;
          _handleStateTransition(MaintenanceModel.empty);
          return MaintenanceModel.empty;
        }
      }
    } catch (e) {
      debugPrint('[MaintenanceService] Error fetching maintenance status: $e');
    }

    return maintenanceNotifier.value;
  }

  /// Sets a timer to trigger exactly when scheduled maintenance starts
  void _scheduleExactStartTimer(MaintenanceModel model) {
    _transitionTimer?.cancel();
    if (model.isScheduled && model.startTime != null) {
      final duration = model.startTime!.difference(DateTime.now());
      if (!duration.isNegative) {
        _transitionTimer = Timer(duration, () {
          debugPrint(
            '[MaintenanceService] Scheduled start time reached. Transitioning to Active Maintenance...',
          );
          final activeModel = MaintenanceModel(
            status: MaintenanceStatus.active,
            title: model.title.isEmpty
                ? "We're under maintenance"
                : model.title,
            message: model.message,
            startTime: model.startTime,
            endTime: model.endTime,
            expectedDurationMinutes: model.expectedDurationMinutes,
          );
          maintenanceNotifier.value = activeModel;
          _handleStateTransition(activeModel);
        });
      }
    }
  }

  /// Automatically handles navigation transition when state changes
  void _handleStateTransition(MaintenanceModel model) {
    if (model.isActive) {
      _showMaintenanceScreen();
    } else if (model.status == MaintenanceStatus.completed ||
        model.status == MaintenanceStatus.none) {
      _dismissMaintenanceScreenIfOpen();
    }
  }

  /// Navigates to full-screen Maintenance Mode using global root navigator
  void _showMaintenanceScreen() {
    if (_isScreenCurrentlyOpen) return;

    final navigator = rootNavigatorKey.currentState;
    if (navigator != null) {
      _isScreenCurrentlyOpen = true;
      navigator.pushAndRemoveUntil(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) =>
              const MaintenanceScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 500),
        ),
        (route) => false, // Remove all underlying routes
      );
    }
  }

  /// Closes maintenance screen and restores normal app access
  void _dismissMaintenanceScreenIfOpen() {
    if (!_isScreenCurrentlyOpen) return;
    _isScreenCurrentlyOpen = false;

    final navigator = rootNavigatorKey.currentState;
    if (navigator != null) {
      // Re-run splash / main layout navigation
      navigator.pushNamedAndRemoveUntil('/', (route) => false);
    }
  }

  /// Called by MaintenanceScreen when it mounts/unmounts
  void setScreenOpen(bool isOpen) {
    _isScreenCurrentlyOpen = isOpen;
  }
}
