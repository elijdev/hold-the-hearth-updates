#if DEBUG
import UIKit
import WebKit

/// Lets the automatic test look inside the game. Only in test builds, never in the App Store version.
/// HTH_SAVE: progress to start with, HTH_SIDE: hold the device sideways, HTH_SCRIPT: runs on the start screen, its result is printed.
@MainActor enum Probe {
    static func seed() {
        if let save = ProcessInfo.processInfo.environment["HTH_SAVE"] { SaveCopy.write(save) }
    }

    /// The test reads this file, because what an app prints can arrive late.
    private static func say(_ text: String) {
        print(text)
        let file = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("probe.txt")
        let before = (try? String(contentsOf: file, encoding: .utf8)) ?? ""
        try? (before + text + "\n").write(to: file, atomically: true, encoding: .utf8)
    }

    static func run(_ screen: UIViewController, _ web: WKWebView) {
        let env = ProcessInfo.processInfo.environment
        guard let script = env["HTH_SCRIPT"] else { return }
        web.isInspectable = true
        Task {
            if env["HTH_SIDE"] != nil {
                try? await Task.sleep(for: .seconds(1))
                screen.view.window?.windowScene?.requestGeometryUpdate(.iOS(interfaceOrientations: .landscapeRight)) { say("PROBE turn: \($0)") }
            }
            let start = Date()
            let ready = "!!document.getElementById('free') && !document.querySelector('.boot')", failed = "!!document.querySelector('.boot .btn')"
            var bad = 0 // the page may still be loading itself again, so only a failure that stays for eight seconds counts
            while Date().timeIntervalSince(start) < 180, bad < 16 {
                try? await Task.sleep(nanoseconds: 500_000_000)
                if await ask(web, ready) as? Bool == true { break }
                bad = await ask(web, failed) as? Bool == true ? bad + 1 : 0
            }
            say("PROBE system \(UIDevice.current.systemVersion)")
            say("PROBE loaded again: \(await ask(web, "sessionStorage.getItem('again')") ?? "never")")
            say("PROBE faults \(await ask(web, "JSON.stringify(window.probeFaults)") ?? "none")")
            guard await ask(web, ready) as? Bool == true else { say("PROBE result: did not start"); return }
            say("PROBE title after \(Date().timeIntervalSince(start)) s")
            if script.contains("// waits") { // until the start screen has been photographed, at most a minute and a half
                let go = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("go").path
                for _ in 0..<180 where !FileManager.default.fileExists(atPath: go) { try? await Task.sleep(nanoseconds: 500_000_000) }
            }
            _ = await ask(web, "window.probeResult = undefined; (async () => { \(script) })().then(r => { window.probeResult = String(r) }, e => { window.probeResult = 'error: ' + e }); 0")
            var result: Any?
            while result == nil { try? await Task.sleep(nanoseconds: 500_000_000); result = await ask(web, "window.probeResult") }
            say("PROBE result: \(result!)")
        }
    }

    /// Collects what goes wrong while the page starts.
    static let watch = """
    window.probeFaults = [];
    addEventListener('error', e => probeFaults.push([e.message || 'could not load ' + (e.target.src || e.target.href), e.filename, e.lineno, e.error && e.error.stack].join(' | ')), true);
    addEventListener('unhandledrejection', e => probeFaults.push([String(e.reason), e.reason && e.reason.stack].join(' | ')));
    """

    // Not callAsyncJavaScript: Swift's version of it needs a library that iOS only has since 26, and the app would not even open on older ones.
    private static func ask(_ web: WKWebView, _ script: String) async -> Any? {
        await withCheckedContinuation { done in
            web.evaluateJavaScript(script) { value, error in
                if let error { say("PROBE \(error)") }
                done.resume(returning: value is NSNull ? nil : value)
            }
        }
    }
}
#endif
