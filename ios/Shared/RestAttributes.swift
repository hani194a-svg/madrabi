import ActivityKit
import AppIntents
import Foundation

struct RestAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var title: String      // «راحة» أو «كارديو» أو «دورك»
        var detail: String     // التمرين الجاي
        var start: Date
        var end: Date
        var resting: Bool      // فيه عد تنازلي أو لا
        var button: String     // نص الزر، فاضي = بدون زر
    }
}

/// التطبيق يسجل هنا وش يصير لما ينضغط الزر
enum WorkoutHook {
    @MainActor static var setDone: (() async -> Void)?
}

/// زر «خلصت المجموعة» على شاشة القفل، يشتغل بدون ما يفتح التطبيق
@available(iOS 17.0, *)
struct SetDoneIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "خلصت المجموعة"
    static var isDiscoverable: Bool = false
    func perform() async throws -> some IntentResult {
        await Self.run()
        return .result()
    }
    @MainActor private static func run() async { await WorkoutHook.setDone?() }
}
