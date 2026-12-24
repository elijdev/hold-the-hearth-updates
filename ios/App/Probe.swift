#if DEBUG
import UIKit
import WebKit

/// Lets the automatic test look inside the game. Only in test builds, never in the App Store version.
/// HTH_SAVE: progress to start with, HTH_SIDE: hold the device sideways, HTH_SCRIPT: runs on the start screen, its result is printed.
@MainActor enum Probe {
    static func seed() {
        if let save = ProcessInfo.processInfo.environment["HTH_SAVE"] { SaveCopy.write(save) }
    }

    static func run(_ screen: UIViewController, _ web: WKWebView) {
        let env = ProcessInfo.processInfo.environment
        guard let script = env["HTH_SCRIPT"] else { return }
        web.isInspectable = true
        Task {
            if env["HTH_SIDE"] != nil {
                try? await Task.sleep(for: .seconds(1))
                screen.view.window?.windowScene?.requestGeometryUpdate(.iOS(interfaceOrientations: .landscapeRight)) { print("PROBE turn: \($0)") }
            }
            let start = Date()
            while Date().timeIntervalSince(start) < 120 {
                try? await Task.sleep(for: .milliseconds(500))
                if await ask(web, "return !!document.getElementById('free') && !document.querySelector('.boot')") as? Bool == true { break }
            }
            print("PROBE system \(UIDevice.current.systemVersion)")
            print("PROBE title after \(Date().timeIntervalSince(start)) s")
            fflush(stdout) // the test takes its first picture now
            print("PROBE result: \(await ask(web, script) ?? "nothing")")
            fflush(stdout)
        }
    }

    private static func ask(_ web: WKWebView, _ script: String) async -> Any? {
        do { return try await web.callAsyncJavaScript(script, contentWorld: .page) } catch { return "error: \(error)" }
    }
}
#endif
