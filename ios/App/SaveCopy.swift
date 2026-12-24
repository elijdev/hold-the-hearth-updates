import Foundation

/// A second copy of the player's progress. The game keeps it in the web view's storage, which iOS may clear when space runs
/// out. This copy lies with the app's own files, is part of the device backup, and is put back if the first one is gone.
enum SaveCopy {
    static let key = "hold-the-hearth.v1" // KEY in js/save.js

    private static let file: URL = {
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("progress.json")
    }()

    static func read() -> String? { try? String(contentsOf: file, encoding: .utf8) }

    static func write(_ text: String) {
        do { try text.write(to: file, atomically: true, encoding: .utf8) } catch { NSLog("progress copy: \(error)") }
    }
}
