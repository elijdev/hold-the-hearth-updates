import GoogleMobileAds
import UIKit
import WebKit

/// Google's ads in their child-safe form, for everybody, because children play this game too: nothing personal is sent, no ad is
/// chosen by what a player does elsewhere, and only ads rated for all ages come up. So the app never has to ask to track anyone.
/// The page asks through window.hthAds (see GameController): "init" gets ready, "rewarded" and "midgame" show an ad.
@MainActor final class Ads: NSObject, WKScriptMessageHandlerWithReply, FullScreenContentDelegate {
    private static let limit: TimeInterval = 6        // seconds to wait for an ad that is not there yet
    private static let lifetime: TimeInterval = 55 * 60 // Google's ads are good for an hour

    weak var screen: UIViewController?
    private var rewarded: (ad: RewardedAd, at: Date)?
    private var between: (ad: InterstitialAd, at: Date)?
    private var earned = false, isReward = false
    private var finish: ((Bool) -> Void)?

    private func unit(_ key: String) -> String { Bundle.main.object(forInfoDictionaryKey: key) as? String ?? "" }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) async -> (Any?, String?) {
        switch message.body as? String {
        case "init":
            let settings = MobileAds.shared.requestConfiguration
            settings.ageRestrictedTreatment = .child
            settings.maxAdContentRating = .general
            await MobileAds.shared.start()
            Task { await fetchRewarded(); await fetchBetween() }
            return (true, nil)
        case "rewarded": return (await show(reward: true), nil)
        case "midgame": return (await show(reward: false), nil)
        default: return (nil, "unknown")
        }
    }

    private func fresh(_ at: Date?) -> Bool { at.map { Date().timeIntervalSince($0) < Self.lifetime } ?? false }

    private func fetchRewarded() async {
        guard !fresh(rewarded?.at) else { return }
        do { rewarded = (try await RewardedAd.load(with: unit("AdUnitRewarded"), request: Request()), Date()) } catch { rewarded = nil; NSLog("ads: \(error.localizedDescription)") }
    }

    private func fetchBetween() async {
        guard !fresh(between?.at) else { return }
        do { between = (try await InterstitialAd.load(with: unit("AdUnitBetween"), request: Request()), Date()) } catch { between = nil; NSLog("ads: \(error.localizedDescription)") }
    }

    /// True once the ad was watched (rewarded) or closed (between runs), false if there was none.
    private func show(reward: Bool) async -> Bool {
        guard finish == nil, let screen else { return false }
        if !fresh(reward ? rewarded?.at : between?.at) {
            Task { if reward { await fetchRewarded() } else { await fetchBetween() } }
            let start = Date()
            while !fresh(reward ? rewarded?.at : between?.at), Date().timeIntervalSince(start) < Self.limit { try? await Task.sleep(nanoseconds: 100_000_000) }
        }
        guard finish == nil, fresh(reward ? rewarded?.at : between?.at) else { return false }
        earned = false
        isReward = reward
        return await withCheckedContinuation { done in
            finish = { done.resume(returning: $0) }
            if reward, let ad = rewarded?.ad {
                ad.fullScreenContentDelegate = self
                ad.present(from: screen) { [weak self] in self?.earned = true }
            } else if let ad = between?.ad {
                ad.fullScreenContentDelegate = self
                ad.present(from: screen)
            }
        }
    }

    private func end(_ result: Bool) {
        if isReward { rewarded = nil } else { between = nil }
        finish?(result)
        finish = nil
        Task { await fetchRewarded(); await fetchBetween() }
    }

    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) { end(isReward ? earned : true) }

    func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        NSLog("ads: \(error.localizedDescription)")
        end(false)
    }
}
