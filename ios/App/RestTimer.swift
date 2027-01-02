import ActivityKit
import Foundation
import UserNotifications

struct SetStep: Codable { var i: Int; var j: Int; var id: String; var rest: Double; var text: String }
struct SetDone: Codable { var i: Int; var j: Int; var id: String; var at: Double; var end: Double; var next: String; var wid: Double }
/// المجموعات الباقية كما وصلت من البرنامج
struct WorkoutPlan: Codable {
    var wid: Double; var steps: [SetStep]
    var button: String; var rest: String; var over: String; var allDone: String; var open: String
}

/// يدير عدّاد شاشة القفل وتنبيهات انتهاء الراحة والمجموعات المسجلة من برا التطبيق
@MainActor
final class RestTimer {
    static let shared = RestTimer()
    private var last: Task<Void, Never>?
    private let box = UserDefaults.standard

    private func read<V: Decodable>(_ k: String, _ t: V.Type) -> V? { box.data(forKey: k).flatMap { try? JSONDecoder().decode(t, from: $0) } }
    private func write<V: Encodable>(_ k: String, _ v: V?) {
        if let v, let d = try? JSONEncoder().encode(v) { box.set(d, forKey: k) } else { box.removeObject(forKey: k) }
    }
    private var plan: WorkoutPlan? { get { read("plan", WorkoutPlan.self) } set { write("plan", newValue) } }
    /// مجموعات انضغطت من شاشة القفل والبرنامج ما استلمها للحين
    private(set) var pending: [SetDone] { get { read("pending", [SetDone].self) ?? [] } set { write("pending", newValue) } }
    func ack(upTo t: Double) { pending = pending.filter { $0.at > t + 0.5 } }

    /// ينفّذ الأوامر بالترتيب، عشان ما يسبق الإيقاف التشغيل
    @discardableResult
    private func queue(_ op: @escaping @MainActor () async -> Void) -> Task<Void, Never> {
        let prev = last
        let t = Task { @MainActor in await prev?.value; await op() }
        last = t
        return t
    }

    func start(title: String, detail: String, end: Date, alerts: [(Date, String)], plan p: WorkoutPlan?) {
        plan = p
        queue {
            await self.schedule(alerts)
            guard end > Date() else { return }
            await self.show(title: title, detail: detail, end: end, button: p?.button ?? "")
        }
    }

    /// بين الراحات: دورك، ومعه الزر
    func ready(title: String, detail: String, plan p: WorkoutPlan?) {
        plan = p
        queue {
            UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
            await self.show(title: title, detail: detail, end: nil, button: p?.button ?? "")
        }
    }

    func stop() {
        plan = nil
        queue {
            UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
            await self.endAll()
        }
    }

    /// ضغطة الزر على شاشة القفل
    func setDone() async {
        await queue {
            let now = Date()
            guard var p = self.plan, let s = p.steps.first,
                  now.timeIntervalSince1970 - self.box.double(forKey: "press") > 2 else { return }   // ضغطتين ورا بعض = وحدة
            self.box.set(now.timeIntervalSince1970, forKey: "press")
            p.steps.removeFirst()
            self.plan = p
            let next = p.steps.first, end = now.addingTimeInterval(next == nil ? 0 : s.rest)
            self.pending.append(SetDone(i: s.i, j: s.j, id: s.id, at: now.timeIntervalSince1970 * 1000,
                                        end: end.timeIntervalSince1970 * 1000, next: next?.text ?? "", wid: p.wid))
            if let next {
                await self.show(title: p.rest, detail: next.text, end: end, button: p.button, fresh: true)
                await self.schedule([(end, p.over + next.text)])
            } else {
                await self.show(title: p.allDone, detail: p.open, end: nil, button: "")
                UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
            }
        }.value
    }

    private func show(title: String, detail: String, end: Date?, button: String, fresh: Bool = false) async {
        let now = Date(), cur = Activity<RestAttributes>.activities.first { $0.activityState == .active || $0.activityState == .stale }
        var began = now
        if let c = cur?.content.state, !fresh, c.resting, c.title == title, c.end > now { began = min(c.start, now) }
        let st = RestAttributes.ContentState(title: title, detail: detail, start: began, end: end ?? now.addingTimeInterval(1), resting: end != nil, button: button)
        let content = ActivityContent(state: st, staleDate: end)
        if let cur { await cur.update(content); return }
        await endAll()
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        _ = try? Activity.request(attributes: RestAttributes(), content: content)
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
