import UIKit
import WebKit

/// Shows the game in a full-screen web view.
final class GameController: UIViewController, WKNavigationDelegate, WKScriptMessageHandler {
    private var web: WKWebView!
    private let ads = Ads()
    private let light = UIImpactFeedbackGenerator(style: .light)
    private let medium = UIImpactFeedbackGenerator(style: .medium)
    private let heavy = UIImpactFeedbackGenerator(style: .heavy)

    override var prefersStatusBarHidden: Bool { true }
    // The joystick lies at the bottom edge, so a thumb there must not leave the game at the first swipe.
    override var preferredScreenEdgesDeferringSystemGestures: UIRectEdge { .bottom }

    override func viewDidLoad() {
        super.viewDidLoad()
        let deep = UIColor(named: "Launch")
        view.backgroundColor = deep

        let config = WKWebViewConfiguration()
        config.setURLSchemeHandler(GameFiles(), forURLScheme: GameFiles.scheme)
        config.mediaTypesRequiringUserActionForPlayback = [] // the music starts with the start screen
        config.allowsInlineMediaPlayback = true
        config.userContentController.add(self, name: "app")
        config.userContentController.addScriptMessageHandler(ads, contentWorld: .page, name: "ads")
        ads.screen = self

        web = WKWebView(frame: view.bounds, configuration: config)
        web.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        web.navigationDelegate = self
        web.isOpaque = false
        web.backgroundColor = deep
        web.scrollView.backgroundColor = deep
        web.scrollView.isScrollEnabled = false // the game's own lists scroll by themselves
        web.scrollView.contentInsetAdjustmentBehavior = .never // the game keeps clear of the camera itself, see --st in style.css
        web.allowsLinkPreview = false
        view.addSubview(web)
        #if DEBUG
        Probe.seed()
        #endif
        open()
        #if DEBUG
        Probe.run(self, web)
        #endif
    }

    private func open() {
        let control = web.configuration.userContentController
        control.removeAllUserScripts()
        #if DEBUG
        control.addUserScript(WKUserScript(source: Probe.watch, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        #endif
        control.addUserScript(WKUserScript(source: bridge(), injectionTime: .atDocumentStart, forMainFrameOnly: true))
        web.load(URLRequest(url: GameFiles.start))
    }

    /// What the page finds before its own scripts run: the app's version, vibration, and the copy of the progress.
    private func bridge() -> String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        return """
        (() => {
          const app = window.webkit.messageHandlers.app, key = \(quoted(SaveCopy.key)), copy = \(quoted(SaveCopy.read()));
          window.HTH_APP = \(quoted(version));
          navigator.vibrate = ms => { app.postMessage({ buzz: Array.isArray(ms) ? Math.max(0, ...ms.filter((_, i) => i % 2 === 0)) : +ms || 0 }); return true; };
          // js/ads.js uses this when index.html names the provider 'app'.
          window.hthAds = { init: () => window.webkit.messageHandlers.ads.postMessage('init'), show: kind => window.webkit.messageHandlers.ads.postMessage(kind) };
          // iOS can take the drawing surface away, mostly right after the start when the device is busy, or in the background. Usually it
          // comes back by itself. While the game starts, or if it stays away, only loading the page again helps. Progress is saved.
          const booting = () => !!document.querySelector('.boot'), tries = () => +sessionStorage.getItem('again') || 0;
          const again = () => { if (tries() < 4) { sessionStorage.setItem('again', tries() + 1); location.reload(); } };
          let away = 0;
          addEventListener('webglcontextlost', () => { clearTimeout(away); away = setTimeout(again, booting() ? 300 : 5000); }, true);
          addEventListener('webglcontextrestored', () => { if (!booting()) clearTimeout(away); }, true);
          const set = Storage.prototype.setItem;
          if (copy !== null && localStorage.getItem(key) === null) set.call(localStorage, key, copy);
          Storage.prototype.setItem = function (k, v) { set.call(this, k, v); if (this === localStorage && k === key) app.postMessage({ save: String(v) }); };
        })();
        """
    }

    /// The text as JavaScript, or null.
    private func quoted(_ text: String?) -> String {
        guard let text, let data = try? JSONEncoder().encode(text) else { return "null" }
        return String(decoding: data, as: UTF8.self)
    }

    func pause() { web.evaluateJavaScript("window.hthPause && window.hthPause()") }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any] else { return }
        if let save = body["save"] as? String { SaveCopy.write(save) }
        if let ms = body["buzz"] as? Double, ms > 0 { (ms < 20 ? light : ms < 45 ? medium : heavy).impactOccurred() }
    }

    // Nothing but the game opens in here.
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        decisionHandler(action.request.url?.scheme == GameFiles.scheme ? .allow : .cancel)
    }

    // iOS can end the web view's process to free memory while the game is in the background.
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { open() }
}
