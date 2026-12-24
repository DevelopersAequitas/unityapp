import ActivityKit
import SwiftUI
import UIKit
import WidgetKit

// NOTE: Add a Widget Extension target in Xcode named "SpeedCollaborationWidget"
// (with "Include Live Activity" checked, Minimum Deployment iOS 16.1), then
// include this file in that Widget Extension target.

@available(iOS 16.1, *)
public struct SpeedCollaborationActivityAttributes: ActivityAttributes {
  public struct ContentState: Codable, Hashable {
    public var statusText: String
    public var endTimeEpochSeconds: Int
    public var participantsCount: Int
    public var isEnded: Bool
    public var isLive: Bool
    public var isRegistered: Bool

    private enum CodingKeys: String, CodingKey {
      case statusText, endTimeEpochSeconds, participantsCount, isEnded, isLive, isRegistered
    }

    // Remote (APNs) updates may omit optional fields; default them instead of
    // failing to decode, which would stop the Live Activity from starting/ending.
    public init(from decoder: Decoder) throws {
      let c = try decoder.container(keyedBy: CodingKeys.self)
      statusText = try c.decodeIfPresent(String.self, forKey: .statusText) ?? "LIVE NOW"
      endTimeEpochSeconds = try c.decode(Int.self, forKey: .endTimeEpochSeconds)
      participantsCount = try c.decodeIfPresent(Int.self, forKey: .participantsCount) ?? 0
      isEnded = try c.decodeIfPresent(Bool.self, forKey: .isEnded) ?? false
      isLive = try c.decodeIfPresent(Bool.self, forKey: .isLive) ?? true
      isRegistered = try c.decodeIfPresent(Bool.self, forKey: .isRegistered) ?? false
    }
  }

  public var eventId: String
  public var eventTitle: String
  public var deepLinkUrl: String
}

@available(iOS 16.1, *)
struct SpeedCollaborationLiveActivityWidget: Widget {
  private func isActivityOver(
    _ context: ActivityViewContext<SpeedCollaborationActivityAttributes>,
    endDate: Date
  ) -> Bool {
    if context.state.isEnded { return true }
    if !context.state.isLive { return false }
    if #available(iOS 16.2, *) {
      return context.isStale || Date() >= endDate
    }
    return Date() >= endDate
  }

  var body: some WidgetConfiguration {
    ActivityConfiguration(for: SpeedCollaborationActivityAttributes.self) { context in
      // Lock Screen / Notification Center Live Banner
      let endDate = Date(timeIntervalSince1970: TimeInterval(context.state.endTimeEpochSeconds))
      let isOver = isActivityOver(context, endDate: endDate)
      let destination = URL(string: context.attributes.deepLinkUrl)
        ?? URL(string: "peersunity://speed-collaboration")!

      HStack(spacing: 12) {
        ZStack {
          Circle()
            .fill(
              isOver
                ? LinearGradient(colors: [Color.gray.opacity(0.6), Color.gray.opacity(0.4)], startPoint: .topLeading, endPoint: .bottomTrailing)
                : LinearGradient(
                    colors: [Color(red: 0.11, green: 0.31, blue: 0.85), Color(red: 0.88, green: 0.11, blue: 0.28)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                  )
            )
            .frame(width: 42, height: 42)
          Image(systemName: isOver ? "checkmark.circle.fill" : "video.fill")
            .foregroundColor(.white)
            .font(.system(size: 17, weight: .semibold))
        }

        VStack(alignment: .leading, spacing: 3) {
          HStack(spacing: 6) {
            Circle()
              .fill(isOver ? Color.gray : Color(red: 0.06, green: 0.73, blue: 0.51))
              .frame(width: 7, height: 7)
            Text(isOver ? "ENDED" : context.state.statusText)
              .font(.caption2.weight(.semibold))
              .foregroundColor(isOver ? .secondary : Color(red: 0.06, green: 0.73, blue: 0.51))
            if !isOver {
              Text(context.state.isLive ? "· Ends in" : "· Starts in")
                .font(.caption2)
                .foregroundColor(.secondary)
              Text(timerInterval: Date()...max(Date(), endDate), countsDown: true)
                .font(.caption2.monospacedDigit().weight(.semibold))
                .foregroundColor(.primary)
            }
          }

          Text(context.attributes.eventTitle)
            .font(.subheadline.weight(.semibold))
            .lineLimit(2)
            .foregroundColor(.primary)
        }

        Spacer(minLength: 4)

        let ctaLabel: String = {
          if isOver { return "Ended" }
          if context.state.isLive { return "Join Now" }
          return context.state.isRegistered ? "Registered" : "Register"
        }()
        let isMutedPill = isOver || (!context.state.isLive && context.state.isRegistered)

        Text(ctaLabel)
          .font(.caption.weight(.semibold))
          .foregroundColor(.white)
          .padding(.horizontal, 12)
          .padding(.vertical, 7)
          .background(
            isMutedPill
              ? LinearGradient(colors: [Color.gray.opacity(0.65), Color.gray.opacity(0.55)], startPoint: .leading, endPoint: .trailing)
              : LinearGradient(
                  colors: [Color(red: 0.11, green: 0.31, blue: 0.85), Color(red: 0.88, green: 0.11, blue: 0.28)],
                  startPoint: .leading,
                  endPoint: .trailing
                )
          )
          .clipShape(Capsule())
      }
      .padding(.horizontal, 14)
      .padding(.vertical, 12)
      .widgetURL(destination)
      .activityBackgroundTint(Color(.systemBackground))
      .activitySystemActionForegroundColor(.primary)
    } dynamicIsland: { context in
      let endDate = Date(timeIntervalSince1970: TimeInterval(context.state.endTimeEpochSeconds))
      let isOver = isActivityOver(context, endDate: endDate)
      let destination = URL(string: context.attributes.deepLinkUrl)
        ?? URL(string: "peersunity://speed-collaboration")!

      return DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          HStack(spacing: 6) {
            Circle()
              .fill(isOver ? Color.gray : Color(red: 0.06, green: 0.73, blue: 0.51))
              .frame(width: 8, height: 8)
            Text(isOver ? "ENDED" : (context.state.isLive ? "LIVE" : "TODAY"))
              .font(.caption2.weight(.bold))
              .foregroundColor(isOver ? .gray : Color(red: 0.06, green: 0.73, blue: 0.51))
          }
          .padding(.leading, 4)
        }

        DynamicIslandExpandedRegion(.trailing) {
          if !isOver {
            Text(timerInterval: Date()...max(Date(), endDate), countsDown: true)
              .font(.caption.monospacedDigit().weight(.semibold))
              .foregroundColor(.white)
              .padding(.trailing, 4)
          }
        }

        DynamicIslandExpandedRegion(.bottom) {
          HStack {
            VStack(alignment: .leading, spacing: 2) {
              Text(context.attributes.eventTitle)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(.white)
                .lineLimit(2)
              Text(isOver ? "Speed Collaboration session ended" : "Tap to join 1-on-1 Speed Collaboration")
                .font(.caption2)
                .foregroundColor(.white.opacity(0.75))
            }
            Spacer()
            let expandedCta: String = {
              if isOver { return "Ended" }
              if context.state.isLive { return "Join Now" }
              return context.state.isRegistered ? "Registered" : "Register"
            }()
            let expandedMuted = isOver || (!context.state.isLive && context.state.isRegistered)
            Text(expandedCta)
              .font(.caption.weight(.semibold))
              .foregroundColor(.white)
              .padding(.horizontal, 12)
              .padding(.vertical, 6)
              .background(
                expandedMuted
                  ? LinearGradient(colors: [Color.gray.opacity(0.65), Color.gray.opacity(0.55)], startPoint: .leading, endPoint: .trailing)
                  : LinearGradient(
                      colors: [Color(red: 0.11, green: 0.31, blue: 0.85), Color(red: 0.88, green: 0.11, blue: 0.28)],
                      startPoint: .leading,
                      endPoint: .trailing
                    )
              )
              .clipShape(Capsule())
          }
          .padding(.horizontal, 6)
        }
      } compactLeading: {
        HStack(spacing: 4) {
          Circle()
            .fill(isOver ? Color.gray : Color(red: 0.06, green: 0.73, blue: 0.51))
            .frame(width: 7, height: 7)
          Text(isOver ? "ENDED" : (context.state.isLive ? "LIVE" : "TODAY"))
            .font(.caption2.weight(.bold))
            .foregroundColor(.white)
        }
      } compactTrailing: {
        if !isOver {
          Text(timerInterval: Date()...max(Date(), endDate), countsDown: true)
            .font(.caption2.monospacedDigit().weight(.semibold))
            .foregroundColor(.white)
            .frame(maxWidth: 48)
        }
      } minimal: {
        Circle()
          .fill(isOver ? Color.gray : Color(red: 0.06, green: 0.73, blue: 0.51))
          .frame(width: 9, height: 9)
      }
      .widgetURL(destination)
    }
  }
}

// MARK: - Home screen widgets: Scan Card, Record Meeting, To-do list
//
// Each widget opens the app through a peersunity:// link, the same links the
// app shortcuts and the Android widgets use. They show no live data, so they
// never refresh. They live in this file so they are already part of the widget
// extension target.

struct PeersShortcutsEntry: TimelineEntry {
  let date: Date
}

struct PeersShortcutsProvider: TimelineProvider {
  func placeholder(in context: Context) -> PeersShortcutsEntry {
    PeersShortcutsEntry(date: Date())
  }

  func getSnapshot(in context: Context, completion: @escaping (PeersShortcutsEntry) -> Void) {
    completion(PeersShortcutsEntry(date: Date()))
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<PeersShortcutsEntry>) -> Void) {
    completion(Timeline(entries: [PeersShortcutsEntry(date: Date())], policy: .never))
  }
}

// MARK: - One-tile home screen widgets (small)
//
// Scan Card, Record Meeting and To-do list, each as its own small widget. The
// whole widget is one tap target, which is what the small size allows.

struct PeersSingleTileView: View {
  let symbol: String
  let title: String
  let subtitle: String
  let link: String

  var body: some View {
    ZStack {
      // The Peers Global logo, faint, in the middle behind everything.
      Image("PeersLogo")
        .resizable()
        .scaledToFit()
        .padding(16)
        .opacity(0.12)
      VStack(alignment: .leading, spacing: 0) {
        // The icon on the left, the app name on the right.
        HStack(alignment: .center) {
          Image(systemName: symbol)
            .font(.system(size: 16, weight: .regular))
            .foregroundColor(Color(red: 0.114, green: 0.306, blue: 0.847))
            .frame(width: 34, height: 34)
            .background(Circle().fill(Color.primary.opacity(0.08)))
          Spacer()
        }
        Spacer()
        // The name and what it does, bottom left.
        Text(title)
          .font(.system(size: 15, weight: .semibold))
          .foregroundColor(.primary)
          .lineLimit(2)
          .minimumScaleFactor(0.8)
        Text(subtitle)
          .font(.system(size: 12, weight: .regular))
          .foregroundColor(.secondary)
          .lineLimit(1)
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
    .widgetURL(URL(string: link)!)
  }
}

private func peersSingleConfiguration(
  kind: String, symbol: String, title: String, subtitle: String, link: String,
  description: String
) -> some WidgetConfiguration {
  StaticConfiguration(kind: kind, provider: PeersShortcutsProvider()) { _ in
    if #available(iOS 17.0, *) {
      PeersSingleTileView(symbol: symbol, title: title, subtitle: subtitle, link: link)
        .containerBackground(Color(UIColor.systemBackground), for: .widget)
    } else {
      PeersSingleTileView(symbol: symbol, title: title, subtitle: subtitle, link: link)
        .padding(12)
        .background(Color(UIColor.systemBackground))
    }
  }
  .configurationDisplayName(title)
  .description(description)
  .supportedFamilies([.systemSmall])
}

struct PeersScanCardWidget: Widget {
  var body: some WidgetConfiguration {
    peersSingleConfiguration(
      kind: "PeersScanCardWidget", symbol: "qrcode.viewfinder", title: "Scan Card",
      subtitle: "Scan a QR or card",
      link: "peersunity://scan_card", description: "One tap to scan a QR code or a business card.")
  }
}

struct PeersRecordMeetingWidget: Widget {
  var body: some WidgetConfiguration {
    peersSingleConfiguration(
      kind: "PeersRecordMeetingWidget", symbol: "mic.fill", title: "Record Meeting",
      subtitle: "Start recording",
      link: "peersunity://record_meeting", description: "One tap to start recording a meeting.")
  }
}

struct PeersTodoWidget: Widget {
  var body: some WidgetConfiguration {
    peersSingleConfiguration(
      kind: "PeersTodoWidget", symbol: "checklist", title: "To-do list",
      subtitle: "Open your list",
      link: "peersunity://todo", description: "One tap to open your to-do list.")
  }
}

struct PeersNearMeWidget: Widget {
  var body: some WidgetConfiguration {
    peersSingleConfiguration(
      kind: "PeersNearMeWidget", symbol: "location.fill", title: "Near Me",
      subtitle: "Find peers nearby",
      link: "peersunity://near_me", description: "One tap to find peers near you.")
  }
}

@available(iOS 16.1, *)
@main
struct SpeedCollaborationWidgetBundle: WidgetBundle {
  var body: some Widget {
    SpeedCollaborationLiveActivityWidget()
    PeersScanCardWidget()
    PeersRecordMeetingWidget()
    PeersTodoWidget()
    PeersNearMeWidget()
  }
}
