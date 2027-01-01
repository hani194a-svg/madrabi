import ActivityKit
import SwiftUI
import WidgetKit

private let lime = Color(red: 0.776, green: 0.945, blue: 0.208)

private struct Countdown: View {
    let s: RestAttributes.ContentState
    var body: some View {
        Text(timerInterval: s.start...s.end, countsDown: true)
            .monospacedDigit()
            .environment(\.locale, Locale(identifier: "en_US"))
            .environment(\.layoutDirection, .leftToRight)
    }
}

private struct Bar: View {
    let s: RestAttributes.ContentState
    var body: some View {
        ProgressView(timerInterval: s.start...s.end, countsDown: true) { EmptyView() } currentValueLabel: { EmptyView() }
            .tint(lime)
    }
}

struct RestLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: RestAttributes.self) { ctx in
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(ctx.isStale ? "انتهى الوقت" : ctx.state.title).font(.headline).foregroundColor(lime)
                        Text(ctx.state.detail).font(.subheadline).foregroundColor(.white.opacity(0.75)).lineLimit(2)
                    }
                    Spacer()
                    Countdown(s: ctx.state)
                        .font(.system(size: 44, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: 150, alignment: .trailing)
                }
                Bar(s: ctx.state)
            }
            .padding(16)
            .environment(\.layoutDirection, .rightToLeft)
            .activityBackgroundTint(Color.black.opacity(0.85))
            .activitySystemActionForegroundColor(lime)
        } dynamicIsland: { ctx in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(ctx.state.title, systemImage: "dumbbell.fill").font(.headline).foregroundColor(lime)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Countdown(s: ctx.state).font(.title.bold()).multilineTextAlignment(.trailing).frame(maxWidth: 110)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 6) {
                        Text(ctx.state.detail).font(.subheadline).lineLimit(1)
                        Bar(s: ctx.state)
                    }
                }
            } compactLeading: {
                Image(systemName: "dumbbell.fill").foregroundColor(lime)
            } compactTrailing: {
                Countdown(s: ctx.state).foregroundColor(lime).multilineTextAlignment(.trailing).frame(maxWidth: 48)
            } minimal: {
                Image(systemName: "timer").foregroundColor(lime)
            }
        }
    }
}

@main
struct MadrabiWidgets: WidgetBundle {
    var body: some Widget { RestLiveActivity() }
}
