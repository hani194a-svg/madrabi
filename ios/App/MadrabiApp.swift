import AVFoundation
import SwiftUI
import UniformTypeIdentifiers
import UserNotifications
import WebKit

@main
struct MadrabiApp: App {
    init() {
        // أصوات البرنامج ما توقف الأغاني
        try? AVAudioSession.sharedInstance().setCategory(.playback, options: [.mixWithOthers])
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()   // بقايا النسخ القديمة
        // النظام يشغّل التطبيق بالخلفية لما ينضغط زر شاشة القفل، فلا نوقف العدّاد هنا
        WorkoutHook.setDone = { await RestTimer.shared.setDone() }
    }
    var body: some Scene {
        WindowGroup { WebScreen().ignoresSafeArea().background(Color(red: 0.04, green: 0.04, blue: 0.043)) }
    }
}

/// يقرأ ملفات البرنامج من داخل التطبيق نفسه (يشتغل بدون إنترنت)
final class LocalFiles: NSObject, WKURLSchemeHandler {
    func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
        guard let url = task.request.url, let root = Bundle.main.resourceURL?.appendingPathComponent("web").standardizedFileURL else { return }
        let rel = url.path.isEmpty || url.path == "/" ? "/index.html" : url.path
        let file = root.appendingPathComponent(rel).standardizedFileURL
        guard file.path.hasPrefix(root.path + "/"), let data = try? Data(contentsOf: file) else {
            task.didFailWithError(URLError(.fileDoesNotExist)); return
        }
        let mime = ["webp": "image/webp", "woff2": "font/woff2", "mp4": "video/mp4", "js": "text/javascript", "webmanifest": "application/manifest+json"][file.pathExtension]
            ?? UTType(filenameExtension: file.pathExtension)?.preferredMIMEType ?? "application/octet-stream"
        let head = ["Content-Type": mime.hasPrefix("text/") ? mime + "; charset=utf-8" : mime,
                    "Content-Length": "\(data.count)", "Access-Control-Allow-Origin": "*"]
        task.didReceive(HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: head)!)
        task.didReceive(data)
        task.didFinish()
    }
    func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {}
}

struct WebScreen: UIViewRepresentable {
    func makeCoordinator() -> Bridge { Bridge() }

    func makeUIView(context: Context) -> WKWebView {
        let c = WKWebViewConfiguration()
        c.setURLSchemeHandler(LocalFiles(), forURLScheme: "madrabi")
        c.mediaTypesRequiringUserActionForPlayback = []
        c.allowsInlineMediaPlayback = true
        c.allowsPictureInPictureMediaPlayback = false
        c.userContentController.add(context.coordinator, name: "madrabi")
        if let u = Bundle.main.url(forResource: "bridge", withExtension: "js"), let js = try? String(contentsOf: u, encoding: .utf8) {
            c.userContentController.addUserScript(WKUserScript(source: js, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        }
        let w = WKWebView(frame: .zero, configuration: c)
        w.navigationDelegate = context.coordinator
        w.uiDelegate = context.coordinator
        w.isOpaque = false
        w.backgroundColor = UIColor(red: 0.04, green: 0.04, blue: 0.043, alpha: 1)
        w.scrollView.contentInsetAdjustmentBehavior = .never
        context.coordinator.web = w
        w.load(URLRequest(url: URL(string: "madrabi://app/index.html")!))
        return w
    }
    func updateUIView(_ v: WKWebView, context: Context) {}
}

final class Bridge: NSObject, WKScriptMessageHandler, WKNavigationDelegate, WKUIDelegate {
    weak var web: WKWebView?

    func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage) {
        guard let b = m.body as? [String: Any], let act = b["act"] as? String else { return }
        // فيه مجموعات انضغطت من شاشة القفل: البرنامج يستلمها أول، وبعدها يرسل حالته الجديدة
        let waiting = RestTimer.shared.pending
        if !waiting.isEmpty, ["start", "ready", "stop"].contains(act) {
            if let d = try? JSONEncoder().encode(waiting), let j = String(data: d, encoding: .utf8) { web?.evaluateJavaScript("window.__sets&&window.__sets(\(j))") }
            return
        }
        let plan = (b["plan"] as? String).flatMap { try? JSONDecoder().decode(WorkoutPlan.self, from: Data($0.utf8)) }
        if let on = b["sound"] as? Bool { RestTimer.shared.sound = on }
        switch act {
        case "ack": RestTimer.shared.ack(upTo: b["upto"] as? Double ?? 0)
        case "ready": RestTimer.shared.ready(title: b["title"] as? String ?? "دورك", detail: b["detail"] as? String ?? "", plan: plan)
        case "start":
            guard let end = b["end"] as? Double else { return }
            let marks = (b["alerts"] as? [[String: Any]] ?? []).compactMap { a -> Mark? in
                guard let at = a["at"] as? Double else { return nil }
                return Mark(at: Date(timeIntervalSince1970: at / 1000), title: a["title"] as? String ?? "", detail: a["detail"] as? String ?? "",
                            end: (a["end"] as? Double).map { Date(timeIntervalSince1970: $0 / 1000) })
            }
            RestTimer.shared.start(title: b["title"] as? String ?? "راحة", detail: b["detail"] as? String ?? "",
                                   end: Date(timeIntervalSince1970: end / 1000), marks: marks, plan: plan)
        case "stop": RestTimer.shared.stop()
        case "awake": UIApplication.shared.isIdleTimerDisabled = b["on"] as? Bool ?? false
        case "share":
            guard let name = b["name"] as? String, let b64 = b["data"] as? String, let bytes = Data(base64Encoded: b64) else { return }
            let f = FileManager.default.temporaryDirectory.appendingPathComponent((name as NSString).lastPathComponent)
            guard (try? bytes.write(to: f)) != nil else { return }
            var top = web?.window?.rootViewController
            while let p = top?.presentedViewController { top = p }
            top?.present(UIActivityViewController(activityItems: [f], applicationActivities: nil), animated: true)
        default: break
        }
    }

    // الروابط الخارجية تفتح في سفاري
    func webView(_ w: WKWebView, decidePolicyFor n: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        if let u = n.request.url, ["http", "https"].contains(u.scheme ?? "") {
            UIApplication.shared.open(u); decisionHandler(.cancel)
        } else { decisionHandler(.allow) }
    }
    func webView(_ w: WKWebView, createWebViewWith c: WKWebViewConfiguration, for n: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let u = n.request.url, ["http", "https"].contains(u.scheme ?? "") { UIApplication.shared.open(u) }
        return nil
    }
    func webViewWebContentProcessDidTerminate(_ w: WKWebView) { w.reload() }
}
