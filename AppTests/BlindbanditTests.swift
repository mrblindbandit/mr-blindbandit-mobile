import XCTest
import SwiftUI
@testable import Blindbandit

@MainActor
final class BlindbanditTests: XCTestCase {
    func testAppLockIsOptInAndPreservesExplicitChoice() {
        let defaults = UserDefaults.standard
        let key = SettingsKey.requireDeviceUnlock
        let previous = defaults.object(forKey: key)
        let configured = defaults.object(forKey: "lockConfigured")
        defer {
            if let previous { defaults.set(previous, forKey: key) } else { defaults.removeObject(forKey: key) }
            if let configured { defaults.set(configured, forKey: "lockConfigured") } else { defaults.removeObject(forKey: "lockConfigured") }
        }
        defaults.removeObject(forKey: key)
        defaults.removeObject(forKey: "lockConfigured")
        XCTAssertFalse(DeviceLock().isRequired)
        defaults.set(true, forKey: key)
        XCTAssertTrue(DeviceLock().isRequired)
        defaults.set(false, forKey: key)
        XCTAssertFalse(DeviceLock().isRequired)
        defaults.removeObject(forKey: key)
        defaults.set(true, forKey: "lockConfigured")
        XCTAssertTrue(DeviceLock().isRequired)
    }

    func testKeychainUpdatesExistingValue() {
        let account = "test.keychain." + UUID().uuidString
        defer { Keychain.delete(account) }
        XCTAssertTrue(Keychain.set(Data("first".utf8), account: account))
        XCTAssertTrue(Keychain.set(Data("second".utf8), account: account))
        XCTAssertEqual(Keychain.get(account), Data("second".utf8))
    }

    func testFirstPartyHostsAreAccepted() throws {
        let urls = [
            "https://mrblindbandit.net/",
            "https://www.mrblindbandit.net/media-tools/",
            "https://portal.mrblindbandit.net/portal/",
            "https://api.mrblindbandit.net/v1/status",
            "https://accounts.mrblindbandit.net/",
            "https://clerk.mrblindbandit.net/"
        ]
        for raw in urls {
            XCTAssertTrue(Browser.isFirstPartyURL(try XCTUnwrap(URL(string: raw))), raw)
        }
    }

    func testExternalAndInsecureHostsAreRejected() throws {
        XCTAssertFalse(Browser.isFirstPartyURL(try XCTUnwrap(URL(string: "https://example.com/"))))
        XCTAssertFalse(Browser.isFirstPartyURL(try XCTUnwrap(URL(string: "http://mrblindbandit.net/"))))
        XCTAssertFalse(Browser.isFirstPartyURL(try XCTUnwrap(URL(string: "https://mrblindbandit.net.example.com/"))))
    }

    func testAppVersionIsConfigured() {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
        XCTAssertNotNil(version)
    }

    func testDefaultAccessibilityPreferences() {
        UserDefaults.standard.removeObject(forKey: "announcePageLoads")
        UserDefaults.standard.removeObject(forKey: "reduceAppMotion")
        let preferences = AppPreferences()
        XCTAssertTrue(preferences.announcePageLoads)
        XCTAssertFalse(preferences.reduceAppMotion)
    }

    func testAppConfigMarketingVersion() throws {
        let bundled = try XCTUnwrap(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String)
        XCTAssertEqual(AppConfig.marketingVersion, bundled, "AppConfig must match the generated app bundle")
        XCTAssertNotNil(bundled.range(of: #"^\d+\.\d+\.\d+$"#, options: .regularExpression), "Expected a three-component release version")
    }

    func testLiveKitDefaultRoom() {
        XCTAssertEqual(AppConfig.defaultLiveKitRoom, "mrblindbandit")
    }

    func testClerkPublishableKeyFormatWhenPresent() {
        let key = AppConfig.clerkPublishableKey
        if !key.isEmpty {
            XCTAssertTrue(key.hasPrefix("pk_"), "Publishable keys must start with pk_")
            XCTAssertFalse(key.hasPrefix("sk_"), "Secret keys must never appear in the client")
        }
    }

    func testEnvelopeUnwrapsProfile() throws {
        let json = #"{"success":true,"data":{"id":"profile_1","handle":"mrblindbandit","display_name":"Mr. Blindbandit"},"meta":{"request_id":"r1"}}"#
        let profile = try BlindbanditAPI.decode(BlindbanditSocialProfile.self, from: Data(json.utf8))
        XCTAssertEqual(profile.handle, "mrblindbandit")
        XCTAssertEqual(profile.display_name, "Mr. Blindbandit")
    }

    func testEnvelopeUnwrapsCallWithLiveKitGrant() throws {
        let json = #"{"success":true,"data":{"id":"c1","room":"call_abc","kind":"video","status":"ringing","provider":"livekit","livekit":{"token":"t","identity":"p1","room":"call_abc","expires_at":1,"url":""}}}"#
        let call = try BlindbanditAPI.decode(BlindbanditCallResponse.self, from: Data(json.utf8))
        XCTAssertEqual(call.kind, "video")
        XCTAssertEqual(call.resolvedProvider, "livekit")
        XCTAssertEqual(call.livekit?.token, "t")
        XCTAssertNil(call.agora)
    }

    func testEnvelopeUnwrapsCallWithNestedAgoraGrant() throws {
        let json = #"{"success":true,"data":{"id":"c2","room":"call_xyz","kind":"voice","status":"ringing","provider":"agora","livekit":null,"agora":{"token":"atok","app_id":"app123","channel":"call_xyz","uid":"42","expires_at":1700000000000},"token":"atok","app_id":"app123","channel":"call_xyz","uid":"42"}}"#
        let call = try BlindbanditAPI.decode(BlindbanditCallResponse.self, from: Data(json.utf8))
        XCTAssertEqual(call.resolvedProvider, "agora")
        XCTAssertTrue(call.usesAgora)
        XCTAssertEqual(call.agora?.appId, "app123")
        XCTAssertEqual(call.agora?.token, "atok")
        XCTAssertEqual(call.agora?.channel, "call_xyz")
        XCTAssertEqual(call.agora?.uid, 42)
        XCTAssertNil(call.livekit)
    }

    func testEnvelopeUnwrapsCallWithFlatAgoraGrant() throws {
        let json = #"{"success":true,"data":{"call_id":"c3","room":"room1","kind":"video","status":"active","provider":"agora","token":"flatTok","app_id":"flatApp","channel":"room1","uid":99}}"#
        let call = try BlindbanditAPI.decode(BlindbanditCallResponse.self, from: Data(json.utf8))
        XCTAssertEqual(call.id, "c3")
        XCTAssertEqual(call.resolvedProvider, "agora")
        XCTAssertEqual(call.agora?.appId, "flatApp")
        XCTAssertEqual(call.agora?.uid, 99)
        XCTAssertEqual(call.agora?.token, "flatTok")
    }

    func testEnvelopeStillAcceptsLegacyFlatLiveKit() throws {
        let json = #"{"success":true,"data":{"call_id":"c4","room":"r","kind":"voice","status":"ringing","token":"lk","livekit_url":"wss://example.livekit.cloud"}}"#
        let call = try BlindbanditAPI.decode(BlindbanditCallResponse.self, from: Data(json.utf8))
        XCTAssertEqual(call.resolvedProvider, "livekit")
        XCTAssertEqual(call.livekit?.token, "lk")
        XCTAssertEqual(call.livekit?.url, "wss://example.livekit.cloud")
        XCTAssertNil(call.agora)
    }

    func testHandleNormalization() {
        XCTAssertEqual(BlindbanditHandle.normalize("  @MrBlindbandit "), "mrblindbandit")
    }

    func testLegalAndDeletionURLsAreFirstParty() {
        for url in [AppConfig.privacyURL, AppConfig.termsURL, AppConfig.supportURL, AppConfig.accountDeletionURL] {
            XCTAssertTrue(Browser.isFirstPartyURL(url), url.absoluteString)
        }
    }

    func testAppearanceOptions() {
        XCTAssertNil(AppAppearance.system.colorScheme)
        XCTAssertEqual(AppAppearance.dark.colorScheme, .dark)
    }
    // MARK: Sign-in providers (Guideline 4.8)

    func testGoogleIsHiddenUnlessAppleIsEnabled() {
        XCTAssertEqual(SignInProviderPolicy.visible(enabledStrategies: ["oauth_google"]), .init(google: false, apple: false))
        XCTAssertEqual(SignInProviderPolicy.visible(enabledStrategies: ["oauth_google", "oauth_apple"]), .init(google: true, apple: true))
        XCTAssertEqual(SignInProviderPolicy.visible(enabledStrategies: ["oauth_apple"]), .init(google: false, apple: true))
        XCTAssertEqual(SignInProviderPolicy.visible(enabledStrategies: []), .init(google: false, apple: false))
    }

    func testFrontendAPIHostFromPublishableKey() {
        XCTAssertEqual(SignInProviderPolicy.frontendAPIHost(fromPublishableKey: ProductionPublicConfig.clerkPublishableKey), "clerk.mrblindbandit.net")
        XCTAssertNil(SignInProviderPolicy.frontendAPIHost(fromPublishableKey: "not-a-key"))
    }

    func testEnabledStrategiesParsing() throws {
        let json = #"{"user_settings":{"social":{"oauth_google":{"enabled":true},"oauth_apple":{"enabled":false},"oauth_github":{"enabled":true}}}}"#
        let strategies = SignInProviderPolicy.enabledStrategies(fromEnvironmentJSON: Data(json.utf8))
        XCTAssertEqual(strategies, ["oauth_google", "oauth_github"])
        XCTAssertTrue(SignInProviderPolicy.enabledStrategies(fromEnvironmentJSON: Data("oops".utf8)).isEmpty)
        let linkOnly = #"{"user_settings":{"social":{"oauth_apple":{"enabled":true,"authenticatable":false},"oauth_google":{"enabled":true,"authenticatable":true}}}}"#
        XCTAssertEqual(SignInProviderPolicy.enabledStrategies(fromEnvironmentJSON: Data(linkOnly.utf8)), ["oauth_google"])
    }

    // MARK: Content filter (Guideline 1.2)

    func testContentFilterMasksBlockedWords() {
        XCTAssertEqual(ContentFilter.mask("what the Fuck is this"), "what the **** is this")
        XCTAssertEqual(ContentFilter.mask("shitty day"), "****** day")
        XCTAssertTrue(ContentFilter.containsBlockedLanguage("you BITCHES"))
        XCTAssertTrue(ContentFilter.containsBlockedLanguage("he raped"))
    }

    func testContentFilterLeavesEverydayWordsAlone() {
        for text in ["Great mix on the new track", "Scunthorpe grass class", "spicy cocktail in the cockpit", "Pakistan and Dickens", "flame retardant"] {
            XCTAssertEqual(ContentFilter.mask(text), text)
        }
    }

    func testContentFilterCanBeTurnedOff() {
        XCTAssertEqual(ContentFilter.display("oh shit", enabled: false), "oh shit")
        XCTAssertEqual(ContentFilter.display("oh shit", enabled: true), "oh ****")
    }

    func testAppNames() {
        XCTAssertEqual(AppConfig.appDisplayName, "Mr. BlindBandit Mobile")
        XCTAssertLessThanOrEqual(AppConfig.appDisplayName.count, 30)
        XCTAssertLessThanOrEqual(AppConfig.homeScreenName.count, 12)
    }
}
