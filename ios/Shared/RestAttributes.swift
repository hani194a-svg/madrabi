import ActivityKit
import Foundation

struct RestAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var title: String      // «راحة» أو «كارديو»
        var detail: String     // التمرين الجاي
        var start: Date
        var end: Date
    }
}
