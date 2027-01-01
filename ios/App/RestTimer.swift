import ActivityKit
import Foundation
import UserNotifications

/// يدير عدّاد شاشة القفل وتنبيهات انتهاء الراحة
@MainActor
final class RestTimer {
    static let shared = RestTimer()
    private var last: Task<Void, Never>?

    /// ينفّذ الأوامر بالترتيب، عشان ما يسبق الإيقاف التشغيل
    private func queue(_ op: @escaping @MainActor () async -> Void) {
        let prev = last
        last = Task { @MainActor in await prev?.value; await op() }
    }

    func start(title: String, detail: String, end: Date, alerts: [(Date, String)]) {
        queue {
            await self.schedule(alerts)
            guard end > Date() else { return }
            let now = Date()
            if let a = Activity<RestAttributes>.activities.first(where: { $0.activityState == .active }) {
                let began = a.content.state.title == title ? min(a.content.state.start, now) : now
                let st = RestAttributes.ContentState(title: title, detail: detail, start: began, end: end)
                await a.update(ActivityContent(state: st, staleDate: end))
            } else {
                await self.endAll()
                guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
                let st = RestAttributes.ContentState(title: title, detail: detail, start: now, end: end)
                _ = try? Activity.request(attributes: RestAttributes(), content: ActivityContent(state: st, staleDate: end))
            }
        }
    }

    func stop() {
        queue {
            UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
            await self.endAll()
        }
    }

    private func endAll() async {
        for a in Activity<RestAttributes>.activities { await a.end(nil, dismissalPolicy: .immediate) }
    }

    private func schedule(_ alerts: [(Date, String)]) async {
        let c = UNUserNotificationCenter.current()
        c.removeAllPendingNotificationRequests()
        guard (try? await c.requestAuthorization(options: [.alert, .sound])) == true else { return }
        for (i, a) in alerts.prefix(60).enumerated() {
            let dt = a.0.timeIntervalSinceNow
            guard dt > 0.5 else { continue }
            let n = UNMutableNotificationContent()
            n.title = "مدرّبي"; n.body = a.1; n.sound = .default
            try? await c.add(UNNotificationRequest(identifier: "t\(i)", content: n,
                trigger: UNTimeIntervalNotificationTrigger(timeInterval: dt, repeats: false)))
        }
    }
}
