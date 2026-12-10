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
            .lineLimit(1)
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
                .lineLimit(1)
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

@available(iOS 16.1, *)
@main
struct SpeedCollaborationWidgetBundle: WidgetBundle {
  var body: some Widget {
    SpeedCollaborationLiveActivityWidget()
  }
}
