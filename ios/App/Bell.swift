import AVFoundation
import Foundation

/// صوت الحديد، ويبقي التطبيق صاحي بالخلفية وقت التمرين (صوت صامت يختلط مع الأغاني وما يوقفها)
@MainActor
final class Bell {
    static let shared = Bell()
    private var wanted = false
    private let quiet = Bell.load("silent", loops: -1)
    private let clang = Bell.load("clang", loops: 0)

    private static func load(_ n: String, loops: Int) -> AVAudioPlayer? {
        guard let u = Bundle.main.url(forResource: n, withExtension: "wav"), let p = try? AVAudioPlayer(contentsOf: u) else { return nil }
        p.numberOfLoops = loops; p.prepareToPlay()
        return p
    }

    private init() {
        NotificationCenter.default.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { n in
            let raw = n.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
            guard raw == AVAudioSession.InterruptionType.ended.rawValue else { return }
            Task { @MainActor in if Bell.shared.wanted { Bell.shared.wake() } }   // بعد مكالمة مثلاً
        }
    }

    func wake() {
        wanted = true
        let s = AVAudioSession.sharedInstance()
        try? s.setCategory(.playback, options: [.mixWithOthers])
        try? s.setActive(true)
        if quiet?.isPlaying != true { quiet?.play() }
    }

    func rest() {
        wanted = false
        Task { @MainActor in
            while self.clang?.isPlaying == true { try? await Task.sleep(nanoseconds: 200_000_000) }   // خل الصوت يخلص
            if !self.wanted { self.quiet?.pause() }
        }
    }

    func ring() {
        wake()
        clang?.currentTime = 0
        clang?.play()
    }
}
