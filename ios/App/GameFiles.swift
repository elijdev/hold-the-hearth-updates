import Foundation
import WebKit

/// Hands the web view the game files that are inside the app. There is no server and nothing is downloaded.
final class GameFiles: NSObject, WKURLSchemeHandler {
    // The player's progress is stored under this address, so it can never change.
    static let scheme = "fires"
    static let start = URL(string: "fires://game/index.html")!

    private let folder = Bundle.main.resourceURL!.appendingPathComponent("game", isDirectory: true).standardizedFileURL

    // Web views refuse scripts that come with the wrong type.
    private static let types = [
        "html": "text/html; charset=utf-8", "js": "text/javascript; charset=utf-8", "css": "text/css; charset=utf-8",
        "txt": "text/plain; charset=utf-8", "json": "application/json", "mp3": "audio/mpeg", "woff2": "font/woff2",
        "png": "image/png", "jpg": "image/jpeg", "webp": "image/webp", "svg": "image/svg+xml", "wasm": "application/wasm",
    ]

    func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
        let url = task.request.url!
        let file = folder.appendingPathComponent(url.path).standardizedFileURL
        let data = file.path.hasPrefix(folder.path + "/") ? try? Data(contentsOf: file, options: .mappedIfSafe) : nil
        let headers = [
            "Content-Type": data == nil ? "text/plain" : Self.types[file.pathExtension] ?? "application/octet-stream",
            "Content-Length": String(data?.count ?? 0),
            "Cache-Control": "no-store",
            "Access-Control-Allow-Origin": "*", // the fonts are asked for with "crossorigin"
        ]
        task.didReceive(HTTPURLResponse(url: url, statusCode: data == nil ? 404 : 200, httpVersion: "HTTP/1.1", headerFields: headers)!)
        task.didReceive(data ?? Data())
        task.didFinish()
    }

    // Every answer is complete before start() returns, so there is never anything to stop.
    func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {}
}
