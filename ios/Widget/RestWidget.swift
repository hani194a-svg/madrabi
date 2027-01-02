import ActivityKit
import AppIntents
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

private struct DoneButton: View {
    let text: String
    var body: some View {
        if #available(iOS 17.0, *), !text.isEmpty {
            Button(intent: SetDoneIntent()) {
                Label(text, systemImage: "checkmark").font(.headline).foregroundColor(.black)
                    .frame(maxWidth: .infinity, minHeight: 40).background(Capsule().fill(lime))
            }.buttonStyle(.plain)
        }
    }
}

struct RestLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: RestAttributes.self) { ctx in
            let counting = ctx.state.resting && !ctx.isStale
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(ctx.state.resting && ctx.isStale ? "انتهت الراحة" : ctx.state.title).font(.headline).foregroundColor(lime)
                        Text(ctx.state.detail).font(.subheadline).foregroundColor(.white.opacity(0.8)).lineLimit(2)
                    }
                    Spacer()
                    if counting {
                        Countdown(s: ctx.state)
                            .font(.system(size: 40, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: 130, alignment: .trailing)
                    } else {
                        Image(systemName: "dumbbell.fill").font(.title).foregroundColor(lime)
                    }
                }
                if counting && ctx.state.button.isEmpty { Bar(s: ctx.state) }
                DoneButton(text: ctx.state.button)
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
                    if ctx.state.resting && !ctx.isStale {
                        Countdown(s: ctx.state).font(.title.bold()).multilineTextAlignment(.trailing).frame(maxWidth: 110)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 8) {
                        Text(ctx.state.detail).font(.subheadline).lineLimit(1)
                        if ctx.state.button.isEmpty && ctx.state.resting { Bar(s: ctx.state) }
                        DoneButton(text: ctx.state.button)
                    }
                }
            } compactLeading: {
                Image(systemName: "dumbbell.fill").foregroundColor(lime)
            } compactTrailing: {
                if ctx.state.resting && !ctx.isStale {
                    Countdown(s: ctx.state).foregroundColor(lime).multilineTextAlignment(.trailing).frame(maxWidth: 48)
                } else {
                    Image(systemName: "checkmark.circle").foregroundColor(lime)
                }
            } minimal: {
                Image(systemName: ctx.state.resting ? "timer" : "dumbbell.fill").foregroundColor(lime)
            }
        }
    }
}

@main
struct MadrabiWidgets: WidgetBundle {
    var body: some Widget { RestLiveActivity() }
}
