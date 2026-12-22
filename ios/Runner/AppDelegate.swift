import Flutter
import UIKit
import GoogleMaps
#if canImport(ActivityKit)
import ActivityKit
#endif

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var liveActivityChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GMSServices.provideAPIKey("AIzaSyA8U8rrNjyb8mESEltLkwXysxUXn6gVPQ4")
    if #available(iOS 10.0, *) {
      UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate
    }
    #if canImport(ActivityKit)
    if #available(iOS 16.1, *) {
      SpeedCollaborationLiveActivityBridge.shared.cleanupExpiredActivities()
    }
    #endif
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  override func applicationDidBecomeActive(_ application: UIApplication) {
    super.applicationDidBecomeActive(application)
    #if canImport(ActivityKit)
    if #available(iOS 16.1, *) {
      SpeedCollaborationLiveActivityBridge.shared.cleanupExpiredActivities()
    }
    #endif
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let channel = FlutterMethodChannel(
      name: "com.peers.peersunity/speed_collab_live_activity",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    self.liveActivityChannel = channel

    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else {
        result(nil)
        return
      }
      if #available(iOS 16.1, *) {
        SpeedCollaborationLiveActivityBridge.shared.handle(
          call: call,
          channel: self.liveActivityChannel,
          result: result
        )
      } else {
        switch call.method {
        case "areActivitiesEnabled":
          result(false)
        default:
          result(nil)
        }
      }
    }
  }
}

#if canImport(ActivityKit)
@available(iOS 16.1, *)
public struct SpeedCollaborationActivityAttributes: ActivityAttributes {
  public struct ContentState: Codable, Hashable {
    public var statusText: String
    public var endTimeEpochSeconds: Int
    public var participantsCount: Int
    public var isEnded: Bool
    public var isLive: Bool
    public var isRegistered: Bool

    public init(
      statusText: String,
      endTimeEpochSeconds: Int,
      participantsCount: Int,
      isEnded: Bool,
      isLive: Bool = true,
      isRegistered: Bool = false
    ) {
      self.statusText = statusText
      self.endTimeEpochSeconds = endTimeEpochSeconds
      self.participantsCount = participantsCount
      self.isEnded = isEnded
      self.isLive = isLive
      self.isRegistered = isRegistered
    }
  }

  public var eventId: String
  public var eventTitle: String
  public var deepLinkUrl: String

  public init(eventId: String, eventTitle: String, deepLinkUrl: String) {
    self.eventId = eventId
    self.eventTitle = eventTitle
    self.deepLinkUrl = deepLinkUrl
  }
}

@available(iOS 16.1, *)
final class SpeedCollaborationLiveActivityBridge {
  static let shared = SpeedCollaborationLiveActivityBridge()
  private var pushToStartTask: Task<Void, Never>?
  private var activityUpdatesTask: Task<Void, Never>?
  private var tokenTasks: [String: Task<Void, Never>] = [:]

  func handle(
    call: FlutterMethodCall,
    channel: FlutterMethodChannel?,
    result: @escaping FlutterResult
  ) {
    switch call.method {
    case "areActivitiesEnabled":
      result(ActivityAuthorizationInfo().areActivitiesEnabled)

    case "observePushToStartToken":
      if #available(iOS 17.2, *) {
        observePushToStartToken(channel: channel)
      }
      observeActivityUpdates(channel: channel)
      result(nil)

    case "startOrUpdate":
      guard let args = call.arguments as? [String: Any] else {
        result(nil)
        return
      }
      let eventId = (args["event_id"] as? String) ?? ""
      let eventTitle = (args["event_title"] as? String) ?? "Speed Collaboration"
      let statusText = (args["status_text"] as? String) ?? "LIVE NOW"
      let endEpoch = (args["end_time_epoch_seconds"] as? Int)
        ?? Int(Date().addingTimeInterval(3600).timeIntervalSince1970)
      let participants = (args["participants_count"] as? Int) ?? 0
      let deepLinkUrl = (args["deep_link_url"] as? String)
        ?? "peersunity://speed-collaboration"
      let isLive = (args["is_live"] as? Bool) ?? true
      let isRegistered = (args["is_registered"] as? Bool) ?? false

      startOrUpdate(
        eventId: eventId,
        eventTitle: eventTitle,
        statusText: statusText,
        endTimeEpochSeconds: endEpoch,
        participantsCount: participants,
        deepLinkUrl: deepLinkUrl,
        isLive: isLive,
        isRegistered: isRegistered,
        channel: channel,
        result: result
      )

    case "end":
      endAll(result: result)

    default:
      result(FlutterMethodNotImplemented)
    }
  }

  @available(iOS 17.2, *)
  private func observePushToStartToken(channel: FlutterMethodChannel?) {
    pushToStartTask?.cancel()
    pushToStartTask = Task {
      for await tokenData in Activity<SpeedCollaborationActivityAttributes>.pushToStartTokenUpdates {
        let token = tokenData.map { String(format: "%02x", $0) }.joined()
        await MainActor.run {
          channel?.invokeMethod("onPushToStartToken", arguments: ["token": token])
        }
      }
    }
  }

  /// A Live Activity started by an APNs push-to-start (app terminated) is not created by
  /// our own code, so nobody has asked it for its update token yet. Without that token the
  /// backend can never update or end it. Watch for every activity the system adds and
  /// forward its token to Flutter (also covers ones already running when the app opens).
  private func observeActivityUpdates(channel: FlutterMethodChannel?) {
    activityUpdatesTask?.cancel()
    for activity in Activity<SpeedCollaborationActivityAttributes>.activities {
      observeActivityPushToken(activity: activity, channel: channel)
    }
    activityUpdatesTask = Task {
      for await activity in Activity<SpeedCollaborationActivityAttributes>.activityUpdates {
        self.endOlderActivities(sameEventAs: activity)
        self.observeActivityPushToken(activity: activity, channel: channel)
      }
    }
  }

  /// A push-to-start always creates a NEW card. When the "LIVE NOW" push arrives while the
  /// "TODAY" card of the same event is still there, keep only the newest one.
  private func endOlderActivities(sameEventAs newest: Activity<SpeedCollaborationActivityAttributes>) {
    let eventId = newest.attributes.eventId
    Task {
      for other in Activity<SpeedCollaborationActivityAttributes>.activities
      where other.id != newest.id && other.attributes.eventId == eventId {
        if #available(iOS 16.2, *) {
          await other.end(nil, dismissalPolicy: .immediate)
        } else {
          await other.end(dismissalPolicy: .immediate)
        }
      }
    }
  }

  private func startOrUpdate(
    eventId: String,
    eventTitle: String,
    statusText: String,
    endTimeEpochSeconds: Int,
    participantsCount: Int,
    deepLinkUrl: String,
    isLive: Bool,
    isRegistered: Bool,
    channel: FlutterMethodChannel?,
    result: @escaping FlutterResult
  ) {
    guard ActivityAuthorizationInfo().areActivitiesEnabled else {
      NSLog("[SpeedCollabLiveActivity] Live Activities are disabled on this device.")
      result(false)
      return
    }

    let state = SpeedCollaborationActivityAttributes.ContentState(
      statusText: statusText,
      endTimeEpochSeconds: endTimeEpochSeconds,
      participantsCount: participantsCount,
      isEnded: false,
      isLive: isLive,
      isRegistered: isRegistered
    )
    let staleDate = Date(timeIntervalSince1970: TimeInterval(endTimeEpochSeconds))

    // Update existing activity if already running for this event
    if let existing = Activity<SpeedCollaborationActivityAttributes>.activities.first(where: {
      $0.attributes.eventId == eventId
    }) {
      Task {
        if #available(iOS 16.2, *) {
          await existing.update(ActivityContent(state: state, staleDate: staleDate))
        } else {
          await existing.update(using: state)
        }
        await MainActor.run { result(true) }
      }
      return
    }

    // End any stale activities from previous events before starting a new one
    let attributes = SpeedCollaborationActivityAttributes(
      eventId: eventId,
      eventTitle: eventTitle,
      deepLinkUrl: deepLinkUrl
    )

    Task {
      for stale in Activity<SpeedCollaborationActivityAttributes>.activities {
        if #available(iOS 16.2, *) {
          await stale.end(nil, dismissalPolicy: .immediate)
        } else {
          await stale.end(dismissalPolicy: .immediate)
        }
      }

      do {
        let activity: Activity<SpeedCollaborationActivityAttributes>
        if #available(iOS 16.2, *) {
          do {
            activity = try Activity.request(
              attributes: attributes,
              content: ActivityContent(state: state, staleDate: staleDate),
              pushType: .token
            )
          } catch {
            NSLog("[SpeedCollabLiveActivity] pushType .token failed (%@); retrying local Live Activity", error.localizedDescription)
            activity = try Activity.request(
              attributes: attributes,
              content: ActivityContent(state: state, staleDate: staleDate),
              pushType: nil
            )
          }
        } else {
          do {
            activity = try Activity.request(
              attributes: attributes,
              contentState: state,
              pushType: .token
            )
          } catch {
            activity = try Activity.request(
              attributes: attributes,
              contentState: state,
              pushType: nil
            )
          }
        }

        self.observeActivityPushToken(activity: activity, channel: channel)
        NSLog("[SpeedCollabLiveActivity] Started Live Activity id=%@ for event=%@", activity.id, eventId)
        await MainActor.run { result(true) }
      } catch {
        NSLog("[SpeedCollabLiveActivity] Failed to start Live Activity (ensure SpeedCollaborationWidget target is added in Xcode): %@", error.localizedDescription)
        await MainActor.run { result(false) }
      }
    }
  }

  private func observeActivityPushToken(
    activity: Activity<SpeedCollaborationActivityAttributes>,
    channel: FlutterMethodChannel?
  ) {
    let activityId = activity.id
    let eventId = activity.attributes.eventId
    tokenTasks[activityId]?.cancel()
    tokenTasks[activityId] = Task {
      for await tokenData in activity.pushTokenUpdates {
        let token = tokenData.map { String(format: "%02x", $0) }.joined()
        await MainActor.run {
          channel?.invokeMethod(
            "onActivityPushToken",
            arguments: ["token": token, "event_id": eventId]
          )
        }
      }
    }
  }

  func cleanupExpiredActivities() {
    let nowEpoch = Int(Date().timeIntervalSince1970)
    Task {
      for activity in Activity<SpeedCollaborationActivityAttributes>.activities {
        let state: SpeedCollaborationActivityAttributes.ContentState
        if #available(iOS 16.2, *) {
          state = activity.content.state
        } else {
          state = activity.contentState
        }
        if state.isEnded || state.endTimeEpochSeconds <= nowEpoch {
          if #available(iOS 16.2, *) {
            await activity.end(nil, dismissalPolicy: .immediate)
          } else {
            await activity.end(dismissalPolicy: .immediate)
          }
        }
      }
    }
  }

  private func endAll(result: @escaping FlutterResult) {
    Task {
      for activity in Activity<SpeedCollaborationActivityAttributes>.activities {
        let finalState = SpeedCollaborationActivityAttributes.ContentState(
          statusText: "ENDED",
          endTimeEpochSeconds: Int(Date().timeIntervalSince1970),
          participantsCount: 0,
          isEnded: true
        )
        if #available(iOS 16.2, *) {
          await activity.end(
            ActivityContent(state: finalState, staleDate: nil),
            dismissalPolicy: .immediate
          )
        } else {
          await activity.end(using: finalState, dismissalPolicy: .immediate)
        }
      }
      tokenTasks.values.forEach { $0.cancel() }
      tokenTasks.removeAll()
      await MainActor.run { result(true) }
    }
  }
}
#endif
