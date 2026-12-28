import UserNotifications
import Intents
import Foundation
import CryptoKit

/// Decrypts E2EE message pushes on device and turns them into communication notifications
/// (sender name and avatar via INSendMessageIntent). Calls and @mentions are time-sensitive.
/// Decryption is read-only ("peek"): the app still owns the ratchet state, so nothing is written here.
final class NotificationService: UNNotificationServiceExtension {
    private var handler: ((UNNotificationContent) -> Void)?
    private var best: UNMutableNotificationContent?

    override func didReceive(_ request: UNNotificationRequest, withContentHandler contentHandler: @escaping (UNNotificationContent) -> Void) {
        handler = contentHandler
        guard let content = request.content.mutableCopy() as? UNMutableNotificationContent else { contentHandler(request.content); return }
        best = content
        let info = content.userInfo
        let category = ((info["category"] as? String) ?? (info["type"] as? String) ?? "").lowercased()
        let hidePreviews = PreviewPrivacyLookup.hidePreviews(info)
        let nameOnly = PreviewPrivacyLookup.nameOnlyPreviews()
        let muteSound = PreviewPrivacyLookup.muteSound(info)
        let rawBody = content.body
        let deepLink = ((info["deep_link"] as? String) ?? (info["deepLink"] as? String) ?? "").lowercased()
        let isCall = category.contains("call") || deepLink.contains("/calls") ||
            info["call_id"] != nil || info["callId"] != nil || PushPreviewSanitizer.isCallControl(rawBody)

        if isCall {
            let caller = PushDecryptor.senderName(info)
            content.title = caller.map { "Call from \($0)" } ?? "Incoming call"
            content.body = caller.map { "\($0) is calling" } ?? "Incoming call"
        } else if hidePreviews {
            // Global hidden, or per-chat hide: never surface decrypted body.
            content.body = "Message"
            content.subtitle = ""
            if PreviewPrivacyLookup.fullyHidden() {
                content.title = "Blindbandit"
            } else if content.title.isEmpty {
                content.title = PushDecryptor.senderName(info) ?? content.title
            }
        } else if nameOnly {
            content.body = "Message"
            content.subtitle = ""
            if content.title.isEmpty {
                content.title = PushDecryptor.senderName(info) ?? content.title
            }
            if let text = PushDecryptor.decrypt(info) { _ = text /* peek unused; body stays generic */ }
        } else if let text = PushDecryptor.decrypt(info) {
            content.body = text
            if (info["is_group"] as? Bool) != true, content.title.isEmpty { content.title = PushDecryptor.senderName(info) ?? content.title }
        } else if PushPreviewSanitizer.containsSensitiveJSON(rawBody) {
            content.body = "New message"
        }
        let myHandle = UserDefaults(suiteName: PushDecryptor.appGroup)?.string(forKey: "myHandle")?.lowercased()
        let mentioned = category.contains("mention") || (myHandle.map { content.body.lowercased().contains("@" + $0) } ?? false)
        if isCall || mentioned { content.interruptionLevel = .timeSensitive }
        // 2.0.6: ringing-call notification fallback uses the app ringtone (default Mr. BlindBandit, < 30 s).
        if isCall, !category.contains("end"), !category.contains("missed") {
            let file = UserDefaults(suiteName: PushDecryptor.appGroup)?.string(forKey: "ringtoneFile") ?? "ringtone_mrblindbandit.caf"
            content.sound = UNNotificationSound(named: UNNotificationSoundName(file))
        } else if muteSound {
            content.sound = nil
        }

        // Communication intents can restore a sender name and avatar even after the
        // notification was made anonymous. Keep fully hidden messages anonymous.
        if !isCall && PreviewPrivacyLookup.fullyHidden() {
            contentHandler(content)
            return
        }
        Task {
            let final = await Self.communication(content, info: info)
            contentHandler(final)
        }
    }

    override func serviceExtensionTimeWillExpire() {
        if let handler, let best { handler(best) }
    }

    /// Wraps the content in an INSendMessageIntent so iOS shows the sender's photo and treats it as a message.
    static func communication(_ content: UNMutableNotificationContent, info: [AnyHashable: Any]) async -> UNNotificationContent {
        let handle = (info["sender_handle"] as? String) ?? (info["from"] as? String) ?? ""
        guard !handle.isEmpty else { return content }
        let name = PushDecryptor.senderName(info) ?? handle
        var image: INImage?
        if let s = info["avatar_url"] as? String, let url = URL(string: s), url.scheme == "https",
           let (data, _) = try? await URLSession.shared.data(from: url), data.count < 2_000_000 {
            image = INImage(imageData: data)
        }
        let sender = INPerson(personHandle: INPersonHandle(value: handle, type: .unknown), nameComponents: nil,
                              displayName: name, image: image, contactIdentifier: nil, customIdentifier: handle)
        let groupName = info["group_name"] as? String
        let intent = INSendMessageIntent(recipients: nil, outgoingMessageType: .outgoingMessageText, content: content.body,
                                         speakableGroupName: groupName.map { INSpeakableString(spokenPhrase: $0) },
                                         conversationIdentifier: (info["chat_id"] as? String) ?? handle,
                                         serviceName: "Mr. BlindBandit", sender: sender, attachments: nil)
        let interaction = INInteraction(intent: intent, response: nil)
        interaction.direction = .incoming
        try? await interaction.donate()
        return (try? content.updating(from: intent)) ?? content
    }
}

/// NSE-side App Group lookup (mirrors App/Security/PreviewPrivacy.swift write keys).
enum PreviewPrivacyLookup {
    private static let suite = UserDefaults(suiteName: "group.net.mrblindbandit.app")

    static func hidePreviews(_ info: [AnyHashable: Any]) -> Bool {
        if suite?.bool(forKey: "hidePreviews.global") == true { return true }
        if fullyHidden() { return true }
        return lookup(prefix: "hidePreviews.", info: info)
    }
    static func nameOnlyPreviews() -> Bool {
        suite?.string(forKey: "notify.previewStyle") == "nameOnly"
    }
    static func fullyHidden() -> Bool {
        suite?.string(forKey: "notify.previewStyle") == "hidden" || suite?.bool(forKey: "hidePreviews.global") == true
    }
    static func muteSound(_ info: [AnyHashable: Any]) -> Bool { lookup(prefix: "muteSound.", info: info) }

    private static func lookup(prefix: String, info: [AnyHashable: Any]) -> Bool {
        guard let suite else { return false }
        for k in candidateKeys(info) where suite.bool(forKey: prefix + k) { return true }
        return false
    }

    private static func candidateKeys(_ info: [AnyHashable: Any]) -> [String] {
        var out: [String] = []
        func add(_ s: String?) {
            guard let s, !s.isEmpty else { return }
            out.append(s)
        }
        add(info["chat_id"] as? String)
        add(info["conversation_id"] as? String)
        add(info["conversationId"] as? String)
        add(info["thread_id"] as? String)
        if let c = info["conversation_id"] as? String ?? info["conversationId"] as? String {
            add("dm:\(c)")
        }
        if let g = info["group_id"] as? String ?? info["groupId"] as? String {
            add(g)
            add("group:\(g)")
        }
        return out
    }
}

enum PushDecryptor {
    static let appGroup = "group.net.mrblindbandit.app"

    static func senderName(_ info: [AnyHashable: Any]) -> String? {
        (info["sender_name"] as? String) ?? (info["display_name"] as? String)
    }

    /// Accepts an envelope as a dict or a JSON string under "e2ee", "envelope" or "ciphertext_envelope".
    static func decrypt(_ info: [AnyHashable: Any]) -> String? {
        let raw = info["e2ee"] ?? info["envelope"] ?? info["ciphertext_envelope"]
        let data: Data?
        if let s = raw as? String { data = Data(s.utf8) }
        else if let d = raw as? [String: Any] { data = try? JSONSerialization.data(withJSONObject: d) }
        else { data = nil }
        guard let data, let env = try? JSONDecoder().decode(E2EEEnvelope.self, from: data) else { return nil }
        let handle = UserDefaults(suiteName: appGroup)?.string(forKey: "myHandle") ?? ""
        guard let me = IdentityStore.shared.identity(handle: handle, createIfMissing: false),
              let out = try? MessageCrypto.decrypt(env, local: me, storage: PeekSessionStorage()) else { return nil }
        switch out.payload.t {
        case "voice": return "Voice message"
        case "call_key": return "Call security update"
        case "poll": return "Poll: " + (out.payload.body ?? "")
        case "image", "photo": return "Photo"
        default: return out.payload.body
        }
    }
}

/// Reads the app's sessions and prekeys but never writes, so the app's own decrypt later still works.
final class PeekSessionStorage: E2EESessionStorage {
    private let real = KeychainSessionStorage.shared
    func outbound(peer deviceID: String) -> E2EEOutboundSession? { nil }
    func setOutbound(_ session: E2EEOutboundSession?, peer deviceID: String) {}
    func inbound(sender deviceID: String, ek: String) -> E2EEInboundSession? { real.inbound(sender: deviceID, ek: ek) }
    func setInbound(_ session: E2EEInboundSession, sender deviceID: String, ek: String) {}
    func signedPrekeyPrivate(id: Int) -> P256.KeyAgreement.PrivateKey? { real.signedPrekeyPrivate(id: id) }
    func oneTimePrekeyPrivate(id: Int) -> P256.KeyAgreement.PrivateKey? { real.oneTimePrekeyPrivate(id: id) }
    func consumeOneTimePrekey(id: Int) {}
}
